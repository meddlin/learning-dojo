# Writing a module

## Concept

Any folder of `.tf` files can be called as a module, but a good module is designed for its callers. Its variables and outputs are an API: other people's code depends on them, and changing them later breaks that code. Well-written modules share a few habits.

**Typed, described inputs with sensible defaults.** Require only what has no reasonable default (a name, an environment). Group related settings in an object with `optional()` attributes, so that a caller writes only what differs:

```hcl
variable "queue" {
  description = "Queue settings. Every attribute has a default."
  type = object({
    retention_days = optional(number, 4)
    fifo           = optional(bool, false)
    dead_letter    = optional(bool, true)
  })
  default = {}
}
```

A caller can write `queue = { fifo = true }`, or leave `queue` out: the default `{}` is converted to the object type, and every missing attribute takes its default.

**Validation at the boundary.** A clear error at plan time beats a cryptic one from the cloud API halfway through an apply:

```hcl
  validation {
    condition     = var.queue.retention_days >= 1 && var.queue.retention_days <= 14
    error_message = "queue.retention_days must be between 1 and 14."
  }
```

**No hard-coded environment details.** A module that contains `"prod"`, a region, an account id or a production-sized instance type can only ever build one thing. Take such values as inputs and derive the rest in `locals`. For the same reason, reusable modules have no `provider` blocks and no backend: the root module configures those, and the module only states which providers it needs (`required_providers`).

```hcl
locals {
  base_name  = "${var.name}-${var.environment}"
  queue_name = var.queue.fifo ? "${local.base_name}.fifo" : local.base_name
}
```

**Structured outputs.** Give callers what they need to build on the module, shaped for how they will use it. A map keyed by a stable name is easier to loop over than several lists that must be kept in step:

```hcl
output "queue" {
  value = {
    url = aws_sqs_queue.this.url
    arn = aws_sqs_queue.this.arn
  }
}
```

The usual layout is `main.tf`, `variables.tf`, `outputs.tf` and `versions.tf` (for `required_version` and `required_providers`), plus a `README.md`, an **`examples/`** folder and a `tests/` folder. Each example is a small root module that calls the module with a relative source such as `source = "../.."` and can be applied on its own. Examples double as tests: a run block in `tests/` can apply an example instead of the module itself, which checks the module the way a caller uses it.

```hcl
run "minimal_example_applies" {
  module {
    source = "./examples/minimal"
  }

  assert {
    condition     = output.queue_name == "orders-dev"
    error_message = "Expected the minimal example's queue to be orders-dev."
  }
}
```

`terraform init` also installs the modules that test files use, so the example's `../..` resolves to the module under test.

## Your task

`main.tf` in your exercise folder is the module. `examples/basic/main.tf` calls it with only the required inputs: read it to see the module from the caller's side. The variables `name`, `environment`, `server` and `tags` (a `map(string)`, default `{}`) and the four outputs are declared for you. Complete them:

1. `name` (string, required): validate that it contains only lowercase letters, digits and hyphens, and starts with a letter. `"web"` and `"api-v2"` pass; `"Web"`, `"web_server"` and `"2fa"` do not.
2. `environment` (string, required): validate that it is `"dev"`, `"staging"` or `"prod"`.
3. `server`: make its type an object with the optional attributes `size` (string, default `"small"`), `instances` (number, default `1`) and `public` (bool, default `false`), and keep `default = {}`. Validate that `size` is `"small"`, `"medium"` or `"large"`.
4. In `locals`, turn the size into an instance type: small is `"t3.small"`, medium `"t3.medium"`, large `"t3.large"`.
5. Create `resource "terraform_data" "server"` with one instance per `server.instances`. Server number *n* (counting from 1) is named `<name>-<environment>-<n>`, such as `"web-dev-1"`; store its name, instance type, `public` and tags in `input`.
6. Output `names` (list(string)): the server names in order, such as `["api-prod-1", "api-prod-2"]`.
7. Output `instance_type` (string): such as `"t3.small"`.
8. Output `tags` (map(string)): the caller's `tags` plus `name`, `environment` and `managed_by = "terraform"`, such as `{ environment = "prod", managed_by = "terraform", name = "api", team = "payments" }`.
9. Output `servers`: a map from each server's name to an object with its `id`, `instance_type` and `public`, such as `{ "web-dev-1" = { id = "1f0c79ad-...", instance_type = "t3.small", public = false } }`.

## Try it

Press **Run**: it applies the module as a root module, with the values in `terraform.tfvars`. Then run the example in a terminal in the exercise folder: `terraform -chdir=examples/basic init`, then `terraform -chdir=examples/basic apply`. The example is a root module of its own, with its own state; its plan shows the server as `module.web.terraform_data.server[0]`.

Try the validations from the outside, too: `terraform plan -var environment=production` should stop with your error message.
