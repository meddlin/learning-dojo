run "sizes_the_fleet_for_peak_traffic" {
  assert {
    condition     = output.instance_count == 4
    error_message = "1250 requests per second at 400 each needs 3.125 instances, so expected instance_count 4, got ${jsonencode(output.instance_count)}."
  }

  assert {
    condition     = output.max_unavailable == 2
    error_message = "Half of 4 instances is 2, so expected max_unavailable 2, got ${jsonencode(output.max_unavailable)}."
  }
}

run "never_runs_fewer_than_the_minimum" {
  variables {
    peak_rps      = 300
    min_instances = 3
  }

  assert {
    condition     = output.instance_count == 3
    error_message = "300 requests per second fit on 1 instance, but min_instances is 3, so expected instance_count 3, got ${jsonencode(output.instance_count)}."
  }

  assert {
    condition     = output.max_unavailable == 1
    error_message = "Half of 3 instances, rounded down, is 1; expected max_unavailable 1, got ${jsonencode(output.max_unavailable)}."
  }
}

run "spreads_instances_round_robin" {
  variables {
    peak_rps = 2000
  }

  assert {
    condition     = jsonencode(output.instance_zones) == jsonencode(["eu-west-1a", "eu-west-1b", "eu-west-1c", "eu-west-1a", "eu-west-1b"])
    error_message = "With 5 instances over 3 zones, expected instance_zones [\"eu-west-1a\", \"eu-west-1b\", \"eu-west-1c\", \"eu-west-1a\", \"eu-west-1b\"], got ${jsonencode(output.instance_zones)}."
  }
}

run "covers_every_listener_port" {
  variables {
    listener_ports = [8443, 443, 9090, 80]
  }

  assert {
    condition     = jsonencode(output.port_range) == jsonencode({ from_port = 80, to_port = 9090 })
    error_message = "With listener_ports [8443, 443, 9090, 80], expected port_range {from_port = 80, to_port = 9090}, got ${jsonencode(output.port_range)}."
  }
}

run "adds_up_the_disks" {
  variables {
    disk_sizes_gb = [100, 250, 1000]
  }

  assert {
    condition     = output.total_disk_gb == 1350
    error_message = "With disk_sizes_gb [100, 250, 1000], expected total_disk_gb 1350, got ${jsonencode(output.total_disk_gb)}."
  }
}

run "reads_an_octal_file_mode" {
  variables {
    file_mode = "0600"
  }

  assert {
    condition     = output.file_mode_decimal == 384
    error_message = "Octal 0600 is 6 * 64 = 384, so expected file_mode_decimal 384, got ${jsonencode(output.file_mode_decimal)}."
  }
}

run "carves_the_app_subnet_out_of_the_vpc" {
  assert {
    condition     = output.app_subnet == "10.20.10.0/24"
    error_message = "Subnet 10 of 10.20.0.0/16 with 8 new bits is \"10.20.10.0/24\"; got ${jsonencode(output.app_subnet)}."
  }

  assert {
    condition     = output.gateway_ip == "10.20.10.1"
    error_message = "Expected gateway_ip \"10.20.10.1\" (position 1 of the app subnet), got ${jsonencode(output.gateway_ip)}."
  }

  assert {
    condition     = output.netmask == "255.255.255.0"
    error_message = "A /24 has the netmask \"255.255.255.0\"; got ${jsonencode(output.netmask)}."
  }
}

run "splits_the_vpc_into_tiers" {
  assert {
    condition     = jsonencode(output.tier_subnets) == jsonencode(["10.20.0.0/20", "10.20.16.0/20", "10.20.32.0/24"])
    error_message = "Expected tier_subnets [\"10.20.0.0/20\", \"10.20.16.0/20\", \"10.20.32.0/24\"] (two /20s, then a /24), got ${jsonencode(output.tier_subnets)}."
  }
}

run "works_with_a_larger_vpc" {
  variables {
    vpc_cidr      = "172.16.0.0/12"
    subnet_number = 3
  }

  assert {
    condition     = output.app_subnet == "172.16.48.0/20"
    error_message = "In 172.16.0.0/12, 8 new bits make /20 subnets and number 3 is \"172.16.48.0/20\"; got ${jsonencode(output.app_subnet)}."
  }

  assert {
    condition     = output.gateway_ip == "172.16.48.1" && output.netmask == "255.255.240.0"
    error_message = "Expected gateway_ip \"172.16.48.1\" and netmask \"255.255.240.0\", got ${jsonencode(output.gateway_ip)} and ${jsonencode(output.netmask)}."
  }

  assert {
    condition     = jsonencode(output.tier_subnets) == jsonencode(["172.16.0.0/16", "172.17.0.0/16", "172.18.0.0/20"])
    error_message = "In 172.16.0.0/12, expected tier_subnets [\"172.16.0.0/16\", \"172.17.0.0/16\", \"172.18.0.0/20\"], got ${jsonencode(output.tier_subnets)}."
  }
}
