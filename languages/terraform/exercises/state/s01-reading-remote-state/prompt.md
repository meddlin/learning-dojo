# Reading remote state

## Concept

After every apply, Terraform writes down what it manages in its **state**: for each resource address in your configuration (`aws_instance.web`) the id of the real object (`i-0abc123`), all its attributes, what it depends on, and the root module's outputs. The next plan reads the state, refreshes those objects and compares them with your configuration. Without state, Terraform cannot tell "create this" from "this already exists".

That makes state precious, and once more than one person works on a configuration it has to be:

- **shared**: state on one laptop means nobody else can plan safely. Teams keep it in a remote **backend**.
- **locked**: two applies at the same time against the same state can both write it, and one of them loses track of objects. Backends that support locking take a lock for every operation that writes state.
- **protected**: it holds every attribute in plain text, secrets included (more on that in s03).

The backend is set in the `terraform` block. The default is the local file you have been using:

```hcl
terraform {
  backend "local" {
    path = "terraform.tfstate"
  }
}
```

A team might use Amazon S3, with a lock file next to the state (Terraform 1.10 and later; older setups lock with a DynamoDB table):

```hcl
terraform {
  backend "s3" {
    bucket       = "acme-terraform-state"
    key          = "network/prod.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

or HCP Terraform, which stores state, locks it and keeps its history:

```hcl
terraform {
  cloud {
    organization = "acme"

    workspaces {
      name = "network-prod"
    }
  }
}
```

A backend block cannot use variables, and changing it means running `terraform init` again, which offers to copy the existing state across.

Look at and change state with the `terraform state` commands, never with a text editor:

```
terraform state list                        # every resource address in the state
terraform state show aws_instance.web       # one object's attributes
terraform state mv aws_instance.web aws_instance.app   # rename (a moved block is better)
terraform state rm aws_instance.legacy      # forget an object without destroying it
terraform state pull > backup.tfstate       # download a copy before anything risky
```

Hand edits skip every check, and the `serial` and `lineage` fields that stop an old copy overwriting a newer one are easy to get wrong.

Large setups are split into several configurations, each with its own state: the network team owns the VPC, application teams build inside it. The **`terraform_remote_state`** data source reads the outputs of another configuration's state:

```hcl
data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = "acme-terraform-state"
    key    = "network/prod.tfstate"
    region = "eu-west-1"
  }
}

resource "aws_instance" "app" {
  ami           = "ami-0c55b159cbfafe1f0"
  instance_type = "t3.micro"
  subnet_id     = data.terraform_remote_state.network.outputs.public_subnet_ids[0]
}
```

`config` takes the same settings as that backend's block. `outputs` is an object with one attribute per output of the other configuration, with the types they had there. Reading an output the state does not have is an error; the optional `defaults = { <output> = <value> }` argument fills in outputs that are missing, which helps while another team is still rolling a new output out.

Remote state is convenient, but it couples you to another team's state location and output names, and reading it needs access to their whole state file, secrets and all. Often better: look the objects up with the provider's own data sources (`data "aws_vpc" "main" { tags = { Name = "main" } }`), or have the producing team publish the values to a shared store such as SSM Parameter Store or Consul.

## Your task

Your exercise folder has `state/network-dev.tfstate` and `state/network-prod.tfstate`: the state of the network team's configuration (`network/main.tf`) in two environments. They hold these outputs:

| Output | Value in dev |
| --- | --- |
| `vpc_id` | `"vpc-0d3f5a1b2c4e6a7b8"` |
| `vpc_cidr` | `"10.10.0.0/16"` |
| `private_subnets` | `{ "eu-west-1a" = { id = "subnet-0a1b2c3d4e5f60718", cidr = "10.10.1.0/24" }, "eu-west-1b" = { id = "subnet-0b2c3d4e5f6071829", cidr = "10.10.2.0/24" } }` |
| `flow_logs_bucket` | not there yet: only prod's state has it (`"acme-prod-vpc-flow-logs"`) |

Prod has three private subnets, in `eu-west-1a`, `eu-west-1b` and `eu-west-1c`.

In `main.tf`:

1. Give the `environment` variable (a `string`, default `"dev"`) a validation that accepts only `"dev"` and `"prod"`.
2. Add `data "terraform_remote_state" "network"` with the `local` backend, reading `state/network-<environment>.tfstate` (build the path from `path.module`). Make a missing `flow_logs_bucket` output read as `null`.
3. Output `vpc_id`: the network's VPC id.
4. Output `app_subnet_ids`: a list of the private subnets' ids in zone order. In dev: `["subnet-0a1b2c3d4e5f60718", "subnet-0b2c3d4e5f6071829"]`.
5. Output `db_ingress_cidrs`: a list of the private subnets' CIDR blocks in zone order, the address ranges a database would accept connections from. In dev: `["10.10.1.0/24", "10.10.2.0/24"]`.
6. Output `flow_logs_bucket`: the network's flow logs bucket, or `null` where the state has none.
7. Add `resource "terraform_data" "app_server"` with one instance per private subnet, keyed by zone, and `input = { vpc_id = ..., subnet_id = ... }`. In dev, `terraform_data.app_server["eu-west-1a"].output.subnet_id` is `"subnet-0a1b2c3d4e5f60718"`. This is where an `aws_instance` would use the values.

## Try it

Press **Run**, then in a terminal in the exercise folder try `terraform apply -var environment=prod` and `terraform state list`: your state has `data.terraform_remote_state.network` and the app servers, while the network itself lives in the other state. `terraform state show 'terraform_data.app_server["eu-west-1a"]'` shows one of them.

Open `state/network-dev.tfstate` in the editor to see what a state file holds (read, do not edit). Then play the network team: `terraform -chdir=network init`, then `terraform -chdir=network apply -var environment=dev -state=../state/network-dev.tfstate` publishes `flow_logs_bucket` to dev, and your next Run picks it up.
