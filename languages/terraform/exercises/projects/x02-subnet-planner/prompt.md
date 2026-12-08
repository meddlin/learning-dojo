# Subnet planner

## Concept

The network team wants VPC address plans computed by code instead of kept in a spreadsheet. Every VPC has three **tiers** of subnets (public for load balancers, private for applications, data for databases) with one subnet per tier in each availability zone (AZ). Last quarter two teams hand-picked overlapping ranges and their networks could not be peered; another team added an AZ to a packed plan, every CIDR after the first tier moved, and the plan wanted to replace all their subnets.

In a real configuration the plan feeds `aws_subnet` with `for_each`:

```hcl
resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az
  tags              = { Name = each.key, Tier = each.value.tier }
}
```

`cidrsubnet(prefix, newbits, netnum)` cuts a block into smaller ones: `newbits` is how many bits longer the new prefix is (a /16 plus 4 bits is a /20), and `netnum` picks which of the pieces, counting from 0. Calls nest, so you can cut a piece again:

```hcl
cidrsubnet("192.168.0.0/16", 4, 3)                    # "192.168.48.0/20": the fourth /20
cidrsubnet(cidrsubnet("192.168.0.0/16", 4, 3), 4, 1)  # "192.168.49.0/24": the second /24 inside it
tonumber(split("/", "192.168.0.0/16")[1])             # 16: a CIDR's prefix length
```

The design choices:

- **Compute, don't list.** Addresses worked out from positions cannot overlap by construction, and a reviewer checks one rule instead of twenty ranges.
- **Reserve room instead of packing.** Packing every subnet end to end (subnet number = tier position × number of AZs + AZ position) wastes nothing, but adding an AZ shifts every subnet after the first tier. A subnet's range cannot change in place (`cidr_block` forces replacement), so that plan destroys and recreates subnets with servers in them. Instead, split the VPC into four equal **tier blocks**, give the tier at position *i* block *i*, and put the AZ at position *j* in subnet *j* of its tier's block. Adding an AZ or a tier then only adds subnets, and the fourth block stays free for a tier nobody has thought of yet.
- **Positions are addresses, keys are identities.** Because list positions decide the ranges, new tiers and AZs only ever go at the end of their lists. The resources are keyed `"<tier>-<az>"`, so their addresses in state never depend on position.
- **Check that the plan fits before computing it.** When a tier's block cannot hold one subnet per AZ, `cidrsubnet` fails with "prefix extension of 2 does not accommodate a subnet numbered 4": accurate, but it does not say which input to change. Since Terraform 1.9 a `validation` block can refer to other variables, so one rule on `tiers` can check the whole plan against `vpc_cidr` and `azs` and explain itself.

## Your task

The starter declares the three variables with their defaults. In `main.tf`:

1. Validate `vpc_cidr` (`string`, default `"10.0.0.0/16"`): it is an IPv4 CIDR block (`can(cidrnetmask(...))` is true for one). Validate `azs` (`list(string)`, default `["eu-west-1a", "eu-west-1b", "eu-west-1c"]`): at least one, none repeated. Validate `tiers` (`list(object({ name = string, prefix_length = number }))`, default public /24, private /20, data /24): at most 4 tiers, names not repeated.
2. Give `tiers` a second validation, **the plan fits**: for every tier, `prefix_length` is at least the VPC's prefix length plus 2 (a subnet is no bigger than its tier block), at most 28 (AWS's smallest subnet), and the tier block holds one subnet per AZ (2 to the power of `prefix_length - vpc_prefix - 2` is at least the number of AZs).
3. Output `tier_blocks`: a map from tier name to its block, where the VPC is split into four equal blocks and the tier at position *i* gets block *i*. For the defaults: `{ public = "10.0.0.0/18", private = "10.0.64.0/18", data = "10.0.128.0/18" }`.
4. Output `subnets`: a map keyed `"<tier>-<az>"`, with an object `{ cidr, az, tier }` for every tier and AZ. The AZ at position *j* gets subnet *j* (of the tier's `prefix_length`) inside its tier's block. For the defaults: `"private-eu-west-1b" = { cidr = "10.0.80.0/20", az = "eu-west-1b", tier = "private" }`, and nine subnets in all.
5. Resource `terraform_data.subnet`: one per subnet, with `for_each` over the same map and `input` set to the subnet's object.
6. Output `cidrs_by_tier`: a map from tier name to its CIDRs in the order of `azs`. For the defaults: `{ public = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"], private = [...], data = [...] }`.

## Try it

Press **Run**, then take `"eu-west-1c"` out of the `azs` default and Run again: the plan destroys three subnets and changes nothing else. Put it back, and the plan adds three. Then try a plan that does not fit (a fifth AZ, or a private tier of `/17`) and read your validation's message.

In `terraform console`, see why packing moves things: in a packed plan of /24s, the data tier's first subnet is `cidrsubnet("10.0.0.0/16", 8, 2 * 3 + 0)` with three AZs and `cidrsubnet("10.0.0.0/16", 8, 2 * 4 + 0)` with four. Compare `output.subnets["data-eu-west-1a"]` in your plan before and after adding an AZ.
