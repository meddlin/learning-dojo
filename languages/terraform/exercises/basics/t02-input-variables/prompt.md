# Input variables

## Concept

Hard-coded values make a configuration good for exactly one situation. **Input variables** are its parameters: the same code can build a development and a production environment, or a dozen copies of a service, with different values.

```hcl
variable "region" {
  description = "Where to deploy."
  type        = string
  default     = "eu-west-1"
}

variable "instance_count" {
  type = number          # no default: the caller must supply a value
}
```

- `type` says what kind of value is accepted (`string`, `number`, `bool`, and collections you will meet next). Terraform converts what it can (`"3"` becomes `3` for a `number`) and rejects the rest before anything is changed.
- `default` makes the variable optional. Without a default the variable is **required**: `plan` and `apply` stop and ask for it.

Use a variable with `var.<name>`. Inside a string, `${ ... }` inserts the result of any expression (this is **interpolation**):

```hcl
output "bucket_name" {
  value = "${var.project}-logs-${var.region}"
}
```

Values reach a root module in several ways, from lowest to highest priority:

1. the variable's `default`;
2. environment variables named `TF_VAR_<name>` (`export TF_VAR_region=us-east-1`);
3. a `terraform.tfvars` file (or any `*.auto.tfvars`) in the folder, loaded automatically;
4. `-var-file=prod.tfvars` and `-var 'region=us-east-1'` on the command line.

A `.tfvars` file contains only assignments:

```hcl
region         = "us-east-1"
instance_count = 3
```

## Your task

In `main.tf`:

1. Declare `name`: a `string` with the default `"world"`.
2. Declare `team`: a `string` with **no default**, so it is required.
3. Declare `port`: a `number` with the default `8080`.
4. Output `greeting`: `Hello, <name>!` (so `Hello, world!` by default).
5. Output `team_greeting`: `<name> is on the <team> team.`, for example `Ada is on the data team.`
6. Output `url`: `http://<name>.internal:<port>`, for example `http://world.internal:8080`.

Give the variables a `description`, too.

## Try it

Your exercise folder has a `terraform.tfvars` that sets `team`. Press **Run**: `apply` picks it up by itself. Delete the file and Run again: Terraform asks you for `team` in the terminal. Then try `terraform apply -var 'name=Ada'` in a terminal in that folder.
