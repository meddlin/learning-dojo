# Importing existing resources

## Concept

Most teams adopt Terraform with infrastructure already running: buckets made in the console, servers made by a script, DNS records from the days before anyone wrote code. Writing a matching `resource` block is not enough. Terraform only knows about objects in its state, so it would plan to **create** a second bucket (which fails, because the name is taken) or a second server. Deleting and recreating the real thing would mean downtime, a new IP address, or lost data.

**Importing** puts an existing object into state, under an address in your configuration, without changing it. Since Terraform 1.5 you write it as an `import` block next to the resource:

```hcl
import {
  to = aws_s3_bucket.logs
  id = "acme-logs-2019"
}

resource "aws_s3_bucket" "logs" {
  bucket = "acme-logs-2019"
}
```

- `to` is the resource address that will own the object.
- `id` is how the provider finds it. Each resource type documents its own format in the "Import" section of its documentation: a bucket's name, a security group's `sg-0123abcd`, a DNS record's `ZONEID_name_TYPE`.

`terraform plan` then says `will be imported`, and `apply` reads the object into state. Nothing is created. Once the object is in state the import block does nothing, so it can stay as a record of where the object came from, or be deleted.

**The configuration has to match the real object.** After the import, Terraform compares the object with your configuration like any other plan. A different argument that can be updated becomes an update in place; a different argument that **forces replacement** turns the import into "import, destroy, create again":

```
  # aws_instance.web must be replaced
  # (imported from "i-0abc123def4567890")
  # Warning: this will destroy the imported resource
      ~ ami = "ami-0aaa" -> "ami-0bbb" # forces replacement
```

Always read the plan of an import before you apply it.

You do not have to write the resource block by hand. With import blocks and **no** resource blocks for them, Terraform can draft the configuration from the real objects:

```
terraform plan -generate-config-out=generated.tf
```

`generated.tf` lists every argument, defaults and `null`s included. Review it, trim it, move it into your own files. (It works for import blocks without `for_each`.)

To adopt many similar objects, give the import block `for_each` (Terraform 1.7 and later) and the resource the same keys:

```hcl
locals {
  legacy_queues = {
    orders   = "https://sqs.eu-west-1.amazonaws.com/123456789012/orders"
    invoices = "https://sqs.eu-west-1.amazonaws.com/123456789012/invoices"
  }
}

import {
  for_each = local.legacy_queues
  to       = aws_sqs_queue.legacy[each.key]
  id       = each.value
}

resource "aws_sqs_queue" "legacy" {
  for_each = local.legacy_queues
  name     = each.key
}
```

Before import blocks there was only the command `terraform import aws_s3_bucket.logs acme-logs-2019`. It still works, but it writes to state straight away, one object at a time, with no plan to review and nothing for a colleague to see in code review. Prefer import blocks.

## Your task

Before this team used Terraform, somebody set up a few things by hand. Here they are stand-ins made with the `random` provider, whose resources support import:

| What | Resource address | Import id |
| --- | --- | --- |
| the API's port, picked from 8000-8999 | `random_integer.api_port` | `"8443,8000,8999"` (result, min, max) |
| the suffix of the log bucket's name | `random_string.bucket_suffix` | `"q7zk2m"` (the value) |
| one port per worker, from 9000-9099 | `random_integer.worker_port["<worker>"]` | `"<port>,9000,9099"` |

The workers and their ports are in `local.existing_worker_ports` in the starter: `blue = 9001`, `green = 9002`, `canary = 9050`.

In `main.tf`:

1. Import `random_integer.api_port` and write its resource block.
2. Import `random_string.bucket_suffix` and write its resource block. Its arguments must agree with what import records; let Terraform draft them for you (see **Try it**).
3. Import every worker port with **one** import block using `for_each`, into `random_integer.worker_port` (a resource with `for_each`, keyed by worker name).
4. Output `api_port`: the API's port as a number, `8443`.
5. Output `bucket_name`: `acme-logs-<suffix>`, so `"acme-logs-q7zk2m"`.
6. Output `worker_ports`: a map from worker name to port number: `{ blue = 9001, canary = 9050, green = 9002 }`.

If Terraform creates or replaces anything instead of importing it, the numbers come out different and the tests say so.

## Try it

Let Terraform draft a resource block. In a terminal in the exercise folder, make a folder `gen` holding one file, `gen/import.tf`, with only the import block for `random_string.bucket_suffix`. Then run `terraform -chdir=gen init` and `terraform -chdir=gen plan -generate-config-out=generated.tf`, and read `gen/generated.tf`. (The tests only use the `.tf` files at the top of the exercise folder, so `gen` does not get in their way.)

Before your first Run, see what a mismatch looks like: set `max` of `api_port` to `9999`, run `terraform init` and `terraform plan` in a terminal, and read what happens to the imported port. Put `max` back.

Press **Run**: the plan says `Plan: 5 to import, 0 to add, 0 to change, 0 to destroy.` Run again: no changes. `terraform state show random_integer.api_port` shows the adopted object.
