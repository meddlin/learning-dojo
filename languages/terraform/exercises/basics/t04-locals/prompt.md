# Locals

## Concept

Variables are a configuration's inputs: whoever runs it chooses their values. You also need values worked out *from* the inputs and used in many places, such as a name prefix or a standard set of tags. Writing `"${var.team}-${var.app}"` into twenty resources is repetitive, and one typo gives one resource a different name from the rest. A **local value** gives an expression a name, so it is written once:

```hcl
locals {
  service   = "${var.team}-${var.app}"
  log_group = "/aws/lambda/${local.service}"
}

resource "aws_cloudwatch_log_group" "app" {
  name = local.log_group
}
```

- Declare locals in a `locals` block (plural), one assignment each, and read them as `local.<name>` (singular). A configuration can have several `locals` blocks; each name must be unique across all of them.
- A local can use variables, other locals and (as you will see soon) resource attributes. Order does not matter: Terraform works out which depends on which.

Locals and variables look alike but play different roles:

- A **variable** is set by the caller: with `-var`, a `.tfvars` file, `TF_VAR_` or, for a module, its arguments. It declares a type and perhaps a default. Use one for a choice the caller makes.
- A **local** is set by nothing but its own expression, and has no type or default of its own. Use one for a value that follows from those choices.

A prefix built from the project and the environment should be a local. If it were a variable, someone could pass a prefix that does not match the environment it is deployed to, and every name built from it would mislead. A local cannot be set from outside at all: `-var` with a name that is not a declared variable is an error.

**Tags** are the labels cloud resources carry. Teams use them for cost reports, ownership and automation, so most organisations have a standard set that every resource must have, plus whatever a team adds. `merge` combines maps; when two maps have the same key, **the later argument wins**:

```hcl
merge({ a = 1, b = 2 }, { b = 3, c = 4 })   # { a = 1, b = 3, c = 4 }
```

So the order of the arguments decides who has the last word. Here the defaults come first, so the caller's overrides replace them:

```hcl
locals {
  default_alarm = { period = 60, threshold = 80 }
  alarm         = merge(local.default_alarm, var.alarm_overrides)
}
```

## Your task

In `main.tf` (`project` and `environment` are declared for you), declare three variables:

1. `project`: `string`, default `"shop"`
2. `environment`: `string`, default `"dev"`
3. `extra_tags`: `map(string)`, default `{}` (an empty map): tags the caller wants to add, such as `{ owner = "ada" }`

a `locals` block with these three locals (add more if they help):

1. `name_prefix`: `<project>-<environment>`, for example `"shop-dev"`
2. `common_tags`: every tag in `extra_tags`, plus three **managed tags**: `project` (the project), `environment` (the environment) and `managed_by = "terraform"`. The managed tags always win: with `extra_tags = { managed_by = "console", owner = "ada" }`, `managed_by` stays `"terraform"` and `owner = "ada"` is added.
3. `is_production`: `true` when `environment` is `"prod"`, otherwise `false`

and four outputs that read the locals:

1. `name_prefix` (string): for example `"shop-dev"`
2. `bucket_name` (string): the prefix followed by `-assets`, for example `"shop-dev-assets"`
3. `common_tags` (map of strings): with the defaults, `{ environment = "dev", managed_by = "terraform", project = "shop" }`
4. `is_production` (bool): for example `false`

## Try it

After a Run, open a terminal in the exercise folder and start `terraform console`. Try `local.common_tags`, then `merge({ a = 1 }, { a = 2 })` next to `merge({ a = 2 }, { a = 1 })`.

Then try to set a local from outside: `terraform apply -var 'name_prefix=custom'`. Terraform stops, because no variable has that name. Compare `terraform apply -var 'extra_tags={ owner = "ada", managed_by = "console" }'`.
