# Numbers and CIDR math

## Concept

### Arithmetic

Terraform has one `number` type for whole numbers and fractions, and the usual operators: `+`, `-`, `*`, `/` and `%` (the remainder). Division never rounds: `10 / 4` is `2.5`. Round yourself, in the direction the situation needs:

```hcl
ceil(10 / 4)    # 3  up: 10 TB of backups on 4 TB volumes needs 3 volumes
floor(10 / 4)   # 2  down: only 2 of them are full
10 % 4          # 2  and 2 TB are left over for the last one
```

The remainder is how you go round in circles: `i % 3` counts 0, 1, 2, 0, 1, 2, ... as `i` goes up.

`min` and `max` take separate numbers, not a list. To pass a list, **expand** it with `...`:

```hcl
max(3, 7, 5)           # 7
max(var.sizes...)      # the largest element of var.sizes
sum([10, 20, 30])      # 60  (sum does take a list)
```

`range` makes lists of numbers, which a for expression can then turn into anything:

```hcl
range(3)                              # [0, 1, 2]
range(1, 4)                           # [1, 2, 3]  (the end is not included)
range(0, 10, 3)                       # [0, 3, 6, 9]
[for n in range(1, 4) : "node-${n}"]  # ["node-1", "node-2", "node-3"]
```

`parseint(string, base)` reads a whole number written in another base: `parseint("ff", 16)` is 255, and `parseint("755", 8)` is 493. Unix file modes are written in base 8 (octal), so `"0755"` means 493 to anything that wants a plain number, such as a Kubernetes manifest in JSON.

### CIDR blocks

An IPv4 address is 32 bits, written as four numbers from 0 to 255. A **CIDR block** such as `10.20.0.0/16` describes a range of addresses: the number after the slash, the **prefix length**, says how many leading bits are fixed. Each of the four numbers is 8 bits, so in `10.20.0.0/16` the `10.20` part is fixed and the last two numbers vary. The remaining bits can take any value, so a block holds 2^(32 - prefix) addresses:

| Prefix | Addresses | Example |
| --- | --- | --- |
| `/16` | 65,536 | `10.20.0.0/16`: `10.20.0.0` to `10.20.255.255` |
| `/20` | 4,096 | `10.20.16.0/20`: `10.20.16.0` to `10.20.31.255` |
| `/24` | 256 | `10.20.5.0/24`: `10.20.5.0` to `10.20.5.255` |
| `/28` | 16 | `10.20.5.16/28`: `10.20.5.16` to `10.20.5.31` |

A bigger prefix means a smaller block. Network design is mostly cutting one big block (a VPC) into smaller ones (subnets) that do not overlap, and Terraform does the arithmetic for you:

**`cidrsubnet(prefix, newbits, netnum)`** makes the prefix `newbits` longer, which splits the block into 2^newbits equal subnets, and returns subnet number `netnum` (from 0). A `/16` with `newbits = 8` splits into 256 subnets of `/24`, each with 256 addresses:

```hcl
cidrsubnet("10.0.0.0/8", 8, 3)      # "10.3.0.0/16"   (/8 + 8 = /16, the fourth one)
cidrsubnet("10.0.0.0/16", 8, 255)   # "10.0.255.0/24" (/16 + 8 = /24, the last of 256)
```

**`cidrsubnets(prefix, newbits...)`** hands out several consecutive subnets, each with its own `newbits`, without overlaps. Each subnet starts at a multiple of its own size, so list the big ones first or you leave gaps:

```hcl
cidrsubnets("192.168.0.0/24", 2, 2, 1)
# ["192.168.0.0/26", "192.168.0.64/26", "192.168.0.128/25"]
```

**`cidrhost(prefix, hostnum)`** is the address at position `hostnum` inside a block; negative numbers count from the end:

```hcl
cidrhost("192.168.5.0/24", 10)   # "192.168.5.10"
cidrhost("192.168.5.0/24", -1)   # "192.168.5.255"
```

**`cidrnetmask(prefix)`** writes the prefix as an old-style netmask, which operating system network settings and some appliances still want: `cidrnetmask("172.16.0.0/12")` is `"255.240.0.0"`.

In AWS, this is how subnets are usually laid out:

```hcl
resource "aws_subnet" "private" {
  count             = 3
  vpc_id            = aws_vpc.main.id
  availability_zone = var.zones[count.index]
  cidr_block        = cidrsubnet(aws_vpc.main.cidr_block, 8, count.index)
}
```

## Your task

`main.tf` declares these variables for you:

| Variable | Type | Default | Meaning |
| --- | --- | --- | --- |
| `peak_rps` | `number` | `1250` | requests per second at peak |
| `rps_per_instance` | `number` | `400` | what one instance can serve |
| `min_instances` | `number` | `2` | never run fewer than this |
| `zones` | `list(string)` | `["eu-west-1a", "eu-west-1b", "eu-west-1c"]` | availability zones |
| `listener_ports` | `list(number)` | `[443, 80, 8443]` | ports the load balancer listens on |
| `disk_sizes_gb` | `list(number)` | `[20, 50, 500]` | the disks of one server |
| `file_mode` | `string` | `"0644"` | an octal file mode |
| `vpc_cidr` | `string` | `"10.20.0.0/16"` | the VPC's address range |
| `subnet_number` | `number` | `10` | which /24-sized subnet the app gets |

Add these outputs:

1. `instance_count` (number): enough instances for `peak_rps` when each serves `rps_per_instance` (a partial instance counts as a whole one), but never fewer than `min_instances`. The defaults give `4` (1250 / 400 is 3.125).
2. `max_unavailable` (number): how many instances a rolling deploy may take down at once: half of `instance_count`, rounded down. The defaults give `2`.
3. `instance_zones` (list of strings): the zone of each instance, going round `zones` in order. The defaults give `["eu-west-1a", "eu-west-1b", "eu-west-1c", "eu-west-1a"]`. Use `range` and `%`.
4. `port_range` (object): `{ from_port = <lowest port>, to_port = <highest port> }` from `listener_ports`, for a single firewall rule. The defaults give `{ from_port = 80, to_port = 8443 }`.
5. `total_disk_gb` (number): the sum of `disk_sizes_gb`, `570`.
6. `file_mode_decimal` (number): `file_mode` read as an octal number: `"0644"` gives `420`.
7. `app_subnet` (string): subnet number `subnet_number` of `vpc_cidr`, with a prefix 8 bits longer than the VPC's. The defaults give `"10.20.10.0/24"`.
8. `gateway_ip` (string): the address at position 1 of `app_subnet` (AWS gives the router that address): `"10.20.10.1"`.
9. `netmask` (string): `app_subnet`'s netmask, `"255.255.255.0"`.
10. `tier_subnets` (list of strings): three consecutive subnets of `vpc_cidr`, two with prefixes 4 bits longer (public and private) and one 8 bits longer (database), in that order. The defaults give `["10.20.0.0/20", "10.20.16.0/20", "10.20.32.0/24"]`.

## Try it

In `terraform console`, explore: `cidrsubnet(var.vpc_cidr, 4, 15)` and then `16` (why does it fail?), `cidrhost("10.20.10.0/24", -2)`, `cidrsubnets(var.vpc_cidr, 8, 4)` (where did the gap come from?), and `[for i in range(7) : i % 3]`.
