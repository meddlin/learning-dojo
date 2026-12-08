run "creates_one_service_per_entry" {
  variables {
    environment = "dev"
    services = {
      admin = { image = "acme/admin:0.9.0" }
      api   = { image = "acme/api:1.4.0" }
      web   = { image = "acme/web:2.0.1" }
    }
  }

  assert {
    condition     = try(jsonencode(sort(keys(output.service_ids))) == jsonencode(["admin", "api", "web"]), false)
    error_message = "With services admin, api and web, expected service_ids to have exactly those keys, got ${jsonencode(output.service_ids)}."
  }

  assert {
    condition     = try(length(distinct(values(output.service_ids))) == 3 && alltrue([for id in values(output.service_ids) : can(regex("^[0-9a-f]{8}-", id))]), false)
    error_message = "Expected service_ids to hold three different ids, one from each module instance's id output, got ${jsonencode(output.service_ids)}."
  }
}

# Runs right after creates_one_service_per_entry, on the same state.
run "removing_a_service_leaves_the_others_alone" {
  variables {
    environment = "dev"
    services = {
      api = { image = "acme/api:1.4.0" }
      web = { image = "acme/web:2.0.1" }
    }
  }

  assert {
    condition     = try(jsonencode(sort(keys(output.service_ids))) == jsonencode(["api", "web"]), false)
    error_message = "With admin removed, expected service_ids to have the keys api and web, got ${jsonencode(output.service_ids)}."
  }

  assert {
    condition     = try(output.service_ids["api"] == run.creates_one_service_per_entry.service_ids["api"] && output.service_ids["web"] == run.creates_one_service_per_entry.service_ids["web"], false)
    error_message = "Removing admin must leave api and web as they were: expected their ids to stay ${jsonencode(try({ api = run.creates_one_service_per_entry.service_ids["api"], web = run.creates_one_service_per_entry.service_ids["web"] }, null))}, got ${jsonencode(output.service_ids)}. (With count, removing an entry shifts every later one onto a different instance.)"
  }
}

run "urls_use_the_name_environment_and_port" {
  variables {
    environment = "prod"
    services = {
      api = { image = "acme/api:1.4.0", port = 9000 }
      web = { image = "acme/web:2.0.1" }
    }
  }

  assert {
    condition     = jsonencode(output.urls) == jsonencode({ api = "http://api.prod.internal:9000", web = "http://web.prod.internal:8080" })
    error_message = "With environment = \"prod\", api on port 9000 and web on the default port, expected urls to be {api = \"http://api.prod.internal:9000\", web = \"http://web.prod.internal:8080\"}, got ${jsonencode(output.urls)}."
  }
}

run "api_url_reads_the_api_instance" {
  variables {
    environment = "staging"
    services = {
      api    = { image = "acme/api:1.4.0" }
      worker = { image = "acme/worker:3.1.0", port = 9100 }
    }
  }

  assert {
    condition     = output.api_url == "http://api.staging.internal:8080"
    error_message = "With environment = \"staging\", expected api_url to be \"http://api.staging.internal:8080\", got ${jsonencode(output.api_url)}."
  }
}

run "adds_up_the_replicas" {
  variables {
    environment = "dev"
    services = {
      api = { image = "acme/api:1.4.0", replicas = 3 }
      web = { image = "acme/web:2.0.1" }
    }
  }

  assert {
    condition     = output.total_replicas == 4
    error_message = "api has 3 replicas and web the default 1, so expected total_replicas to be 4, got ${jsonencode(output.total_replicas)}."
  }
}

run "metrics_is_off_by_default" {
  variables {
    environment = "dev"
    services = {
      api = { image = "acme/api:1.4.0" }
      web = { image = "acme/web:2.0.1" }
    }
  }

  assert {
    condition     = try(jsonencode(sort(keys(output.urls))) == jsonencode(["api", "web"]), false)
    error_message = "With enable_metrics left at false, expected urls to have only the keys api and web, got ${jsonencode(output.urls)}."
  }

  assert {
    condition     = output.metrics_url == null
    error_message = "With enable_metrics left at false, expected metrics_url to be null, got ${jsonencode(output.metrics_url)}."
  }
}

run "metrics_can_be_switched_on" {
  variables {
    environment    = "dev"
    enable_metrics = true
    services = {
      api = { image = "acme/api:1.4.0" }
    }
  }

  assert {
    condition     = output.metrics_url == "http://metrics.dev.internal:9090"
    error_message = "With enable_metrics = true, expected metrics_url to be \"http://metrics.dev.internal:9090\", got ${jsonencode(output.metrics_url)}."
  }

  assert {
    condition     = try(output.urls["metrics"] == "http://metrics.dev.internal:9090", false)
    error_message = "With enable_metrics = true, expected urls to include metrics = \"http://metrics.dev.internal:9090\", got ${jsonencode(output.urls)}."
  }
}
