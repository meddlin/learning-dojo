# Preconditions and postconditions

## Concept

Variable validation checks inputs at the edge of a configuration. **Custom conditions** go further: they sit on the resources, data sources and outputs that depend on a fact, and stop the run when the fact does not hold.

A **precondition** states an **assumption**: something that must be true *before* Terraform plans a change to this object. Here an instance assumes the image it was given is built for x86, because the instance type is an x86 type:

```hcl
data "aws_ami" "app" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["app-*"]
  }
}

resource "aws_instance" "app" {
  ami           = data.aws_ami.app.id
  instance_type = "t3.small"

  lifecycle {
    precondition {
      condition     = data.aws_ami.app.architecture == "x86_64"
      error_message = "t3 instances need an x86_64 image; ${data.aws_ami.app.id} is ${data.aws_ami.app.architecture}."
    }
  }
}
```

A **postcondition** states a **guarantee**: something that must be true about the object's *result*, checked once Terraform knows that result (after apply, for values only known then). Inside it, **`self`** is the object itself:

```hcl
resource "aws_instance" "app" {
  # ...

  lifecycle {
    postcondition {
      condition     = self.public_dns != ""
      error_message = "The instance has no public DNS name; is the subnet public?"
    }
  }
}
```

Everything that uses `aws_instance.app` can now rely on that guarantee: if it did not hold, the run stopped at this resource, with an error naming it, instead of failing somewhere later with a confusing message.

**Outputs** take `precondition` blocks too. An output is a promise to whoever reads it (a person, a CI job, another configuration), so it can refuse to hand out a value that would be wrong:

```hcl
output "api_url" {
  value = "https://${aws_lb.api.dns_name}"

  precondition {
    condition     = aws_lb.api.internal == false
    error_message = "api_url is for public clients, but the load balancer is internal."
  }
}
```

### Which one?

- **Variable validation**: is this input acceptable *on its own*? The error points at the variable, so the caller knows they passed something wrong. Use it for formats and ranges.
- **Precondition**: does an assumption this resource makes hold? It can combine variables, other resources and data sources, and the error names the resource that needs it, which is where a reader of the code looks.
- **Postcondition**: did the result come out as promised? Only a postcondition can check values that exist after apply.

All three stop the run when they fail. (The `check` blocks you will meet in the State track only warn.)

## Your task

`main.tf` declares four variables: `name` (string, default `"shop"`), `environment` (string, default `"dev"`), `zones` (list(string), default `["eu-west-1a"]`) and `replicas` (number, default `1`), plus the two resources and the output below without their conditions. Add:

1. A **validation** on `replicas`: it must be a whole number, zero or more (`-1` and `1.5` are rejected).
2. Two **preconditions** on `terraform_data.cluster`:
   - in the `"prod"` environment, `replicas` is at least 2;
   - in the `"prod"` environment, `zones` holds at least 2 zones.

   Other environments accept any valid values.
3. A **postcondition** on `terraform_data.load_balancer`: its `output` (the name it was given, for example `"shop-dev-lb"`) is at most 32 characters long, the limit AWS sets for load balancer names.
4. A **precondition** on the output `endpoint`: `replicas` is greater than 0. A dev cluster may scale to zero, but then there is nothing behind the endpoint.

Write a helpful `error_message` for each, with the offending value in it. The tests check which object reports the failure (for example `expect_failures = [terraform_data.cluster]`), so put each rule exactly where the list says.

## Try it

Press **Run**: the defaults pass every rule. Now set the default of `environment` to `"prod"` and Run again. Read the error: it names the resource and shows your message. Then try a long `name` (more than 25 characters): the plan succeeds, because the postcondition is only checked once the load balancer exists, and the apply fails.

The tests use `terraform test`'s `expect_failures`: a test with `expect_failures = [terraform_data.cluster]` passes only when that object's condition fails, and fails if nothing does or something else does. The validation and the preconditions are tested with a plan, since that is when they are checked; the postcondition needs a full apply.
