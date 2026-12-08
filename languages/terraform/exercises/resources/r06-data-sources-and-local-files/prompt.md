# Data sources and local files

## Concept

A **resource** is something the configuration **manages**: Terraform creates it, records it in state, updates or replaces it when the configuration changes, and deletes it on `destroy`. A **data source** is something the configuration only **reads**: an object that exists already (made by hand, by another team, by another configuration) or information the provider can look up. Terraform never changes or deletes it.

```hcl
# Look up the default VPC and the newest Ubuntu image: both exist already.
data "aws_vpc" "default" {
  default = true
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_instance" "app" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"
}
```

A data block looks like a resource block, and its arguments are the query. Its **attributes** are the answer, read as `data.<type>.<name>.<attribute>` (`data.aws_ami.ubuntu.id`). Terraform reads data sources while it plans, so the plan already knows the answer; a data source whose arguments depend on something not created yet is read during apply instead.

### The local provider

`hashicorp/local` has both kinds for files on your machine, which makes it a good stand-in for the real thing:

- `data "local_file"` reads a file. Besides `content` it offers `content_base64` and checksums such as `content_sha256`.
- `resource "local_file"` writes a file. It is a managed object like any other: change its `content` or `filename` and Terraform replaces it (deletes the old file, writes the new one); `terraform destroy` deletes it.

```hcl
data "local_file" "public_key" {
  filename = "${path.module}/keys/deploy.pub"
}

resource "local_file" "inventory" {
  filename = "${path.module}/generated/hosts.ini"
  content  = "[web]\n${aws_instance.app.private_ip}\n"
}
```

**`path.module`** is the folder of the configuration. Use it for every path, so the configuration works wherever it is run from (and, later, when it becomes a module inside another configuration).

How is `data "local_file"` different from the `file()` function from the expressions track? `file()` is a function, not part of the dependency graph, so it can only read files that exist when the run starts. A data source is part of the dependency graph: it can wait for a resource that creates the file, and it gives you extra attributes like checksums. In real configurations the difference is bigger still, because most data sources ask a cloud API.

## Your task

Your exercise folder has two support files, `config/app.json` and `config/staging.json`:

```json
{
  "name": "shop",
  "version": "2.4.1",
  "port": 8080,
  "features": ["search", "checkout", "reviews"]
}
```

`main.tf` already requires the `hashicorp/local` provider and declares the variable `config_file` (string, default `"app.json"`). Add:

1. A data source `local_file` named `config` that reads `"${path.module}/config/${var.config_file}"`.
2. A local holding the decoded JSON.
3. A resource `local_file` named `env_file` that writes `"${path.module}/generated/<name>.env"` (`generated/shop.env` for `app.json`), with one line per setting, each ending with a newline:

   ```
   APP_NAME=shop
   APP_VERSION=2.4.1
   APP_PORT=8080
   APP_FEATURES=search,checkout,reviews
   ```

and five outputs:

4. `app_name`: string, `"shop"`
5. `port`: the **number** `8080`
6. `features`: list of strings in file order, `["search", "checkout", "reviews"]`
7. `config_sha256`: the data source's `content_sha256` attribute
8. `env_file`: the `filename` of the env file resource

With `config_file = "staging.json"` everything follows the other file: `app_name` is `"shop-staging"`, and the env file is `generated/shop-staging.env`.

## Try it

Press **Run**: the apply creates `generated/shop.env` in your exercise folder. Open it, then run `terraform state list`: the resource is there, the data source too (as `data.local_file.config`), but only the resource is managed.

Change `"port"` in `config/app.json` and Run again: the plan reads the new value and replaces the env file. Run `terraform destroy` in a terminal: the env file goes, `config/app.json` stays. Generated files do not belong in version control, so in a real repository add `generated/` to `.gitignore`.
