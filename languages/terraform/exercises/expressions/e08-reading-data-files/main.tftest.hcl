run "reads_server_sizes_from_json" {
  assert {
    condition     = jsonencode(output.server_sizes) == jsonencode({ "batch-1" = "c6i.xlarge", "db-1" = "r6g.large", "web-1" = "t3.small", "web-2" = "t3.small" })
    error_message = "Expected server_sizes {\"batch-1\" = \"c6i.xlarge\", \"db-1\" = \"r6g.large\", \"web-1\" = \"t3.small\", \"web-2\" = \"t3.small\"}, got ${jsonencode(output.server_sizes)}."
  }
}

run "lists_admins_from_the_csv" {
  assert {
    condition     = jsonencode(output.admins) == jsonencode(["ada", "linus"])
    error_message = "Expected admins [\"ada\", \"linus\"], got ${jsonencode(output.admins)}. (csvdecode gives every value as a string, so the admin column holds \"true\", not true.)"
  }
}

run "reads_the_network_plan_from_yaml" {
  assert {
    condition     = output.vpc_cidr == "10.30.0.0/16"
    error_message = "Expected vpc_cidr \"10.30.0.0/16\", got ${jsonencode(output.vpc_cidr)}."
  }

  assert {
    condition     = jsonencode(output.public_subnet_cidrs) == jsonencode(["10.30.0.0/24", "10.30.1.0/24"])
    error_message = "Expected public_subnet_cidrs [\"10.30.0.0/24\", \"10.30.1.0/24\"], got ${jsonencode(output.public_subnet_cidrs)}."
  }
}

run "loads_one_ssh_key_per_pub_file" {
  assert {
    condition     = jsonencode(try(keys(output.ssh_keys), null)) == jsonencode(["ada", "grace", "linus"])
    error_message = "Expected ssh_keys to have the keys [\"ada\", \"grace\", \"linus\"] (one per .pub file, without the extension), got ${jsonencode(try(keys(output.ssh_keys), output.ssh_keys))}."
  }

  assert {
    condition     = try(output.ssh_keys["linus"], null) == "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDojoExampleKeyForLinusNotARealKey0000 linus@workstation"
    error_message = "Expected ssh_keys[\"linus\"] to be the text of linus.pub without the newline at the end, got ${jsonencode(try(output.ssh_keys["linus"], null))}."
  }
}

run "uses_the_default_banner_without_a_banner_file" {
  variables {
    environment = "dev"
  }

  assert {
    condition     = output.login_banner == "Authorised use only."
    error_message = "There is no data/banners/dev.txt, so expected login_banner \"Authorised use only.\", got ${jsonencode(output.login_banner)}."
  }
}

run "uses_the_banner_file_when_there_is_one" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = output.login_banner == "Production system. Authorised use only.\nAll activity is logged."
    error_message = "Expected login_banner to be data/banners/prod.txt trimmed, \"Production system. Authorised use only.\\nAll activity is logged.\", got ${jsonencode(output.login_banner)}."
  }
}
