# Types and collections

## Concept

Every value in Terraform has a type. There are three **primitive** types:

| Type | Examples |
| --- | --- |
| `string` | `"eu-west-1"`, `""` |
| `number` | `3`, `0.5`, `-10` (one type for integers and decimals) |
| `bool` | `true`, `false` |

and types that group values:

| Type | Written | What it is |
| --- | --- | --- |
| `list(T)` | `["a", "b"]` | ordered, may repeat, every element of type `T` |
| `set(T)` | `["a", "b"]` | no order, no duplicates |
| `map(T)` | `{ env = "dev" }` | string keys to values of type `T` |
| `object({...})` | `{ name = "web", cpus = 2 }` | fixed attributes, each with its own type |
| `tuple([...])` | `["web", 2]` | fixed length, each position with its own type |

A variable's `type` is a contract. Terraform **converts** values where it safely can (`"8080"` becomes `8080` for a `number`, `"true"` becomes `true` for a `bool`, a list with repeats becomes a set without them), and reports an error otherwise, before anything changes.

```hcl
variable "allowed_cidrs" {
  type    = list(string)
  default = ["10.0.0.0/8"]
}

variable "database" {
  type = object({
    engine  = string
    version = number
    backups = bool
  })
}
```

Reading parts of a value:

```hcl
var.allowed_cidrs[0]        # first element (lists and tuples count from 0)
var.labels["owner"]         # a map value by key
var.database.engine         # an object attribute
length(var.allowed_cidrs)   # number of elements, keys or attributes
tolist(var.zones)           # a set as a list (strings come out sorted)
```

One trap: `==` compares types as well as values. A `list(string)` is not equal to the tuple literal `["a", "b"]`, even with the same elements, and a `map` is not equal to an object literal. Convert one side (`tolist(...)`, `tomap(...)`) when you compare collections.

## Your task

In `main.tf`, declare four variables:

1. `ports`: `list(number)`, default `[80, 443]`
2. `tags`: `map(string)`, default `{ env = "dev", team = "platform" }`
3. `zones`: `set(string)`, default `["eu-west-1a", "eu-west-1b"]`
4. `server`: an object with `name` (string), `cpus` (number) and `public` (bool), default `{ name = "web-1", cpus = 2, public = false }`

and six outputs:

1. `first_port`: the first element of `ports`
2. `port_count`: how many ports there are
3. `env`: the value of the `"env"` tag
4. `zone_list`: `zones` as a list
5. `server_label`: `<name> (<cpus> CPUs)`, for example `web-1 (2 CPUs)`
6. `is_public`: the server's `public` attribute

## Try it

After a Run, open a terminal in the exercise folder and start `terraform console`. Try `var.server`, `type(var.ports)`, `tolist(var.zones)`, `toset(["b", "a", "b"])`, and `var.ports == [80, 443]` next to `var.ports == tolist([80, 443])`.
