# Many copies with count

## Concept

In the basics track, `count` switched a resource on or off with `cond ? 1 : 0`. Any whole number works: **`count`** turns a resource block into a template for that many copies.

```hcl
resource "aws_instance" "web" {
  count         = 3
  ami           = "ami-0c55b159cbfafe1f0"
  instance_type = "t3.micro"

  tags = {
    Name = "web-${count.index}"
  }
}
```

Inside the block, **`count.index`** is the copy's position: 0, 1 and 2 here.

A counted resource is a list of **instances**, each with its own address:

```
aws_instance.web[0]
aws_instance.web[1]
aws_instance.web[2]
```

Refer to one instance by index (`aws_instance.web[0].private_ip`), or to all of them with a **splat** (`aws_instance.web[*].private_ip`, a list with one element per instance) or a for expression (`[for w in aws_instance.web : w.private_ip]`). `length(aws_instance.web)` counts them.

`count = 0` creates nothing, and the splat is then an empty list.

Often the copies come from a list, one per element:

```hcl
variable "subnet_ids" {
  type = list(string)
}

resource "aws_instance" "app" {
  count         = length(var.subnet_ids)
  subnet_id     = var.subnet_ids[count.index]
  ami           = "ami-0c55b159cbfafe1f0"
  instance_type = "t3.micro"
}
```

### The index-shift problem

With `count`, an instance's identity **is its position**. Suppose three message queues come from a list:

```hcl
variable "queues" {
  default = ["orders", "invoices", "emails"]
}

resource "aws_sqs_queue" "this" {
  count = length(var.queues)
  name  = var.queues[count.index]
}
```

The invoices queue is no longer needed, so you delete `"invoices"` from the list. You meant "remove one queue". Terraform compares positions:

- `aws_sqs_queue.this[0]` was orders and is still orders: no change.
- `aws_sqs_queue.this[1]` was invoices and is now emails. A queue's name cannot change in place, so Terraform replaces it: the invoices queue is destroyed and a new, empty queue called emails is created.
- `aws_sqs_queue.this[2]` was the real emails queue and no longer exists: destroy it, with every message waiting in it.

The emails queue did nothing, yet it was destroyed and recreated empty. With a database or a disk, the same plan destroys data. So use `count` for copies that are truly interchangeable (N identical workers behind a load balancer) or for on/off switches, not for things with their own identity. The next exercise, `for_each`, fixes this by keying instances by name instead of position.

## Your task

`main.tf` already declares two variables:

- `replica_count`: number, default `3`
- `worker_names`: list(string), default `["alpha", "bravo", "charlie"]`

Add:

1. A `terraform_data` resource named `replica` with `replica_count` copies. Each copy's `input` is its name, numbered **from 1**: `"replica-1"`, `"replica-2"`, `"replica-3"`.
2. An output `replica_names`: every replica's `output` attribute, in order, using a splat expression. With the default: `["replica-1", "replica-2", "replica-3"]`; with `replica_count = 0`: `[]`.
3. An output `replica_ids`: every replica's `id`, in order (also a splat).
4. A `terraform_data` resource named `worker` with one copy per name in `worker_names`, using `count`. Set both `input` and `triggers_replace` to the worker's name: like a server's hostname, a worker's name is fixed for its lifetime, so a new name means a new worker.
5. An output `worker_ids`: a map from each worker's name to its `id`, for example `{ alpha = "6b2f…", bravo = "0c9e…", charlie = "d41a…" }`.

One test applies three workers, then removes `"bravo"`, and checks what happened to the others: you will see the index-shift problem in your own state.

## Try it

Press **Run**, then in a terminal in the exercise folder run `terraform state list`: there are `terraform_data.replica[0]` to `[2]` and `terraform_data.worker[0]` to `[2]`. Try `terraform console` with `terraform_data.replica[*].output`, `terraform_data.worker[1].output` and `length(terraform_data.replica)`.

Now delete `"bravo"` from the default of `worker_names` and run `terraform plan`. Read what it wants to do to `worker[1]` and `worker[2]`, and compare it with what you meant.
