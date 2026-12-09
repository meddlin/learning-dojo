# Sensitive values

## Concept

Plans and applies print values, and those printouts end up in terminals, CI logs and pull request comments. Mark secrets **sensitive** and Terraform shows `(sensitive value)` instead:

```hcl
variable "api_token" {
  type      = string
  sensitive = true
}
```

Sensitivity **spreads**. Anything computed from a sensitive value is sensitive too: a string that interpolates it, the result of a function such as `upper()` or `length()`, a comparison, a conditional. Provider schemas mark some attributes themselves, such as `aws_db_instance.password` or `random_password.result`. Marks belong to values, not whole blocks, so an object with one sensitive attribute keeps the others readable.

A root module **output** that contains a sensitive value must say so, or plan stops with "Output refers to sensitive values":

```hcl
output "admin_url" {
  value     = "https://admin:${var.api_token}@admin.internal"
  sensitive = true
}
```

`terraform output` then shows `<sensitive>`; `terraform output -raw admin_url` and `terraform output -json` print the real value, for scripts that need it. Terraform also refuses sensitive values in `for_each` (instance keys are printed everywhere) and will not show a validation's `error_message` that refers to one.

Two functions change the marks:

- **`sensitive(value)`** marks a value Terraform cannot know is secret: the contents of a file read with `file()`, an attribute of a data source whose provider does not mark it, a value decoded from JSON.
- **`nonsensitive(value)`** removes the mark. It is justified only when the result reveals nothing about the secret, such as whether one was supplied at all. Using it to see a password in the plan defeats the point.

```hcl
locals {
  tls_key   = sensitive(file("${path.module}/tls.key"))
  has_token = nonsensitive(var.api_token != "")
}
```

`random_password` makes a password Terraform stores and never prints; `length`, `special` and `override_special` (the special characters it may use) shape it.

**Now the honest part.** `sensitive` only hides values on screen. The **state** stores every attribute in plain text: the generated password, the connection string, anything you passed to a resource. Anyone who can read the state can read the secrets. So:

- protect state: an encrypted backend with tight access, and never commit `terraform.tfstate`;
- prefer secret managers: let AWS create and rotate the database password with `manage_master_user_password = true`, and have applications fetch secrets at run time instead of from Terraform outputs;
- know the newer tools. **Ephemeral resources** (Terraform 1.10) produce values that exist only during one run and are never written to plan or state. **Write-only arguments** (Terraform 1.11), usually named `..._wo`, send a value to the provider without storing it; a `..._wo_version` argument tells the provider when to send a new one:

```hcl
ephemeral "random_password" "db" {
  length = 24
}

resource "aws_db_instance" "orders" {
  # engine, instance_class and the rest
  username            = "app"
  password_wo         = ephemeral.random_password.db.result
  password_wo_version = 1 # increase it to set a new password
}
```

The providers in this dojo have no write-only arguments, so the task sticks to `sensitive`, and you will see the cost in state for yourself.

## Your task

In `main.tf`:

1. Mark the `db_password` variable (a `string`, default `null`) sensitive, and add a validation: either `null` or at least 16 characters long. Do not put the value in the error message.
2. Add `resource "random_password" "db"`: 24 characters, with `-`, `_`, `.` and `~` as the only special characters (others, such as `@`, `:` or `/`, would break a URL).
3. Use `var.db_password` when it is set and the generated password otherwise, and build the connection string `postgresql://app:<password>@db.internal:5432/orders`.
4. Read the payments API key from `payments-api-key.txt` (in your exercise folder) without its trailing newline, and mark it sensitive.
5. Add `resource "terraform_data" "app_release"`, a stand-in for a deployment of the application that is redone whenever a setting changes, with `triggers_replace = { database_url = <connection string>, payments_api_key = <the key>, log_level = "info" }`. Only the first two should be sensitive. (Not `input`: terraform_data copies `input` into its `output` attribute, and the copy loses the marks. Terraform tracks marks on values in your configuration; what a provider computes from them is hidden only if its schema says so.)
6. Output `connection_string`: the connection string, as a sensitive output.
7. Output `password_source`: `"supplied"` when `db_password` is set, otherwise `"generated"`. It must **not** be sensitive.

## Try it

Press **Run**, then in a terminal in the exercise folder:

- `terraform output` shows `connection_string = <sensitive>`, and `terraform output -raw connection_string` prints it;
- `terraform state show terraform_data.app_release` hides the secrets, but open `terraform.tfstate` in the editor and search for `pk_test`: there is the key, and the password, in plain text;
- `TF_VAR_db_password=correct-horse-battery-staple terraform apply`: the plan shows the new connection string only as `(sensitive value)`, and `password_source` turns to `supplied`. In a pipeline, the CI system's secret store would set `TF_VAR_db_password`; a secret typed into a terminal stays in its history.
