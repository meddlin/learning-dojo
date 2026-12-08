# A network (think aws_vpc) with one subnet (aws_subnet) per availability zone.

resource "terraform_data" "vpc" {
  input = {
    name       = var.name
    cidr_block = var.cidr_block
  }
}

resource "terraform_data" "subnet" {
  count = length(var.zones)

  input = {
    vpc_id     = terraform_data.vpc.id
    zone       = var.zones[count.index]
    cidr_block = cidrsubnet(var.cidr_block, 8, count.index)
  }
}
