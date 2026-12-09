# for_each with objects

## Concept

A list of names is rarely enough. Real configurations work from a *catalogue*: each entry has a name and its own settings. A **map of objects** describes that, and `for_each` turns each entry into an instance:

```hcl
variable "buckets" {
  type = map(object({
    versioning  = optional(bool, false)
    expire_days = optional(number)
  }))
  default = {
    logs   = { expire_days = 30 }
    assets = { versioning = true }
  }
}

resource "aws_s3_bucket" "this" {
  for_each = var.buckets
  bucket   = "acme-${each.key}"
}
```

`each.key` is the entry's name (`"logs"`) and `each.value` its object, so `each.value.expire_days` reads one setting.

### Filtering

Often only some entries need a resource. Filter the map **before** `for_each` sees it, with a for expression that has an `if` clause. A local keeps the resource block readable:

```hcl
locals {
  versioned_buckets = { for name, b in var.buckets : name => b if b.versioning }
}

resource "aws_s3_bucket_versioning" "this" {
  for_each = local.versioned_buckets
  bucket   = aws_s3_bucket.this[each.key].id

  versioning_configuration {
    status = "Enabled"
  }
}
```

The filtered map keeps the original keys, so `aws_s3_bucket.this[each.key]` finds the matching bucket. Turning an entry off (setting `versioning = false`) removes exactly one instance, the one with that key.

### Chaining

A resource with `for_each` is itself a map of instances, so it can be the `for_each` of another resource. That says "one of these **per instance** of that":

```hcl
resource "aws_s3_bucket_public_access_block" "this" {
  for_each = aws_s3_bucket.this

  bucket                  = each.value.id
  block_public_acls       = true
  restrict_public_buckets = true
}
```

Here `each.key` is the bucket's key and `each.value` is the **bucket instance**, so `each.value.id` is its id. Add a bucket to the variable and both resources grow by one; remove it and both shrink. Nothing else is touched.

### Outputs keyed like the input

Callers find things by the same names they passed in, so build outputs as maps with the same keys:

```hcl
output "bucket_arns" {
  value = { for name, b in aws_s3_bucket.this : name => b.arn }
}
```

## Your task

`main.tf` declares `services`, a `map(object({ port = number, enabled = optional(bool, true) }))` with the default:

```hcl
{
  web    = { port = 80 }
  api    = { port = 8080 }
  legacy = { port = 8000, enabled = false }
}
```

Add:

1. A `terraform_data` resource named `service`, with one instance per **enabled** service (filter in the `for_each` expression or in a local). Its `input` is `"<name>.internal:<port>"`, for example `"web.internal:80"`.
2. A `terraform_data` resource named `health_check`, with one instance per instance of `terraform_data.service` (`for_each` over the resource itself). Its `input` is an object with two attributes:
   - `service_id`: the `id` of the service it checks
   - `url`: `"http://<the service's output>/healthz"`, for example `"http://web.internal:80/healthz"`
3. An output `endpoints`: service name => the service's `output`, for example `{ api = "api.internal:8080", web = "web.internal:80" }`.
4. An output `service_ids`: service name => the service's `id`.
5. An output `health_checks`: service name => the health check's `output` (the object), for example `{ web = { service_id = "6b2f…", url = "http://web.internal:80/healthz" }, ... }`.

Disabled services appear in none of the outputs.

## Try it

Press **Run** and look at `terraform state list`: two services, two health checks, all keyed by name, and no `legacy`. Set `enabled = false` on `api` in the default and run `terraform plan`: exactly two instances go, `terraform_data.service["api"]` and `terraform_data.health_check["api"]`. In `terraform console`, compare `var.services` with `terraform_data.service` and `{ for k, v in var.services : k => v if v.enabled }`.
