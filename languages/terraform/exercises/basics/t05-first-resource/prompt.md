# Your first resource

## Concept

So far your configurations have only computed values. **Resources** are what Terraform is for: each `resource` block describes one infrastructure object (a server, a bucket, a DNS record) that Terraform creates, keeps up to date and, when the block is removed, destroys.

```hcl
resource "aws_instance" "web" {
  ami           = "ami-0c55b159cbfafe1f0"
  instance_type = "t3.micro"
}

output "web_ip" {
  value = aws_instance.web.public_ip
}
```

- The first label is the **resource type**. Its prefix names the provider that manages it (`aws_` is the AWS provider).
- The second label is a **local name**, used only inside this configuration. Type and name together form the resource's **address**, `aws_instance.web`, which must be unique.
- The body sets **arguments**: the settings you choose (`ami`, `instance_type`).
- Once created, the resource has **attributes** you can read with `<address>.<attribute>`. They include the arguments and values the provider fills in, such as `id`, `arn` and `public_ip`.

Values the provider fills in do not exist until the object does, so `plan` shows them as **known after apply**:

```
  # aws_instance.web will be created
  + resource "aws_instance" "web" {
      + ami           = "ami-0c55b159cbfafe1f0"
      + id            = (known after apply)
      + instance_type = "t3.micro"
      + public_ip     = (known after apply)
    }

Plan: 1 to add, 0 to change, 0 to destroy.
```

The symbol in front of each resource says what `apply` will do with it:

- `+` create
- `~` update in place: change some arguments of the existing object
- `-/+` replace: destroy the object and create a new one (`+/-` creates the new one first)
- `-` destroy

After `apply`, Terraform writes what it created to the **state** (`terraform.tfstate`): each resource's address and all its attributes, including ids it will need to find the object again. The next `plan` compares the configuration with the state. If nothing differs, the plan says *No changes*, and applying again does nothing. This is **idempotence**: you can apply the same configuration as often as you like, and only real differences cause changes.

This dojo has no cloud account, so the exercises use **`terraform_data`**, a resource built into Terraform itself (no provider to install). It creates nothing outside Terraform; it only keeps a value in the state, which makes it a good stand-in for real resources. (Older code uses `null_resource` for the same job.)

- argument `input`: any value you like, such as a string, a list or an object;
- argument `triggers_replace`: the subject of the next exercise;
- attribute `id`: a unique id, set when the resource is created;
- attribute `output`: a copy of `input`, known after apply.

```hcl
resource "terraform_data" "deploy_marker" {
  input = ["blue", "green"]
}

output "first_colour" {
  value = terraform_data.deploy_marker.output[0]
}
```

## Your task

In `main.tf` (the variables are declared for you):

1. Variables `app_name` (`string`, default `"web"`) and `app_version` (`string`, default `"1.0.0"`).
2. A `terraform_data` resource named `release`, whose `input` is an object with two attributes: `app` (the app name) and `version` (the app version). With the defaults it is `{ app = "web", version = "1.0.0" }`.
3. Output `release_id` (string): the resource's `id` attribute, something like `"5c83efab-3a24-8ad6-7bf6-a92a0daa32d2"`.
4. Output `release_label` (string): `<app>@<version>`, read from the resource's **`output`** attribute (not from the variables). With the defaults, `"web@1.0.0"`.

The tests plan first, then apply, then apply again with the same values and check that the id has not changed.

## Try it

Press **Run**. The terminal shows the plan, with `+ create` and `(known after apply)` for `id` and `output`, then applies it and prints the outputs with the real id. Press Run again: *No changes*, and the same id.

Open a terminal in the exercise folder and look at what the state records: `terraform state list`, then `terraform state show terraform_data.release`. (`terraform.tfstate` is plain JSON, but never edit it by hand.) Change the default of `app_version` and Run: this time the plan shows `~`. Finally, `terraform destroy` shows `-`.
