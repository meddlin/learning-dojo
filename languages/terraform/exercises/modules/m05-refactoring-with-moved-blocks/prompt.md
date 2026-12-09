# Refactoring with moved blocks

## Concept

Terraform knows each object it manages by its **address** in the state: `aws_instance.web`, `aws_subnet.private[0]`, `module.logging.aws_s3_bucket.this`. Code changes that are harmless in any other language change those addresses:

- renaming a resource (`aws_instance.web` becomes `aws_instance.frontend`);
- switching from `count` to `for_each` (`aws_subnet.private[0]` becomes `aws_subnet.private["eu-west-1a"]`);
- moving resources into a module (`aws_s3_bucket.logs` becomes `module.logging.aws_s3_bucket.this`).

Terraform cannot guess that the new block describes the old object. It sees an object in the state that is no longer in the configuration (destroy it) and a block with nothing in the state (create it). For a bucket full of logs or a production database, that plan is a disaster.

A **`moved` block** tells Terraform where an object went:

```hcl
moved {
  from = aws_instance.web
  to   = aws_instance.frontend
}

moved {
  from = aws_subnet.private[0]
  to   = aws_subnet.private["eu-west-1a"]
}

moved {
  from = aws_s3_bucket.logs
  to   = module.logging.aws_s3_bucket.this
}
```

The plan then says *aws_instance.web has moved to aws_instance.frontend* and changes nothing in the real world; the apply only updates the state. Both sides are addresses, not strings. A move can name a single instance (`[0]`), a whole resource, or a whole module call (`from = module.db`, `to = module.database` moves everything inside). It cannot change a resource's type (apart from a few conversions that providers support, such as `null_resource` to `terraform_data`), and it cannot move objects to another state.

Moved blocks live in the code, so they are reviewed in the pull request and work for every environment and every copy of the state that applies the change later. Leave them in place for a while after the refactor; in a shared module, keep them for good, because you do not know when each caller will upgrade.

The opposite case, a resource you want Terraform to **stop managing without destroying it** (it moves to another configuration, or someone else takes over), is a `removed` block:

```hcl
removed {
  from = aws_instance.legacy_bastion

  lifecycle {
    destroy = false # forget it, leave the real server running
  }
}
```

Before Terraform 1.1 there were no moved blocks, and people ran `terraform state mv aws_instance.web aws_instance.frontend` (and `terraform state rm` instead of `removed`) by hand, once for each state, at the right moment. You will still meet those commands, but the blocks are safer: they are reviewed, they show up in the plan, and nobody can forget to run them.

## Your task

`before/main.tf` in your exercise folder is the configuration as it was: a bucket, two servers created with `count` over `["api", "web"]`, and a database. A colleague has refactored it into the `main.tf` you were given:

- `terraform_data.bucket` was renamed to `terraform_data.log_bucket`;
- `terraform_data.server` now uses `for_each` over the server names (in the old layout, `api` was index 0 and `web` index 1);
- the database moved into `modules/database`, called as `module "database"`, where the resource is `terraform_data.this`.

The tests apply `before/` first, then your `main.tf` to the same state. Add `moved` blocks to `main.tf` so that all four objects keep their identities. The tests compare these outputs, already declared, with the ids the old layout recorded:

1. `log_bucket_id` (string): must equal the old bucket's id.
2. `server_ids` (map(string), by name): `server_ids["api"]` must equal the old `server[0]`'s id, and `server_ids["web"]` the old `server[1]`'s.
3. `database_id` (string): must equal the old database's id.

Do not change the resources, the module call or the outputs.

## Try it

See the plan your moved blocks fix. In a terminal in the exercise folder (if you have pressed Run already, delete `terraform.tfstate` first):

```
terraform -chdir=before init
terraform -chdir=before apply -auto-approve   # the old layout, with its own state
mv before/terraform.tfstate .                  # hand that state to main.tf
terraform init
terraform state list                           # the old addresses
terraform plan
```

Without moved blocks the plan is *4 to add, 4 to destroy*. With them, it lists four *has moved to* lines and *0 to add, 0 to change, 0 to destroy*. Apply it and run `terraform state list` again.
