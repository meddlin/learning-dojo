# Composing modules

## Concept

Real configurations are built from several modules, each responsible for one part of the system: a network, a cache, a service. The root module's job is mostly **wiring**: it calls each module and passes one module's outputs into another's inputs.

```hcl
module "network" {
  source     = "./modules/network"
  cidr_block = "10.20.0.0/16"
}

module "cache" {
  source     = "./modules/redis" # think aws_elasticache_cluster
  subnet_ids = module.network.private_subnet_ids
}

module "web" {
  source    = "./modules/ecs-service"
  vpc_id    = module.network.vpc_id
  redis_url = module.cache.url
}
```

Nobody tells Terraform to build the network first. Every reference such as `module.network.vpc_id` is an edge in its **dependency graph**, so Terraform works out the order itself: the subnets before the cache, the cache before the service that needs its address. Values that are only known once something exists (an id, an endpoint with a generated host name) flow through the same way: the plan shows them as *(known after apply)*, and Terraform fills them in as it goes.

The graph is built from individual values, not whole modules. If `web` only used `module.network.vpc_id`, it would wait for the VPC, not for everything else in the network module. When a dependency is real but invisible to Terraform (a service that needs a firewall rule it never references), add `depends_on = [module.firewall]` to the module block. Treat that as a last resort: a reference says *why* the order matters, `depends_on` does not.

Two habits keep composed configurations healthy:

- **Small modules with clear outputs.** The network module does not know a cache exists; it publishes `vpc_id` and `private_subnet_ids`, and the root decides who gets them.
- **Re-export what matters.** The root's own outputs are what people (and other configurations) read after an apply, so pass the useful module outputs on: `output "web_url" { value = module.web.url }`.

## Your task

Your exercise folder has three modules. Read their `variables.tf` and `outputs.tf`:

- `modules/network`: inputs `name`, `cidr_block`, `zones` (list(string)); outputs `id`, `subnet_ids` (one per zone), `subnet_cidrs`.
- `modules/database`: inputs `name`, `subnet_ids`, and optional `engine` and `port`; outputs `id`, `endpoint` (such as `"shop-db.1f0c79ad.db.internal:5432"`), `subnet_ids`.
- `modules/app`: inputs `name`, `network_id`, `subnet_ids`, `database_endpoint`, and optional `replicas`; outputs `id`, `url`, and `settings` (an object holding the `network_id`, `subnet_ids`, `database_endpoint` and `replicas` the app was deployed with).

The variables `name` (default `"shop"`), `cidr_block` (default `"10.0.0.0/16"`) and `zones` (default `["eu-west-1a", "eu-west-1b"]`) and the six outputs are declared in `main.tf`. In it:

1. Call `module "network"` with `name`, `cidr_block` and `zones` from the variables.
2. Call `module "database"` named `<name>-db` (so `"shop-db"` by default), placed in the network's subnets.
3. Call `module "app"` named `<name>`, running in the network (its id and its subnets) and using the database's endpoint.
4. Fill in the outputs, each from one module output: `network_id` (string) and `subnet_ids` (list(string)) from the network; `database_endpoint` (string) and `database_subnet_ids` (list(string)) from the database; `app_url` (string, such as `"https://shop.internal"`) and `app_settings` (the app's `settings` object) from the app.

## Try it

Press **Run** and read the apply output from the top: the VPC is created first, then the subnets, then the database, then the app, the order the references imply. In the plan, the app's `database_endpoint` shows as *(known after apply)*: Terraform cannot know it until the database exists.

In a terminal in the exercise folder, `terraform graph` prints the dependency graph (paste it into any Graphviz viewer to see it). Change `name` in a `terraform apply -var 'name=books'` and look at the plan: every module that uses the name is updated, and the app picks up the database's new endpoint in the same apply.
