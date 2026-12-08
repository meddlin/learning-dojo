# Splats and nested data

## Concept

Real input is rarely flat. An inventory is a list of servers, each with a list of disks and a map of tags; a cluster has node pools, each with its own settings. You need to reach into that structure, pull one attribute out of every element, and reshape it.

**Reaching in.** Indexes and attribute names chain from left to right:

```hcl
var.clusters[0].node_pools[1].machine_type   # first cluster, second pool
var.clusters[0].labels["owner"]              # a map value inside an object
```

**Splat expressions.** `[*]` takes one attribute from *every* element of a list, so you do not have to write the for expression:

```hcl
var.clusters[*].name            # same as [for c in var.clusters : c.name]
var.clusters[*].node_pools[0]   # the first pool of every cluster
```

You will see splats most often on resources created with `count`, which are lists:

```hcl
resource "aws_lb_target_group_attachment" "web" {
  count            = 3
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web[count.index].id
}

output "web_private_ips" {
  value = aws_instance.web[*].private_ip
}
```

Splatting a list *inside* each element gives a list of lists: `var.clusters[*].node_pools` is one list of pools per cluster. `flatten` turns that into a single list, and nested for expressions do the same while keeping track of where each item came from:

```hcl
flatten([
  for c in var.clusters : [
    for p in c.node_pools : "${c.name}/${p.name}"
  ]
])
# ["prod/general", "prod/gpu", "staging/general"]
```

**`one()`** takes a list that should have zero or one elements and returns that element, or `null` when the list is empty. With two or more elements it fails, which is often what you want: "there must not be two primary databases".

```hcl
one([for db in var.databases : db.endpoint if db.primary])
```

**Lists of objects into maps.** Looking up "the server called db-1" in a list means searching it. Turn the list into a map keyed by name once, and every lookup becomes `local.by_name["db-1"]`. This is also the shape `for_each` will want in the next track.

```hcl
locals {
  clusters_by_name = {for c in var.clusters : c.name => c}
}
```

A map is always kept in key order, so `values(...)` of such a map gives its values sorted by name, whatever order the list had.

## Your task

`main.tf` declares `servers`, a list of objects, for you:

```hcl
type = list(object({
  name  = string
  role  = string
  ip    = string
  disks = list(object({ device = string, size_gb = number }))
  tags  = map(string)
}))
```

Its default holds four servers: `web-1` (10.0.1.11), `web-2` (10.0.1.12), `db-1` (10.0.2.10, role `database`, two disks of 50 and 500 GB, tag `backup = "daily"`) and `bastion` (10.0.0.5, role `bastion`). Each has a boot disk `/dev/sda`; read `main.tf` for the details.

Add six outputs:

1. `server_names` (list of strings): every server's name, in list order: `["web-1", "web-2", "db-1", "bastion"]`. Use a splat.
2. `boot_disk_sizes` (list of numbers): the size of every server's **first** disk, in list order: `[20, 20, 50, 10]`.
3. `bastion_ip` (string or null): the IP of the server whose role is `"bastion"`, or `null` when there is none. The default gives `"10.0.0.5"`.
4. `servers_by_name` (map of objects): every server object, keyed by its name. `servers_by_name["db-1"].ip` is `"10.0.2.10"`.
5. `ips_in_name_order` (list of strings): the IPs sorted by **server name** (bastion, db-1, web-1, web-2): `["10.0.0.5", "10.0.2.10", "10.0.1.11", "10.0.1.12"]`.
6. `disk_ids` (list of strings): one `<server>:<device>` entry for every disk of every server, servers in list order: `["web-1:/dev/sda", "web-2:/dev/sda", "db-1:/dev/sda", "db-1:/dev/sdb", "bastion:/dev/sda"]`.

## Try it

In `terraform console`, compare `var.servers[*].disks` with `flatten(var.servers[*].disks)`, and try `var.servers[2].tags`, `var.servers[*].tags.team` and `one([1, 2])`.

Then add a second bastion to the default list and Run: `one()` refuses, and that refusal is a feature.
