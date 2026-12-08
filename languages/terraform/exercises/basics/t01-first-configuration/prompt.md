# Your first configuration

## Concept

Terraform is a tool for **infrastructure as code**. Instead of clicking through a cloud console or writing scripts that run step by step, you **declare** the infrastructure you want (networks, servers, DNS records, permissions) in configuration files, and Terraform works out what has to change to make reality match.

The everyday loop has four commands:

```
terraform init      # download the providers and modules the configuration needs
terraform plan      # compare the configuration with what exists; show what would change
terraform apply     # show the plan again, then make those changes
terraform destroy   # remove everything this configuration manages
```

Terraform remembers what it created in a **state** file, so the next `plan` can compare. You will meet state properly later; for now, know that it exists.

Configuration is written in **HCL**, the HashiCorp Configuration Language. Every `.tf` file in a folder belongs to one configuration, the **root module**; the file names are only for people (`main.tf`, `variables.tf` and `outputs.tf` are common). HCL has two building blocks:

- a **block** has a type, zero or more quoted labels, and a body in braces;
- an **argument** inside a body assigns a value to a name.

```hcl
# A block of type "resource" with two labels: the resource type and a local name.
resource "aws_s3_bucket" "logs" {
  bucket = "acme-logs" # an argument

  tags = {
    team = "platform"
  }
}
```

That block creates a real storage bucket in AWS. The exercises in this dojo run entirely on your machine, so they use resources that need no cloud account, but every idea carries over.

Values come in a few literal forms:

```hcl
"a string"          # double quotes only; escapes like \n and \" work
42                  # numbers: 3.14 and -7 too
true                # bools: true or false
["web", "db"]       # a list (or tuple): ordered, written with brackets
{ name = "web" }    # an object (or map): attributes in braces
null                # "no value"
```

Comments start with `#` (or `//`); `/* ... */` spans lines.

**Outputs** are a configuration's results. Terraform prints them after `apply`, `terraform output` shows them later, and modules use them to hand values to whoever calls them:

```hcl
output "region" {
  description = "Where everything is deployed."
  value       = "eu-west-1"
}
```

## Your task

In `main.tf`, declare five outputs:

1. `greeting`: the string `Hello, Terraform!`
2. `answer`: the **number** 42 (not the string `"42"`)
3. `ready`: the bool `true`
4. `languages`: a list of the strings `"hcl"` and `"json"`, in that order
5. `owner`: an object with `name = "Ada"` and `team = "platform"`

Give each one a `description`. The tests do not check descriptions, but your future colleagues will thank you.

## Try it

Press **Run** (Cmd/Ctrl+Shift+Enter). The dojo runs `terraform init` and `terraform validate` in your exercise folder, then `terraform apply` in a terminal, which prints your outputs. Change a value and press Run again: the plan now lists *Changes to Outputs*.

In a terminal in the exercise folder, try `terraform output`, `terraform output -json`, and `terraform console` (type `1 + 2` or `upper("hi")`, then `exit`).
