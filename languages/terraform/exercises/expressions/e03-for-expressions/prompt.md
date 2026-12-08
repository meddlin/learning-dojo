# For expressions

## Concept

Terraform has no loop statements. You never write "for each user, append an address to a list". Instead, a **for expression** describes the new collection in one go, built from an existing one. If you know Python's list comprehensions, it is the same idea:

```python
# Python
emails = [f"{u}@example.com" for u in users]
```

```hcl
# Terraform
emails = [for u in var.users : "${u}@example.com"]
```

The brackets decide what comes out. Square brackets build a **list** (strictly, a tuple); braces build a **map** (strictly, an object), and need `key => value`:

```hcl
[for r in ["eu-west-1", "us-east-1"] : upper(r)]
# ["EU-WEST-1", "US-EAST-1"]

{for r in ["eu-west-1", "us-east-1"] : r => "logs-${r}"}
# { "eu-west-1" = "logs-eu-west-1", "us-east-1" = "logs-us-east-1" }
```

Two names before `in` give you more. Over a list, the first is the **index** (from 0); over a map, the **key** and the **value**:

```hcl
[for i, az in ["a", "b", "c"] : "subnet ${i} in ${az}"]
# ["subnet 0 in a", "subnet 1 in b", "subnet 2 in c"]

{for name, size in { web = "t3.small", db = "r6g.large" } : name => upper(size)}
# { db = "R6G.LARGE", web = "T3.SMALL" }
```

An `if` at the end **filters**: only elements where it is true are kept.

```hcl
[for name, size in var.sizes : name if startswith(size, "r6g")]
```

Keys of a map must be unique. If two elements produce the same key, Terraform stops with an error, unless you put `...` after the value: then it **groups**, and each key gets a list of all its values.

```hcl
{for name, region in { a = "eu", b = "us", c = "eu" } : region => name...}
# { eu = ["a", "c"], us = ["b"] }
```

Order matters for lists: a for expression walks a list in order, a map in **key order** (alphabetical), and a set of strings alphabetically too.

You will use for expressions constantly to reshape input into what a resource wants. A common one turns a list of rules into the map that `for_each` needs (you will meet `for_each` in the next track), or drops empty tags before they reach the cloud:

```hcl
resource "aws_instance" "app" {
  ami           = var.ami_id
  instance_type = "t3.small"
  tags          = {for k, v in var.tags : k => v if v != ""}
}
```

## Your task

`main.tf` declares these variables for you:

| Variable | Type | Default |
| --- | --- | --- |
| `users` | `list(string)` | `["ada", "grace", "linus"]` |
| `hosts` | `list(string)` | `["web-1", "web-2", "web-3"]` |
| `settings` | `map(string)` | `{ log_level = "info", db_host = "db.internal", cache_ttl = "300" }` |
| `services` | `map(object({ port = number, team = string, public = bool }))` | four services, below |

```hcl
services = {
  api     = { port = 8080, team = "payments", public = true }
  web     = { port = 443, team = "frontend", public = true }
  worker  = { port = 9000, team = "payments", public = false }
  metrics = { port = 9100, team = "platform", public = false }
}
```

Use a for expression for each output:

1. `emails` (list of strings): `<user>@example.com` for each user, in order: `["ada@example.com", "grace@example.com", "linus@example.com"]`.
2. `host_ips` (map of strings): each host's private address, `10.0.1.<10 + its position>`, counting positions from 0: `{ "web-1" = "10.0.1.10", "web-2" = "10.0.1.11", "web-3" = "10.0.1.12" }`.
3. `env_vars` (map of strings): every setting, with its name upper-cased and prefixed with `APP_`: `{ APP_CACHE_TTL = "300", APP_DB_HOST = "db.internal", APP_LOG_LEVEL = "info" }`.
4. `public_ports` (list of numbers): the port of each **public** service, in service-name order: `[8080, 443]` (api, then web).
5. `service_by_port` (map of strings): the other way round, each port (as the key) to its service name: `{ "443" = "web", "8080" = "api", "9000" = "worker", "9100" = "metrics" }`.
6. `services_by_team` (map of lists of strings): each team to the names of its services, in name order: `{ frontend = ["web"], payments = ["api", "worker"], platform = ["metrics"] }`.

## Try it

`terraform console` is the place to build these: type `[for u in var.users : upper(u)]`, then change it. Try `{for name, s in var.services : s.team => name}` without the `...` and read the error, then add it.

Also compare `[for i, h in var.hosts : i]` with `[for k, v in var.settings : k]`.
