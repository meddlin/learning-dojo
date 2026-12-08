# Modules with for_each

## Concept

`for_each` and `count` work on `module` blocks exactly as they do on resources. One block then creates a whole module, with everything inside it, once per key or index. That is how a platform team runs the same service module for twenty services, or creates one bucket, role and alarm set per team, without twenty copies of the module block.

```hcl
module "site" {
  source   = "./modules/static-site" # an S3 bucket, a CloudFront distribution, a DNS record
  for_each = var.sites               # { docs = { domain = "docs.acme.com" }, blog = { ... } }

  domain      = each.value.domain
  price_class = each.value.price_class
}
```

With `for_each`, `module.site` is no longer one object of outputs but a **map** of them, keyed like `var.sites`. Read one instance with its key, and build maps or lists from all of them with a for expression:

```hcl
module.site["docs"].cloudfront_domain # one instance's output

output "site_domains" {
  value = { for name, site in module.site : name => site.cloudfront_domain }
}
```

(A splat such as `module.site[*].url` does not work on a map; use a for expression, or `values(module.site)[*].url`.)

The resources inside get the key in their address too: `module.site["docs"].aws_s3_bucket.this`. As with resources, keys keep identities stable. Remove `docs` from the map and only `module.site["docs"]` is destroyed; with `count`, removing an element shifts every later instance to a new index, and Terraform rebuilds or rewires them.

`count` is still the right tool for a module that is either there or not:

```hcl
module "bastion" {
  source = "./modules/bastion" # a small jump host for SSH access
  count  = var.enable_bastion ? 1 : 0

  subnet_id = module.network.public_subnet_ids[0]
}

output "bastion_ip" {
  value = one(module.bastion[*].public_ip) # the IP, or null when there is no bastion
}
```

`module.bastion` is then a list with zero or one element. `one(...)` turns that into the element's value or `null`; `module.bastion[0].public_ip` would fail whenever the bastion is switched off.

Two limits to know: the keys (or the count) must be known at plan time, so they cannot come from something created in the same apply; and a module that contains its own `provider` blocks cannot use `for_each` or `count` (one more reason reusable modules leave providers to the caller).

## Your task

Your exercise folder has `modules/service/`: inputs `name`, `environment`, `image` (all strings), `replicas` (number, default `1`) and `port` (number, default `8080`); outputs `id`, `url` (such as `"http://api.dev.internal:8080"`), `replicas` and `image`.

`main.tf` declares the variables `environment` (string, default `"dev"`), `services` (a map of objects with `image`, and optional `replicas` and `port`) and `enable_metrics` (bool, default `false`), and the five outputs. In it:

1. Call `module "service"` once per entry of `var.services`: the key is the service's `name`, and `environment`, `image`, `replicas` and `port` come from the variables.
2. Call `module "metrics"` (the same `./modules/service`) only when `enable_metrics` is true, with `name = "metrics"`, `image = "prom/prometheus:v2.53.0"` and `port = 9090`.
3. Output `service_ids` (map(string)): each service's `id` by name, such as `{ api = "1f0c79ad-...", web = "c323d840-..." }`.
4. Output `urls` (map(string)): each service's `url` by name, plus `metrics` when it is on, such as `{ api = "http://api.dev.internal:8080", web = "http://web.dev.internal:8080" }`.
5. Output `api_url` (string): the `url` of the `api` service, read with its key (the tests always include an `api` service).
6. Output `total_replicas` (number): the `replicas` of all the services in `var.services` added up, such as `3` for the defaults.
7. Output `metrics_url` (string or null): the metrics service's `url`, or `null` when it is off.

## Try it

Press **Run** and look at the addresses in the plan: `module.service["api"].terraform_data.deployment`, `module.service["web"]...`. Then remove `web` from the `services` default and Run again: only `module.service["web"]` is destroyed.

In a terminal in the exercise folder, `terraform apply -var enable_metrics=true` adds `module.metrics[0]`, and `terraform console` lets you poke at the shapes: `module.service`, `module.service["api"]`, `keys(module.service)`, `module.metrics`.
