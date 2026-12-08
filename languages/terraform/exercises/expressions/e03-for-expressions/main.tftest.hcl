run "builds_an_email_for_each_user" {
  variables {
    users = ["margaret", "ken", "barbara"]
  }

  assert {
    condition     = jsonencode(output.emails) == jsonencode(["margaret@example.com", "ken@example.com", "barbara@example.com"])
    error_message = "With users [\"margaret\", \"ken\", \"barbara\"], expected emails [\"margaret@example.com\", \"ken@example.com\", \"barbara@example.com\"] (same order), got ${jsonencode(output.emails)}."
  }
}

run "numbers_host_addresses_from_ten" {
  variables {
    hosts = ["cache-1", "cache-2", "cache-3", "cache-4"]
  }

  assert {
    condition     = jsonencode(output.host_ips) == jsonencode({ "cache-1" = "10.0.1.10", "cache-2" = "10.0.1.11", "cache-3" = "10.0.1.12", "cache-4" = "10.0.1.13" })
    error_message = "With hosts [\"cache-1\", \"cache-2\", \"cache-3\", \"cache-4\"], expected host_ips {\"cache-1\" = \"10.0.1.10\", ..., \"cache-4\" = \"10.0.1.13\"}, got ${jsonencode(output.host_ips)}."
  }
}

run "prefixes_and_upper_cases_setting_names" {
  assert {
    condition     = jsonencode(output.env_vars) == jsonencode({ APP_CACHE_TTL = "300", APP_DB_HOST = "db.internal", APP_LOG_LEVEL = "info" })
    error_message = "Expected env_vars {APP_CACHE_TTL = \"300\", APP_DB_HOST = \"db.internal\", APP_LOG_LEVEL = \"info\"}, got ${jsonencode(output.env_vars)}."
  }
}

run "keeps_only_the_public_ports" {
  assert {
    condition     = jsonencode(output.public_ports) == jsonencode([8080, 443])
    error_message = "Expected public_ports [8080, 443] (api then web, the public services in name order), got ${jsonencode(output.public_ports)}."
  }
}

run "finds_the_service_on_each_port" {
  assert {
    condition     = jsonencode(output.service_by_port) == jsonencode({ "443" = "web", "8080" = "api", "9000" = "worker", "9100" = "metrics" })
    error_message = "Expected service_by_port {\"443\" = \"web\", \"8080\" = \"api\", \"9000\" = \"worker\", \"9100\" = \"metrics\"}, got ${jsonencode(output.service_by_port)}."
  }
}

run "groups_services_by_team" {
  assert {
    condition     = jsonencode(output.services_by_team) == jsonencode({ frontend = ["web"], payments = ["api", "worker"], platform = ["metrics"] })
    error_message = "Expected services_by_team {frontend = [\"web\"], payments = [\"api\", \"worker\"], platform = [\"metrics\"]}, got ${jsonencode(output.services_by_team)}."
  }
}

run "works_when_nothing_is_public" {
  variables {
    services = {
      ledger  = { port = 5432, team = "finance", public = false }
      reports = { port = 8081, team = "finance", public = false }
      audit   = { port = 8082, team = "security", public = false }
    }
  }

  assert {
    condition     = jsonencode(output.public_ports) == jsonencode([])
    error_message = "With no public services, expected public_ports [], got ${jsonencode(output.public_ports)}."
  }

  assert {
    condition     = jsonencode(output.services_by_team) == jsonencode({ finance = ["ledger", "reports"], security = ["audit"] })
    error_message = "Expected services_by_team {finance = [\"ledger\", \"reports\"], security = [\"audit\"]}, got ${jsonencode(output.services_by_team)}."
  }
}
