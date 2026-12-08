# Service platform

## Concept

The platform team runs a shared container platform. Product teams describe their services in one map, and the platform's configuration turns each entry into an instance of a `service` module. Teams should only have to say what is special about their service: everything else comes from the environment's defaults. And a few combinations must never reach production.

In AWS the module would wrap an ECS service, and the shared platform would be the cluster:

```hcl
resource "aws_ecs_cluster" "this" {
  name = "platform-${var.environment}"
}

module "service" {
  source   = "./modules/ecs-service"
  for_each = local.services

  name          = each.key
  cluster_arn   = aws_ecs_cluster.this.arn
  image         = each.value.image
  desired_count = each.value.replicas
}
```

The design choices:

**Two kinds of optional.** `optional(T, default)` fills in a default that is the same everywhere (every service listens on 8080 unless it says otherwise). `optional(T)` leaves `null`, for settings whose default depends on something the type cannot see, such as the environment; a local then fills the nulls in with `coalesce`, which returns its first argument that is not null:

```hcl
variable "buckets" {
  type = map(object({
    versioning = optional(bool, true) # the same default everywhere
    retention  = optional(number)     # null: decided per environment below
  }))
}

locals {
  retention_days = { dev = 7, prod = 365 }

  buckets = {
    for name, b in var.buckets : name => {
      versioning = b.versioning
      retention  = coalesce(b.retention, local.retention_days[var.environment])
    }
  }
}
```

**Resolve settings once.** One local holds every enabled service with its final settings; the module's `for_each`, the outputs and the guard rails all read it, so they always agree about which services exist and what they get. Dropping a disabled service is an `if` at the end of the `for`.

**Dependencies through references.** Passing `terraform_data.platform.id` into the module is enough: Terraform sees the reference and creates the platform first. `depends_on` on a module call is a blunt tool (everything inside waits for everything listed, and whenever one of those changes, the module's data sources are read only at apply, so plans fill with "known after apply"); keep it for when there is no value to pass.

**Validation or precondition?** A `validation` checks one input's own shape: `environment` is dev or prod. A rule about what the configuration worked out (the replicas a service *ends up with* after defaults, in prod) needs the local, so it is a `precondition`. Put the guard rails on the platform resource: every service depends on it, so when a rule fails, nothing is created.

**Aggregating module outputs.** With `for_each`, `module.service` is a map with one object per instance, holding that instance's outputs: `module.service["api"].endpoint`. Totals need care: `sum([])` is an error, not 0.

## Your task

The service module is in `modules/service/main.tf`: read its variables and outputs (you do not need to change it). The starter declares `environment`, the `defaults` local and `terraform_data.platform`. In `main.tf`:

1. Declare `services`: a map of objects, one per service name, with `image` (`string`, required), `replicas` (optional `number`, **no default**, so the environment's default applies), `log_level` (optional `string`, **no default**), `port` (optional `number`, default `8080`), `public` (optional `bool`, default `false`) and `enabled` (optional `bool`, default `true`).
2. A local map of the **enabled** services only, each an object with exactly `image`, `replicas`, `log_level`, `port` and `public`, where `replicas` and `log_level` come from `local.defaults[var.environment]` when the service did not set them. In dev, `api = { image = "registry.example.com/api:1.4.2" }` becomes `{ image = "registry.example.com/api:1.4.2", replicas = 1, log_level = "debug", port = 8080, public = false }`.
3. Two preconditions on `terraform_data.platform` (in a `lifecycle` block), both only for `prod`: every service runs at least 2 replicas, and no service has `log_level` `"debug"`.
4. Module `service` with `source = "./modules/service"`: one instance per entry of your local map, with `name` set to the key, `environment`, `platform_id = terraform_data.platform.id`, and the service's `image`, `replicas`, `log_level`, `port` and `public`.
5. Output `settings`: your local map.
6. Output `endpoints`: a map from service name to its module instance's `endpoint`. With the tfvars in your folder: `{ api = "http://api.dev.internal:8080", web = "https://web.dev.example.com" }`.
7. Output `total_replicas`: the sum of the module instances' `replicas` outputs, and `0` when no service is enabled.

## Try it

Press **Run**: `terraform state list` shows `module.service["api"].terraform_data.deployment` and its siblings. Set `environment = "prod"` in `terraform.tfvars` and Run again: your precondition stops the plan, because web asks for a single replica. Remove `replicas = 1` from web and Run: it gets the prod default of 3. Set `enabled = false` on a service and watch the plan destroy only that module instance.
