# Validating input

## Concept

A variable's type rejects the wrong *kind* of value, but plenty of values have the right type and are still wrong: an environment called `"prdo"`, a bucket name with capital letters, a CIDR block that is not one. Without a check, such a value travels into the plan, and you find out from a cloud API error halfway through an apply, when some resources have already changed.

A **`validation`** block inside a variable states a rule the value must follow:

```hcl
variable "region" {
  type = string

  validation {
    condition     = contains(["eu-west-1", "eu-central-1"], var.region)
    error_message = "region must be eu-west-1 or eu-central-1: data must stay in the EU."
  }
}
```

- `condition` is a bool expression about the variable; `true` means the value is acceptable.
- `error_message` is what the person running Terraform sees. Write a full sentence that says what is allowed.
- A variable can have **several** `validation` blocks. Terraform checks them all and reports every one that fails, so one rule per block gives the most precise messages.

Terraform checks variables before it plans anything. When a validation fails, `plan` and `apply` stop and nothing changes:

```
Error: Invalid value for variable

  on main.tf line 1:
   1: variable "region" {
    ├────────────────
    │ var.region is "us-east-1"

region must be eu-west-1 or eu-central-1: data must stay in the EU.
```

Functions that help write conditions:

- `contains(list, value)` is true when the value is in the list.
- `length(var.bucket_name) <= 63` limits a string's length (or a collection's size).
- `regex(pattern, string)` returns the part of the string that matches the pattern, and **fails** with an error when nothing matches. `can(expression)` turns "this expression fails" into `false` (and success into `true`), which is what a condition needs: `can(regex("^[a-z0-9.-]+$", var.bucket_name))`. Without `^` and `$` the pattern may match just part of the string.
- `cidrhost(cidr, n)` works out the address of host `n` in a network, and fails when `cidr` is not a valid CIDR block, so `can(cidrhost(var.vpc_cidr, 0))` checks the format and the numbers.
- `floor(x)` rounds down: `floor(x) == x` holds only for whole numbers. Combine range checks with `&&`: `var.port >= 1024 && var.port <= 65535`.

One more setting: by default a variable accepts an explicit `null` (a module call can pass `owner = null`), and the configuration then has to cope with a missing value. **`nullable = false`** rules that out: with a default, `null` means "use the default"; without one, `null` is an error.

```hcl
variable "retention_days" {
  type     = number
  default  = 30
  nullable = false
}
```

The tests for this exercise use `command = plan` with `expect_failures = [var.<name>]`: such a run passes only when that variable's validation rejects the value.

## Your task

`main.tf` declares five variables and a `service` output that shows them all. Add rules so that each variable accepts exactly these values:

1. `name` (`string`, default `"web"`): 3 to 20 characters long, only lowercase letters, digits and hyphens, starting with a letter. `"web"` and `"billing-api-2"` are fine; `"Web_1"`, `"ab"` and `"2fast"` are not.
2. `environment` (`string`, default `"dev"`): one of `"dev"`, `"staging"` and `"prod"`.
3. `cidr_block` (`string`, default `"10.0.0.0/16"`): a valid CIDR block. `"10.0.0.0/33"` and `"10.0.0/16"` are not.
4. `instance_count` (`number`, default `1`): a whole number from 1 to 10. `2.5`, `0` and `11` are not.
5. `owner` (`string`, default `"platform"`): never null. Passing `owner = null` must give the default, `"platform"`.

Give every validation an `error_message` that says what is allowed. Keep the `service` output as it is.

## Try it

Press **Run** with the defaults, then in a terminal in the exercise folder try values that break the rules: `terraform plan -var 'environment=qa'`, `terraform plan -var 'name=Web_1'`, `terraform plan -var 'instance_count=2.5'`. Each stops with your message, before anything is planned. With `-var 'name=X'`, which breaks both rules for names, you see two errors.
