# Optional attributes and null

## Concept

### null means "not set"

`null` is the absence of a value. Setting a resource argument to `null` is exactly the same as leaving the argument out, so the provider's default applies. That makes it the natural way to say "only if the caller asked for it":

```hcl
resource "aws_instance" "app" {
  ami           = var.ami_id
  instance_type = "t3.small"
  key_name      = var.ssh_key_name   # null: no SSH key pair at all
}
```

A variable is **nullable** unless you say otherwise: a caller who passes `null` replaces the default with `null`. When `null` should mean "use the default" instead, declare `nullable = false`:

```hcl
variable "backup_retention_days" {
  type     = number
  default  = 7
  nullable = false   # passing null now gives 7
}
```

### Optional object attributes

An object type normally requires every attribute. For settings objects that is a burden: callers want to give the name and accept sensible defaults for the rest. `optional(type)` makes an attribute optional (it is `null` when missing), and `optional(type, default)` fills in a default:

```hcl
variable "database" {
  type = object({
    name           = string                    # required
    engine_version = optional(string)          # null when not given
    multi_az       = optional(bool, false)
    backups = optional(object({
      retention_days = optional(number, 7)
      window         = optional(string, "03:00-04:00")
    }), {})                                    # {} gets the nested defaults filled in
  })
}
```

With `database = { name = "orders" }`, Terraform fills in the rest before your code sees it, so `var.database.backups.retention_days` is `7` and `var.database.engine_version` is `null`. You never have to check whether an attribute exists.

### Falling back

Four tools cover the rest:

```hcl
coalesce(var.owner, var.team, "unassigned")   # the first argument that is not null (or "")
lookup(var.labels, "tier", "standard")        # a map value, or a default when the key is missing
try(local.config.database.port, 5432)         # the first expression that works without an error
can(regex("^[a-z]+$", var.name))              # true if the expression works, false if it errors
```

`try` is for data whose shape you do not control, typically decoded from JSON or YAML or typed `any`: `local.config.database.port` fails if there is no `database`, or no `port` inside it, and `try` turns either failure into the fallback. Prefer `optional()` and `lookup` where you can, because they say precisely what may be missing; `try` hides every error in its first argument, typos included.

`can` is most useful in validations:

```hcl
validation {
  condition     = can(cidrhost(var.vpc_cidr, 0))
  error_message = "vpc_cidr must be a CIDR block such as 10.0.0.0/16."
}
```

## Your task

In `main.tf`:

1. Finish the type of the variable `service` (`name` is there already). Its default is `{ name = "cart" }`. Every attribute except `name` is optional:

   | Attribute | Type | When not given |
   | --- | --- | --- |
   | `name` | `string` | required |
   | `port` | `number` | `8080` |
   | `replicas` | `number` | `2` |
   | `public` | `bool` | `false` |
   | `owner` | `string` | `null` |
   | `tags` | `map(string)` | `{}` |
   | `health_check` | object with `path` (`string`, default `"/healthz"`) and `interval` (`number`, default `30`), both optional | the object with both defaults |

2. Add a `validation` to `service`: `name` must start with a lower-case letter and contain only lower-case letters, digits and hyphens. Use `can` and `regex`. `"cart-api"` is fine; `"Cart Service"` is rejected.
3. Make `log_retention_days` (a `number`, default `30`, declared for you) treat `null` as "use the default".
4. Outputs (`raw_settings`, of type `any` and default `{}`, is declared for you; think of it as settings decoded from a team's YAML file):
   - `settings`: `var.service` itself, so you can see the defaults Terraform filled in.
   - `summary` (string): `<name>: <replicas> replicas on port <port>, <public or internal>, checked every <interval>s`. The default gives `"cart: 2 replicas on port 8080, internal, checked every 30s"`.
   - `health_check_url` (string): `http://<name>.internal:<port><path>`, for example `"http://cart.internal:8080/healthz"`.
   - `owner` (string): the service's `owner`, or `"platform"` when it has none.
   - `cost_centre` (string): the service's `cost-centre` tag, or `"shared"` when it has no such tag.
   - `db_port` (number): `raw_settings.database.port`, or `5432` when `raw_settings` has no `database`, or its `database` has no `port`.
   - `log_retention_days` (number): the value of `var.log_retention_days`.

## Try it

After a Run, try `terraform apply -var 'service={ name = "search", public = true }'` and look at `settings`. Then pass `-var 'log_retention_days=null'` with and without your `nullable` line.

In `terraform console`: `coalesce(null, "", "x")`, `try(var.raw_settings.database.port, "none")` and `can(regex("^[a-z]", "Cart"))`.
