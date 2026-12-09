# Collection functions

## Concept

Most of the data in a real configuration is collections: allow-lists of address ranges, tag maps, lists of zones, rosters of people. Terraform has a function for nearly every everyday job on them, so you rarely need anything cleverer.

**Lists** keep their order and may repeat:

```hcl
concat(["22"], ["80", "443"])                   # ["22", "80", "443"]
distinct(["80", "443", "80"])                   # ["80", "443"]  (first occurrence wins)
sort(["web", "api", "db"])                      # ["api", "db", "web"]  (strings, alphabetically)
reverse(["network", "database", "app"])         # ["app", "database", "network"]
slice(["a", "b", "c", "d"], 1, 3)               # ["b", "c"]  (from index 1 up to, not including, 3)
contains(["t3.micro", "t3.small"], "t3.small")  # true
index(["dev", "staging", "prod"], "staging")    # 1
element(["a", "b", "c"], 4)                     # "b"  (wraps around: 4 mod 3 = 1)
flatten([["a", "b"], ["c"], []])                # ["a", "b", "c"]
```

`element` is handy for spreading things round-robin, because a plain index (`list[4]`) fails when it runs past the end.

**Sets** have no order and no duplicates, which is exactly how you think about allow-lists. The set functions accept lists too:

```hcl
setunion(["a", "b"], ["b", "c"])         # ["a", "b", "c"]  everything in either
setintersection(["a", "b"], ["b", "c"])  # ["b"]            only what is in both
setsubtract(["a", "b"], ["b"])           # ["a"]            the first minus the second
```

They return sets; wrap the result in `sort(...)` (or `tolist(...)`) when you want a list in a predictable order.

**Maps** are looked up by key:

```hcl
keys({ b = 2, a = 1 })                           # ["a", "b"]  (always sorted by key)
values({ b = 2, a = 1 })                         # [1, 2]      (in key order)
lookup({ prod = 3 }, "dev", 1)                   # 1           (the default when the key is missing)
merge({ a = 1, b = 2 }, { b = 3 })               # { a = 1, b = 3 }  (later arguments win)
zipmap(["web", "db"], ["10.0.1.5", "10.0.2.5"])  # { db = "10.0.2.5", web = "10.0.1.5" }
```

`var.sizes["dev"]` fails when there is no `"dev"` key; `lookup` with a default does not. And functions nest: `sort(distinct(flatten(...)))` reads from the inside out.

In a real configuration these end up in resource arguments. A security group that admits office and partner ranges, without duplicates:

```hcl
resource "aws_security_group_rule" "https_in" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = sort(setunion(var.office_cidrs, var.partner_cidrs))
  security_group_id = aws_security_group.web.id
}
```

## Your task

`main.tf` declares these variables for you:

| Variable | Type | Default |
| --- | --- | --- |
| `office_cidrs` | `list(string)` | `["203.0.113.0/24", "198.51.100.0/24"]` |
| `vpn_cidrs` | `list(string)` | `["10.8.0.0/16", "203.0.113.0/24"]` |
| `default_tags` | `map(string)` | `{ managed_by = "terraform", team = "platform" }` |
| `tags` | `map(string)` | `{ team = "payments", cost_centre = "cc-1042" }` |
| `environment` | `string` | `"staging"` |
| `instance_types` | `map(string)` | `{ prod = "m6i.large", staging = "t3.medium" }` |
| `subnet_names` | `list(string)` | `["public", "private", "data"]` |
| `subnet_cidrs` | `list(string)` | `["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]` |
| `zones` | `list(string)` | `["eu-west-1a", "eu-west-1b", "eu-west-1c"]` |
| `instance_index` | `number` | `1` |
| `on_call` | `map(list(string))` | `{ payments = ["ana", "ben"], platform = ["chen", "ana"], data = ["dev"] }` |

Add this to `main.tf`:

1. A `validation` block on `environment` that accepts only `"dev"`, `"staging"` or `"prod"`.
2. Output `allowed_cidrs` (list of strings): every range from `office_cidrs` and `vpn_cidrs`, each once, sorted. The defaults give `["10.8.0.0/16", "198.51.100.0/24", "203.0.113.0/24"]`.
3. Output `duplicated_cidrs` (list of strings): the ranges that appear in **both** lists, sorted. The defaults give `["203.0.113.0/24"]`.
4. Output `tags` (map of strings): `default_tags` combined with `tags`, where `tags` wins for a key in both. The defaults give `{ cost_centre = "cc-1042", managed_by = "terraform", team = "payments" }`.
5. Output `tag_keys` (list of strings): the keys of that combined map, `["cost_centre", "managed_by", "team"]`.
6. Output `instance_type` (string): the type for `environment` from `instance_types`, or `"t3.micro"` when there is none. `"staging"` gives `"t3.medium"`, `"dev"` gives `"t3.micro"`.
7. Output `subnets` (map of strings): each subnet name paired with the range at the same position, `{ data = "10.0.2.0/24", private = "10.0.1.0/24", public = "10.0.0.0/24" }`.
8. Output `zone_for_instance` (string): the zone for instance number `instance_index` (counting from 0), going round the zones again when it runs past the last one. With three zones, index `1` gives `"eu-west-1b"`, and so does index `4`.
9. Output `primary_zones` (list of strings): the first two zones, `["eu-west-1a", "eu-west-1b"]`.
10. Output `on_call_engineers` (list of strings): everyone in any `on_call` rota, each once, sorted: `["ana", "ben", "chen", "dev"]`.

## Try it

After a Run, open `terraform console` in the exercise folder and compare `concat(var.office_cidrs, var.vpn_cidrs)` with `setunion(var.office_cidrs, var.vpn_cidrs)`. Try `var.zones[4]` next to `element(var.zones, 4)`, `var.instance_types["dev"]` next to `lookup(var.instance_types, "dev", "none")`, and `reverse(var.zones)`.
