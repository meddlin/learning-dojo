# Calling a module

## Concept

A **module** is a folder of `.tf` files. You have been writing one all along: the folder you run Terraform in is the **root module**. When a configuration calls another folder with a `module` block, that folder becomes a **child module**, and everything it declares is created once for each call.

Modules are how teams stop copying and pasting. Instead of forty lines of `aws_s3_bucket`, versioning, encryption and tags for every bucket, someone writes a bucket module once, and each new bucket takes a few lines:

```hcl
module "invoices" {
  source = "./modules/bucket" # where the module's code lives

  name        = "invoices" # inputs: the module's variables
  environment = "prod"
}
```

- `source` says where the code is. A path that starts with `./` or `../` is a folder in the same repository.
- Every other argument sets one of the module's **input variables**. Variables without a default must be set; the others are optional.
- The label (`"invoices"`) names this call. Call the same module twice with different labels and you get two independent sets of resources.

A module's **outputs** are its only interface. The caller reads them as `module.<label>.<output>`, for example `module.invoices.arn`. The resources inside are private: `module.invoices.aws_s3_bucket.this` is an error. If callers need a value, the module's author adds an output for it, which leaves the author free to restructure the inside without breaking anyone.

```hcl
resource "aws_cloudfront_distribution" "cdn" {
  origin {
    domain_name = module.invoices.domain_name # an output of the module
    origin_id   = "invoices"
  }
  # ...
}
```

Modules do not have to live in your repository. Most real configurations also use shared ones from the **Terraform Registry** or a **git** repository, and pin a version so that a change upstream cannot surprise them:

```hcl
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws" # registry: <namespace>/<name>/<provider>
  version = "~> 5.8"                        # 5.8 or any later 5.x

  name = "main"
  cidr = "10.0.0.0/16"
}

module "dns" {
  source = "git::https://github.com/acme/terraform-dns.git?ref=v1.4.0" # a git tag
}
```

`version` only works with registry sources; for git, pin a tag or a commit with `?ref=`. Either way, **`terraform init`** fetches the code into `.terraform/modules/` (a local folder is only recorded, not copied). Add or change a `module` block and Terraform refuses to plan until you run `init` again.

## Your task

Your exercise folder has a module in `modules/bucket/`, split the usual way into `variables.tf` (its inputs), `main.tf` (what it builds) and `outputs.tf`. Read it first: it is the module's documentation.

- Inputs: `name` (string, required), `environment` (string, required), `versioning` (bool, default `true`), `tags` (map(string), default `{}`).
- Outputs: `id`, `name` (the full name, such as `"acme-dev-logs"`), `arn`, `versioning`, `tags`.

In `main.tf`, where the variable `environment` (a string, default `"dev"`) and the five outputs are declared for you:

1. Call the module as `module "logs"`, with `name = "logs"` and the environment from `var.environment`.
2. Call it again as `module "assets"`, with `name = "assets"`, the same environment, versioning turned off, and the tag `team = "web"`.
3. Output `logs_bucket`: the full name of the logs bucket, for example `"acme-dev-logs"`.
4. Output `assets_arn`: the ARN of the assets bucket, for example `"arn:aws:s3:::acme-dev-assets"`.
5. Output `assets_tags`: every tag on the assets bucket, for example `{ environment = "dev", managed_by = "terraform", team = "web" }`.
6. Output `versioning`: an object `{ logs = <bool>, assets = <bool> }` saying whether each bucket keeps old versions.
7. Output `bucket_ids`: an object `{ logs = <id>, assets = <id> }` with each bucket's `id` output.

## Try it

Run `terraform init` in a terminal in the exercise folder: under *Initializing modules* it lists each call (`- logs in modules/bucket`). Press **Run** and look at the resource addresses in the plan: `module.logs.terraform_data.bucket` and `module.assets.terraform_data.bucket`, the same resource in two calls. `terraform state list` shows them too.

Then add a third module block and run `terraform plan` without `init`: Terraform stops with *Module not installed*. In `terraform console`, `module.assets` shows all of a call's outputs as one object.
