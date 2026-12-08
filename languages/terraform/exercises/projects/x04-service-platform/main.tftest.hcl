# Every run block uses these values unless it sets its own:
# api (private), web (public) and reports (disabled), in dev.
variables {
  environment = "dev"
  services = {
    api = {
      image = "registry.example.com/api:1.4.2"
    }
    web = {
      image  = "registry.example.com/web:2.0.1"
      public = true
    }
    reports = {
      image   = "registry.example.com/reports:0.9.0"
      enabled = false
    }
  }
}

run "applies_dev_defaults" {
  assert {
    condition     = jsonencode(try(output.settings["api"], null)) == jsonencode({ image = "registry.example.com/api:1.4.2", log_level = "debug", port = 8080, public = false, replicas = 1 })
    error_message = "In dev, a service that sets nothing gets 1 replica, log_level \"debug\", port 8080 and public = false: expected settings[\"api\"] = {image = \"registry.example.com/api:1.4.2\", log_level = \"debug\", port = 8080, public = false, replicas = 1}, got ${jsonencode(try(output.settings["api"], null))}."
  }
}

run "applies_prod_defaults" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = jsonencode(try(output.settings["api"], null)) == jsonencode({ image = "registry.example.com/api:1.4.2", log_level = "info", port = 8080, public = false, replicas = 3 })
    error_message = "In prod, a service that sets nothing gets 3 replicas and log_level \"info\": expected settings[\"api\"] = {image = \"registry.example.com/api:1.4.2\", log_level = \"info\", port = 8080, public = false, replicas = 3}, got ${jsonencode(try(output.settings["api"], null))}."
  }
}

run "explicit_settings_win_over_defaults" {
  variables {
    environment = "prod"
    services = {
      api = {
        image     = "registry.example.com/api:1.4.2"
        replicas  = 5
        log_level = "warn"
        port      = 9000
      }
    }
  }

  assert {
    condition     = jsonencode(try(output.settings["api"], null)) == jsonencode({ image = "registry.example.com/api:1.4.2", log_level = "warn", port = 9000, public = false, replicas = 5 })
    error_message = "A service's own settings win over the environment's defaults: expected settings[\"api\"] = {image = \"registry.example.com/api:1.4.2\", log_level = \"warn\", port = 9000, public = false, replicas = 5}, got ${jsonencode(try(output.settings["api"], null))}."
  }
}

run "drops_disabled_services" {
  assert {
    condition     = jsonencode(try(keys(output.settings), null)) == jsonencode(["api", "web"])
    error_message = "reports has enabled = false, so expected settings for [\"api\", \"web\"] only, got ${jsonencode(try(keys(output.settings), output.settings))}."
  }

  assert {
    condition     = jsonencode(try(keys(output.endpoints), null)) == jsonencode(["api", "web"])
    error_message = "reports has enabled = false, so expected endpoints for [\"api\", \"web\"] only, got ${jsonencode(output.endpoints)}."
  }
}

run "builds_endpoints_through_the_module" {
  assert {
    condition     = jsonencode(output.endpoints) == jsonencode({ api = "http://api.dev.internal:8080", web = "https://web.dev.example.com" })
    error_message = "Expected the module's endpoint for each enabled service, {api = \"http://api.dev.internal:8080\", web = \"https://web.dev.example.com\"}, got ${jsonencode(output.endpoints)}."
  }
}

run "totals_replicas_across_enabled_services" {
  variables {
    environment = "prod"
    services = {
      api = {
        image    = "registry.example.com/api:1.4.2"
        replicas = 5
      }
      web = {
        image  = "registry.example.com/web:2.0.1"
        public = true
      }
      reports = {
        image    = "registry.example.com/reports:0.9.0"
        replicas = 10
        enabled  = false
      }
    }
  }

  assert {
    condition     = output.total_replicas == 8
    error_message = "api runs 5, web the prod default of 3, and reports is disabled: expected total_replicas 8, got ${jsonencode(output.total_replicas)}."
  }
}

run "totals_zero_when_every_service_is_disabled" {
  variables {
    services = {
      api = {
        image   = "registry.example.com/api:1.4.2"
        enabled = false
      }
    }
  }

  assert {
    condition     = output.total_replicas == 0
    error_message = "With every service disabled, expected total_replicas 0, got ${jsonencode(output.total_replicas)}. (sum() of an empty list is an error: give it something to add when there is nothing.)"
  }

  assert {
    condition     = jsonencode(output.endpoints) == jsonencode({})
    error_message = "With every service disabled, expected no endpoints, got ${jsonencode(output.endpoints)}."
  }
}

run "runs_every_service_on_the_shared_platform" {
  assert {
    condition     = length(module.service) == 2 && alltrue([for svc in values(module.service) : svc.platform_id == terraform_data.platform.id])
    error_message = "Expected a module.service instance for api and web, each given platform_id = terraform_data.platform.id (${terraform_data.platform.id}); got ${jsonencode({ for name, svc in module.service : name => svc.platform_id })}."
  }
}

run "rejects_single_replica_services_in_prod" {
  command = plan

  variables {
    environment = "prod"
    services = {
      api = {
        image    = "registry.example.com/api:1.4.2"
        replicas = 1
      }
    }
  }

  expect_failures = [terraform_data.platform]
}

run "rejects_debug_logging_in_prod" {
  command = plan

  variables {
    environment = "prod"
    services = {
      api = {
        image     = "registry.example.com/api:1.4.2"
        log_level = "debug"
      }
    }
  }

  expect_failures = [terraform_data.platform]
}
