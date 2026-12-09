# Stable identities with for_each

## Concept

`count` identifies instances by position, which is why removing an item from the middle of a list disturbed everything after it. **`for_each`** identifies them by **key** instead. Give it a set of strings or a map, and Terraform creates one instance per element:

```hcl
variable "queues" {
  type    = list(string)
  default = ["orders", "invoices", "emails"]
}

resource "aws_sqs_queue" "this" {
  for_each = toset(var.queues)
  name     = each.key
}
```

The instances are now addressed by name:

```
aws_sqs_queue.this["emails"]
aws_sqs_queue.this["invoices"]
aws_sqs_queue.this["orders"]
```

Delete `"invoices"` from the list and the plan destroys `aws_sqs_queue.this["invoices"]` and nothing else: the other queues keep their keys, so Terraform sees no change to them, and their messages stay where they are.

Inside the block, **`each.key`** is the current key and **`each.value`** its value. For a set they are the same string. A map gives you both, which is handy when each instance needs its own settings:

```hcl
variable "parameters" {
  type = map(string)
  default = {
    log_level = "info"
    workers   = "4"
  }
}

resource "aws_ssm_parameter" "app" {
  for_each = var.parameters
  name     = "/app/${each.key}"
  type     = "String"
  value    = each.value
}
```

Why `toset()`? `for_each` needs a unique key for every instance. A list has positions, not keys, and may hold the same value twice, so Terraform refuses it; `toset()` drops the repeats and makes each element its own key. The keys must also be known when Terraform plans: names from variables and locals are fine, ids that only exist after apply are not.

A `for_each` resource is a **map of instances** with the same keys as its input. Read one with `aws_ssm_parameter.app["workers"].arn`, or reshape them all with a for expression:

```hcl
output "parameter_arns" {
  value = { for name, p in aws_ssm_parameter.app : name => p.arn }
}
```

A for expression over a map visits the keys in sorted order, and `values(aws_ssm_parameter.app)[*].arn` gives a plain list.

Which one to choose? Use `for_each` whenever the copies have their own identity (users, buckets, DNS records, anything with a name). Keep `count` for interchangeable copies and for `cond ? 1 : 0` switches.

## Your task

`main.tf` declares two variables:

- `server_names`: list(string), default `["web", "api", "worker"]`
- `dns_records`: map(string) from record name to IP address, default `{ www = "10.0.0.10", api = "10.0.0.20" }`

Add:

1. A `terraform_data` resource named `server` with one instance per name in `server_names`, using `for_each`. Set `input` to the server's hostname, `"<name>.internal"`, and `triggers_replace` to the name (as in the last exercise: a new name means a new server).
2. An output `server_ids`: a map from server name to its `id`, for example `{ api = "0c9e…", web = "6b2f…", worker = "d41a…" }`.
3. An output `hostnames`: a list of every server's `output`, in name order: `["api.internal", "web.internal", "worker.internal"]` with the default.
4. A `terraform_data` resource named `record` with one instance per entry of `dns_records`, using `for_each`, whose `input` is `"<name>.example.com A <ip>"`, for example `"www.example.com A 10.0.0.10"`.
5. An output `records`: a map from record name to that `input` text (the instance's `output` attribute), for example `{ api = "api.example.com A 10.0.0.20", www = "www.example.com A 10.0.0.10" }`.

The tests apply three servers, remove the middle one, add a new one at the front, and check that the others kept their ids each time. A `count` solution fails them.

## Try it

Press **Run**, then run `terraform state list` in a terminal in the exercise folder. Show one instance with `terraform state show 'terraform_data.server["web"]'` (the quotes keep the shell away from the brackets and double quotes). In `terraform console`, try `terraform_data.server["api"].output`, `keys(terraform_data.server)` and `values(terraform_data.server)[*].id`.

Then remove `"api"` from the default of `server_names` and run `terraform plan`: one instance to destroy, nothing else. Compare that with the plan for the workers in the last exercise.
