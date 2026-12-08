run "creates_only_enabled_services" {
  assert {
    condition     = try(jsonencode(keys(output.endpoints)) == jsonencode(["api", "web"]), false)
    error_message = "With the default services (legacy has enabled = false), expected endpoints to have the keys api and web, got ${jsonencode(output.endpoints)}."
  }
}

run "endpoints_use_the_name_and_port" {
  variables {
    services = {
      shop  = { port = 443 }
      admin = { port = 9000, enabled = true }
      old   = { port = 1, enabled = false }
    }
  }

  assert {
    condition     = jsonencode(output.endpoints) == jsonencode({ admin = "admin.internal:9000", shop = "shop.internal:443" })
    error_message = "Expected endpoints to be {admin = \"admin.internal:9000\", shop = \"shop.internal:443\"} (shop has no enabled attribute, so it is enabled; old is not), got ${jsonencode(output.endpoints)}."
  }
}

run "one_health_check_per_service" {
  assert {
    condition     = try(jsonencode({ for k, h in output.health_checks : k => h.url }) == jsonencode({ api = "http://api.internal:8080/healthz", web = "http://web.internal:80/healthz" }), false)
    error_message = "With the default services, expected health_checks to hold api and web with the urls \"http://api.internal:8080/healthz\" and \"http://web.internal:80/healthz\", got ${jsonencode(output.health_checks)}."
  }
}

run "health_checks_point_at_their_service" {
  assert {
    condition     = try(length(output.health_checks) > 0 && alltrue([for k, h in output.health_checks : h.service_id == output.service_ids[k]]), false)
    error_message = "Each health check's service_id should be the id of the service with the same key. service_ids: ${jsonencode(output.service_ids)}. health_checks: ${jsonencode(output.health_checks)}."
  }
}

run "disabling_a_service_removes_only_that_service" {
  variables {
    services = {
      web    = { port = 80, enabled = false }
      api    = { port = 8080 }
      legacy = { port = 8000, enabled = false }
    }
  }

  assert {
    condition     = try(jsonencode(keys(output.endpoints)) == jsonencode(["api"]) && jsonencode(keys(output.health_checks)) == jsonencode(["api"]), false)
    error_message = "With web disabled, expected only api in endpoints and health_checks, got endpoints ${jsonencode(output.endpoints)} and health_checks ${jsonencode(output.health_checks)}."
  }

  assert {
    condition     = try(output.service_ids["api"] == run.health_checks_point_at_their_service.service_ids["api"], false)
    error_message = "Disabling web must not touch api: its id should stay the same. Before: ${jsonencode(run.health_checks_point_at_their_service.service_ids)}. After: ${jsonencode(output.service_ids)}."
  }
}
