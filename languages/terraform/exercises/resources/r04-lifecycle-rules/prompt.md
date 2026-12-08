# Lifecycle rules

## Concept

By default Terraform makes the real object match the configuration: it updates in place when it can, replaces when it must, and destroys first, then creates. A **`lifecycle`** block inside a resource changes those rules. It is a meta-argument block, so it works on every resource type.

### ignore_changes: someone else owns this value

Some values are set once by Terraform and then managed by something else. An autoscaler changes an Auto Scaling group's desired capacity all day; if the configuration says 2, every `apply` would reset it to 2 in the middle of a traffic spike.

```hcl
resource "aws_autoscaling_group" "web" {
  name             = "web"
  min_size         = 1
  max_size         = 10
  desired_capacity = 2

  lifecycle {
    ignore_changes = [desired_capacity]
  }
}
```

Terraform uses `desired_capacity` when it creates the group, then ignores differences in it, whether they come from the autoscaler or from someone editing the `2`. `ignore_changes = all` ignores every argument. Use it sparingly: an ignored argument silently stops following the code.

### replace_triggered_by: rebuild when something else changes

Sometimes a resource must be replaced because of a change *elsewhere*. Here, an autoscaling target has to be recreated whenever the ECS service it scales is replaced:

```hcl
resource "aws_appautoscaling_target" "app" {
  # ...

  lifecycle {
    replace_triggered_by = [aws_ecs_service.app.id]
  }
}
```

The list holds references to resources or their attributes, and what they mean differs:

- a **resource** (`aws_ecs_service.app`) fires when that resource is updated in place *or* replaced;
- an **attribute** (`aws_ecs_service.app.id`) fires only when that attribute's value changes. An id changes only on replacement.

### create_before_destroy: no gap during replacement

When a resource must be replaced, Terraform normally destroys the old one and then creates the new one. For a TLS certificate attached to a load balancer, that order fails (the load balancer still uses the old certificate) or leaves a gap without one. Reverse it:

```hcl
resource "aws_acm_certificate" "site" {
  domain_name       = "example.com"
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}
```

The plan then shows the replacement as `+/-` (create replacement and then destroy) instead of `-/+`. Both objects exist for a moment, so names that must be unique need a suffix or prefix.

### prevent_destroy: a safety catch

```hcl
resource "aws_db_instance" "main" {
  # ...

  lifecycle {
    prevent_destroy = true
  }
}
```

Any plan that would destroy this database, including a replacement, stops with an error. It is a guard against accidents, not a lock: deleting the resource block (and the `lifecycle` block with it) removes the protection too. Because `terraform test` destroys everything it created when it finishes, this exercise does not use it.

## Your task

`main.tf` declares three variables:

- `desired_count`: number, default `2`
- `app_version`: string, default `"1.0.0"`
- `instance_type`: string, default `"t3.small"`

Add three `terraform_data` resources:

1. `autoscaling_group`, whose `input` is `var.desired_count`, and which ignores later changes to its `input`. Once created, an autoscaler would own this number.
2. `release`, whose `input` is `var.app_version`. A new version updates it in place (no lifecycle rules here).
3. `app_server`, whose `input` is `var.instance_type`. Changing the instance type updates it in place, like resizing a real server. It must be **replaced** whenever `release` changes (a new version means a fresh server built from the new image), and the replacement must be created before the old server is destroyed.

and three outputs:

4. `desired_count`: the autoscaling group's `output`
5. `release_id`: the release's `id`
6. `app_server_id`: the app server's `id`

The tests apply several times in a row: they change `desired_count` and expect the original value to stay, resize the server and expect the same id, then release new versions and expect a new server but the same release.

## Try it

Press **Run**. Change the default of `app_version` and run `terraform plan` in a terminal in the exercise folder: `release` will be updated in place, and `app_server` "will be replaced due to changes in replace_triggered_by", marked `+/-` because the replacement is created first. Change `desired_count` instead and the plan shows no changes at all. To push a new count through anyway, `terraform apply -replace=terraform_data.autoscaling_group` replaces it on purpose.

Then give `release` a `lifecycle` block with `prevent_destroy = true`, run `terraform destroy` and read the error. Remove it again before you run the tests.
