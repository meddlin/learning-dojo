# Environments and workspaces

## Concept

Most systems run in several **environments**: dev for trying things, staging that mirrors production, prod for customers. They should come from the same configuration, so that what you tested is what you ship, and differ only in a few settings: sizes, counts, whether backups run.

One way to hold those differences is a map keyed by environment, so every environment's values sit side by side in code review:

```hcl
locals {
  database_by_environment = {
    dev  = { instance_class = "db.t3.micro", multi_az = false }
    prod = { instance_class = "db.r6g.large", multi_az = true }
  }
  database = local.database_by_environment[var.environment]
}

resource "aws_db_instance" "orders" {
  instance_class = local.database.instance_class
  multi_az       = local.database.multi_az
  # ...
}
```

Indexing a map with a key it does not have fails with "Invalid index", so validate the environment's name before you look it up.

Another way is one variables file per environment, chosen on the command line:

```
terraform apply -var-file=envs/prod.tfvars
```

Whatever holds the settings, **every environment needs its own state**. Apply `envs/prod.tfvars` and then `envs/dev.tfvars` against the same state, and the second apply turns production into dev: it shrinks, resizes or destroys whatever differs. There are two common ways to keep states apart.

**Workspaces** give one configuration and one backend several named states:

```
terraform workspace new staging      # create a workspace and switch to it
terraform workspace select prod      # switch
terraform workspace list             # the current one is marked with *
terraform workspace show             # print the current one
```

Every configuration starts in a workspace called `default`. With the local backend, other workspaces keep their state in `terraform.tfstate.d/<name>/`; with S3, under `env:/<name>/`. Inside the configuration, `terraform.workspace` is the current workspace's name, so the workspace can pick the environment:

```hcl
locals {
  environment = terraform.workspace
}
```

**Separate directories or backends**: `envs/dev/` and `envs/prod/` each have a small root module that calls shared modules and has its own backend block (or one directory initialised per environment with `terraform init -backend-config=envs/prod.s3.tfbackend`).

The trade-off:

| | Workspaces | Separate directories or backends |
| --- | --- | --- |
| Setting up a new environment | one command | a folder or a backend file |
| Which environment you are changing | invisible in the code; check `terraform workspace show` | in the path you are in |
| Access control | one backend, one set of credentials for all | prod's state and credentials can be locked down |
| Different structure per environment | awkward | easy |

Workspaces suit short-lived copies of one setup (a feature branch, a test). For long-lived environments, and above all for prod, most teams use separate directories or backends. (HCP Terraform also has "workspaces", but there each one is a separate configuration run with its own state, variables and permissions, closer to the second column.)

## Your task

The shop runs in three environments:

| Environment | `instance_count` | `instance_type` | `backups` |
| --- | --- | --- | --- |
| `dev` | 1 | `"t3.small"` | `false` |
| `staging` | 2 | `"t3.medium"` | `true` |
| `prod` | 3 | `"m6i.large"` | `true` |

In `main.tf`:

1. Give the `environment` variable (a `string`, default `null`) a validation: either `null` or one of `"dev"`, `"staging"`, `"prod"`.
2. Put the table in a local map keyed by environment name, each value an object with `instance_count`, `instance_type` and `backups`.
3. Work out the environment: `var.environment` when it is set; otherwise the current workspace's name, except that the `default` workspace means `"dev"`.
4. Look up that environment's settings.
5. Add `resource "terraform_data" "server"` with one instance per `instance_count` and `input = { name = "shop-<environment>-<n>", instance_type = ... }`, numbered from 1: `"shop-prod-1"`, `"shop-prod-2"`, ...
6. Output `environment`: the environment's name, such as `"dev"`.
7. Output `settings`: its settings object, such as `{ instance_count = 1, instance_type = "t3.small", backups = false }`.
8. Output `server_names`: the servers' names in order, such as `["shop-dev-1"]`.

The tests run in the `default` workspace and set `environment` where they need another one.

## Try it

Your exercise folder has `envs/dev.tfvars`, `envs/staging.tfvars` and `envs/prod.tfvars`. In a terminal there:

1. Press **Run**: the `default` workspace, so dev and one server.
2. `terraform workspace new staging`, then Run again: a fresh, empty state, and two staging servers. `terraform workspace list` shows both workspaces; `ls terraform.tfstate.d` shows where staging's state lives. Go back with `terraform workspace select default`.
3. Now the mistake to avoid: `terraform apply -var-file=envs/prod.tfvars` in the default workspace turns its dev server into a prod one and adds two more. Press Run again and the plan destroys two of them. One state holds one environment.
