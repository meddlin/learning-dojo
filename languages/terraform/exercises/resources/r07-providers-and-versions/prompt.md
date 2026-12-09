# Providers and versions

## Concept

Terraform itself knows nothing about AWS, Kubernetes or DNS. **Providers** do: each is a plugin that knows one API and offers its resource and data source types (`aws_instance`, `aws_s3_bucket`, `random_pet`). `terraform init` downloads the providers a configuration needs.

### The terraform block

A configuration says which Terraform and which providers it works with in a `terraform` block:

```hcl
terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 4.0, < 5.0"
    }
  }
}
```

- `required_version` constrains the Terraform CLI. An older or newer Terraform stops with a clear error instead of misreading the code.
- `required_providers` maps a **local name** (`aws`, the prefix of `aws_instance`) to a **source address** and a version constraint. The address is `[hostname/]namespace/type`; the hostname defaults to the public registry, so `hashicorp/aws` means `registry.terraform.io/hashicorp/aws`. Terraform guesses `hashicorp/<name>` for providers you do not list, which works for HashiCorp's own and fails for everyone else's (`cloudflare/cloudflare`, `integrations/github`), so list them all.

### Version constraints

| Constraint | Allows |
| --- | --- |
| `= 5.40.0` (or `5.40.0`) | exactly that version |
| `>= 5.40` | 5.40 or anything newer, 6.x and 7.x included |
| `>= 5.40, < 6.0` | a range: conditions are combined with commas |
| `~> 5.40` | 5.40 and newer, but below 6.0: only the **last** number given may rise |
| `~> 5.40.0` | 5.40.0 and newer patches, but below 5.41 |
| `!= 5.41.2` | anything but a known-bad release |

A common rule: a root configuration pins with `~>` to the major version it was tested with, so a breaking 6.0 never arrives by surprise; a reusable module states only the minimum it needs (`>= 5.40`), so the configurations using it can choose.

### The lock file

The first `terraform init` picks the newest version that satisfies every constraint and records it, with checksums, in **`.terraform.lock.hcl`**:

```hcl
provider "registry.terraform.io/hashicorp/aws" {
  version     = "5.82.2"
  constraints = "~> 5.40"
  hashes = [ ... ]
}
```

Later runs, on any machine, use exactly that version, even after 5.83 is released. Commit the lock file. To move to a newer allowed version, run **`terraform init -upgrade`**, review the change to the lock file, and commit it.

### Configuring providers

Most providers need settings, given in a `provider` block (credentials belong in the environment, never in the code):

```hcl
provider "aws" {
  region = "eu-west-1"
}
```

To use one provider with two configurations, give the extra one an **alias** and pick it with the `provider` meta-argument. CloudFront, for example, only accepts certificates from `us-east-1`:

```hcl
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

resource "aws_acm_certificate" "cdn" {
  provider          = aws.us_east_1
  domain_name       = "cdn.example.com"
  validation_method = "DNS"
}
```

Resources without a `provider` argument use the default (unaliased) configuration.

### The random provider

`hashicorp/random` needs no configuration at all. Its resources generate a value **once**, on create, and keep it in state, so it stays the same on every later apply: `random_pet` (readable names), `random_integer`, `random_shuffle` (pick from a list), `random_id`, and `random_password` (which you will meet with sensitive values). To get a new value on purpose, list the things it depends on in **`keepers`**, a map of arbitrary values: when any of them changes, the resource is replaced and draws again.

```hcl
resource "random_id" "bucket_suffix" {
  byte_length = 4

  keepers = {
    region = var.region # a bucket in a new region gets a new suffix
  }
}

resource "aws_s3_bucket" "logs" {
  bucket = "acme-logs-${random_id.bucket_suffix.hex}"
}
```

## Your task

`main.tf` declares three variables: `environment` (string, default `"dev"`), `image_id` (string, default `"ami-0a1b2c3d4e5f60718"`) and `zones` (list(string), default `["eu-west-1a", "eu-west-1b", "eu-west-1c"]`). Add:

1. A `terraform` block that requires Terraform 1.11 or newer and the provider `hashicorp/random`, under the local name `random`, in any 3.x version from 3.6 on. (The tests cannot see this block, but `terraform init` and the lock file can: see Try it.)
2. A `random_pet` named `server_name`, prefixed with the environment (names like `"dev-witty-otter"`). A new `image_id` means a new server, so it must draw a new name; nothing else may.
3. A `random_integer` named `port` from 8000 to 8999.
4. A `random_shuffle` named `zones` that picks 2 of `var.zones`.

and three outputs:

5. `server_name`: the pet's name (its `id`), for example `"dev-witty-otter"`
6. `port`: the random number, for example `8417`
7. `chosen_zones`: the 2 zones picked, for example `["eu-west-1c", "eu-west-1a"]`

## Try it

Press **Run** (the first one downloads the random provider), then open `.terraform.lock.hcl` in the exercise folder: it records the version chosen and your constraint. Run again: same name, same port, same zones. Change the default of `image_id` and Run: only the name changes.

In a terminal in the exercise folder, run `terraform providers` to see what the configuration requires and where each requirement comes from. Then change the constraint to `"~> 3.5.0"` and run `terraform init`: it refuses, because the locked version no longer fits. `terraform init -upgrade` picks a version that does and rewrites the lock file. Put `"~> 3.6"` back and run `terraform init -upgrade` once more.
