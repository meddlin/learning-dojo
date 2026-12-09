# References and replacement

## Concept

Real infrastructure is connected: a subnet lives in a network, a server in a subnet, a DNS record points at a load balancer. You connect resources by **referring** to one resource's attributes in another's arguments:

```hcl
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
}

resource "aws_subnet" "app" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.1.0/24"
}
```

A reference is also a **dependency**. From all the references in a configuration Terraform builds a graph and works in its order: the VPC must exist (and have an id) before the subnet can be created, and on `destroy` the subnet goes first. Resources that do not depend on each other are created in parallel. You never list the order yourself; `terraform graph` prints the graph it found.

Sometimes a dependency is real but invisible in the code. A server's start-up script may download files that it can only read once a permission policy is attached, yet nothing in the server's block refers to the policy. **`depends_on`** states such a hidden dependency:

```hcl
resource "aws_instance" "app" {
  ami                  = var.ami
  instance_type        = "t3.micro"
  iam_instance_profile = aws_iam_instance_profile.app.name

  # The start-up script reads from S3, which works only once this policy is attached.
  depends_on = [aws_iam_role_policy.read_artifacts]
}
```

Keep it as a last resort, for when no reference can express the dependency: a reference says exactly which value is needed, while `depends_on` can make Terraform plan more conservatively than it has to.

### Update or replace?

When an argument changes, the provider decides how the change can be made:

- some arguments can be changed on the existing object: the plan shows `~` (**update in place**) and the id stays the same. Tags on a server, for example;
- others cannot: the plan shows `-/+` (**replace**). The old object is destroyed and a new one created, with a new id. Changing a server's machine image or a subnet's CIDR block works this way, and the provider marks the argument with `# forces replacement`.

Replacement matters: a database that is replaced loses its data, and a server that is replaced gets new addresses. Read every `-/+` in a plan before you approve it.

`terraform_data` lets you choose: a change to `input` updates it in place, and a change to **`triggers_replace`** (any value) replaces it.

```hcl
resource "terraform_data" "schema" {
  input            = var.database_address # a change here: ~ update in place
  triggers_replace = var.schema_version   # a change here: -/+ replace, new id
}
```

```
  # terraform_data.schema must be replaced
-/+ resource "terraform_data" "schema" {
      ~ id               = "450ec3c1-d024-5d90-7ca9-d6c4bef8af40" -> (known after apply)
      ~ output           = "db.internal:5432" -> (known after apply)
      ~ triggers_replace = "v1" -> "v2"
        # (1 unchanged attribute hidden)
    }
```

## Your task

Model a network and a server that runs in it. In `main.tf` (the variables are declared for you):

1. Variables: `network_cidr` (`string`, default `"10.0.0.0/16"`), `server_name` (`string`, default `"web-1"`) and `image_version` (`string`, default `"v1"`).
2. A `terraform_data` resource named `network` whose `input` is `{ cidr = <network_cidr> }`. Changing the CIDR must **update** the network in place.
3. A `terraform_data` resource named `server` whose `input` is an object with `name` (the server name) and `network_id` (the network's `id`, by reference). Renaming the server must **update** it in place; a new `image_version` must **replace** it.
4. Two outputs: `network_id` and `server_id`, the resources' `id` attributes.

The tests apply several times in a row, changing one variable at a time, and compare the ids.

## Try it

Press **Run**, then change the default of `server_name` and Run again: the plan shows `~`. Change `image_version`: `-/+`. Change `network_cidr` and look at what happens to the server (nothing, because the network's id stays the same).

In a terminal, `terraform graph` prints the dependency graph in the DOT language: look for the line `"terraform_data.server" -> "terraform_data.network"`, the edge your reference created.
