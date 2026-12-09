# Conditionals and count

## Concept

One configuration usually serves several environments, and they are not identical: production gets bigger machines, extra copies and backups; a developer's environment gets the cheapest settings that work. Conditions express those differences.

The **conditional expression** picks one of two values:

```hcl
condition ? value_if_true : value_if_false
```

```hcl
resource "aws_db_instance" "main" {
  instance_class      = var.environment == "prod" ? "db.r6g.large" : "db.t4g.micro"
  skip_final_snapshot = var.environment != "prod"
  # ...
}
```

The condition must be a bool. Both results should have the same type: Terraform converts where it can (`true ? 1 : "two"` gives the string `"1"`) and reports an error where it cannot. `null` fits any type, so `cond ? "x" : null` is fine.

Bools come from comparisons (`==`, `!=`, `<`, `>`, `<=`, `>=`) and combine with three operators:

- `a && b` (and) is true when both are: `var.public && var.environment != "prod"`
- `a || b` (or) is true when at least one is: `var.multi_az || var.environment == "prod"`
- `!a` (not) flips it: `!var.debug`

### Optional resources

`count` is a **meta-argument**: Terraform itself handles it, and it works on every resource type. It says how many instances of the resource to create. With a conditional, `count` turns a resource on or off:

```hcl
resource "aws_instance" "bastion" {
  count = var.create_bastion ? 1 : 0

  ami           = var.ami
  instance_type = "t3.nano"
}
```

Going from 1 to 0 destroys the object; going back creates a new one. (Many copies with `count = 3` come later, in the Resources track.)

A resource with `count` is a **list of instances**, even when there is only one: `aws_instance.bastion[0]` is the first, and `aws_instance.bastion` itself has no `public_ip`. When the count can be 0, `aws_instance.bastion[0]` fails, so read an optional resource in one of two ways:

```hcl
# The splat [*] gives the attribute of every instance: a list with zero or one elements.
# one() returns its only element, or null when the list is empty.
output "bastion_ip" {
  value = one(aws_instance.bastion[*].public_ip)
}

# Or guard the index with the same condition as count.
output "bastion_ip_again" {
  value = var.create_bastion ? aws_instance.bastion[0].public_ip : null
}
```

An output whose value is `null` is left out of `terraform output`, which is exactly right for something that does not exist.

## Your task

In `main.tf` (the variables and the backup resource are there already):

1. Variables: `environment` (`string`, default `"dev"`) and `enable_backups` (`bool`, default `false`).
2. Output `instance_type` (string): `"m5.large"` when `environment` is `"prod"`, otherwise `"t3.micro"`.
3. Output `backups_enabled` (bool): `true` when `enable_backups` is true **or** `environment` is `"prod"` (production always has backups), otherwise `false`.
4. Resource `terraform_data.backup` (its `input` stays `"<environment>-backups"`): it must exist exactly when backups are enabled, and not at all otherwise.
5. Output `backup_id` (string or null): the backup's `id` when it exists, `null` when it does not.

## Try it

Press **Run** with the defaults: no backup. Set the default of `enable_backups` to `true` and Run again: the plan shows `terraform_data.backup[0]` will be created (note the index). Set it back: `[0]` is destroyed.

In a terminal, `terraform console` lets you try `true ? "a" : "b"`, `one([])`, `one(["x"])` and `terraform_data.backup[*].id`.
