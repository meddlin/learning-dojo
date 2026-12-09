run "lists_server_names" {
  assert {
    condition     = jsonencode(output.server_names) == jsonencode(["web-1", "web-2", "db-1", "bastion"])
    error_message = "Expected server_names [\"web-1\", \"web-2\", \"db-1\", \"bastion\"], got ${jsonencode(output.server_names)}."
  }
}

run "reads_each_boot_disk_size" {
  assert {
    condition     = jsonencode(output.boot_disk_sizes) == jsonencode([20, 20, 50, 10])
    error_message = "Expected boot_disk_sizes [20, 20, 50, 10] (the first disk of each server), got ${jsonencode(output.boot_disk_sizes)}."
  }
}

run "finds_the_bastion_ip" {
  assert {
    condition     = output.bastion_ip == "10.0.0.5"
    error_message = "Expected bastion_ip \"10.0.0.5\", got ${jsonencode(output.bastion_ip)}."
  }
}

run "has_no_bastion_ip_without_a_bastion" {
  variables {
    servers = [
      {
        name  = "api-1"
        role  = "api"
        ip    = "10.0.3.21"
        disks = [{ device = "/dev/nvme0n1", size_gb = 30 }]
        tags  = { team = "payments" }
      },
      {
        name  = "api-2"
        role  = "api"
        ip    = "10.0.3.22"
        disks = [{ device = "/dev/nvme0n1", size_gb = 30 }]
        tags  = { team = "payments" }
      },
    ]
  }

  assert {
    condition     = output.bastion_ip == null
    error_message = "With no server whose role is \"bastion\", expected bastion_ip to be null, got ${jsonencode(output.bastion_ip)}."
  }
}

run "indexes_servers_by_name" {
  assert {
    condition     = jsonencode(try(keys(output.servers_by_name), null)) == jsonencode(["bastion", "db-1", "web-1", "web-2"])
    error_message = "Expected servers_by_name to have the keys [\"bastion\", \"db-1\", \"web-1\", \"web-2\"], got ${jsonencode(output.servers_by_name)}."
  }

  assert {
    condition = jsonencode(try(output.servers_by_name["db-1"], null)) == jsonencode({
      name  = "db-1"
      role  = "database"
      ip    = "10.0.2.10"
      disks = [{ device = "/dev/sda", size_gb = 50 }, { device = "/dev/sdb", size_gb = 500 }]
      tags  = { backup = "daily", env = "prod", team = "payments" }
    })
    error_message = "Expected servers_by_name[\"db-1\"] to be the whole db-1 object (name, role, ip, disks, tags), got ${jsonencode(try(output.servers_by_name["db-1"], null))}."
  }
}

run "orders_ips_by_server_name" {
  variables {
    servers = [
      {
        name  = "worker-b"
        role  = "worker"
        ip    = "10.0.4.21"
        disks = [{ device = "/dev/sda", size_gb = 40 }]
        tags  = {}
      },
      {
        name  = "worker-c"
        role  = "worker"
        ip    = "10.0.4.7"
        disks = [{ device = "/dev/sda", size_gb = 40 }]
        tags  = {}
      },
      {
        name  = "worker-a"
        role  = "worker"
        ip    = "10.0.4.30"
        disks = [{ device = "/dev/sda", size_gb = 40 }]
        tags  = {}
      },
    ]
  }

  assert {
    condition     = jsonencode(output.ips_in_name_order) == jsonencode(["10.0.4.30", "10.0.4.21", "10.0.4.7"])
    error_message = "With worker-b (10.0.4.21), worker-c (10.0.4.7) and worker-a (10.0.4.30), expected ips_in_name_order [\"10.0.4.30\", \"10.0.4.21\", \"10.0.4.7\"] (in the order worker-a, worker-b, worker-c), got ${jsonencode(output.ips_in_name_order)}."
  }
}

run "lists_every_disk_once" {
  assert {
    condition     = jsonencode(output.disk_ids) == jsonencode(["web-1:/dev/sda", "web-2:/dev/sda", "db-1:/dev/sda", "db-1:/dev/sdb", "bastion:/dev/sda"])
    error_message = "Expected disk_ids [\"web-1:/dev/sda\", \"web-2:/dev/sda\", \"db-1:/dev/sda\", \"db-1:/dev/sdb\", \"bastion:/dev/sda\"], got ${jsonencode(output.disk_ids)}."
  }
}
