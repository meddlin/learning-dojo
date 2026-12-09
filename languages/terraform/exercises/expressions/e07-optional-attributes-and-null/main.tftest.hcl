run "fills_in_defaults_for_a_minimal_service" {
  variables {
    service = { name = "cart" }
  }

  assert {
    condition = jsonencode(output.settings) == jsonencode({
      name         = "cart"
      port         = 8080
      replicas     = 2
      public       = false
      owner        = null
      tags         = {}
      health_check = { path = "/healthz", interval = 30 }
    })
    error_message = "With service = { name = \"cart\" }, expected settings {health_check = {interval = 30, path = \"/healthz\"}, name = \"cart\", owner = null, port = 8080, public = false, replicas = 2, tags = {}}, got ${jsonencode(output.settings)}."
  }

  assert {
    condition     = output.summary == "cart: 2 replicas on port 8080, internal, checked every 30s"
    error_message = "Expected summary \"cart: 2 replicas on port 8080, internal, checked every 30s\", got ${jsonencode(output.summary)}."
  }

  assert {
    condition     = output.health_check_url == "http://cart.internal:8080/healthz"
    error_message = "Expected health_check_url \"http://cart.internal:8080/healthz\", got ${jsonencode(output.health_check_url)}."
  }
}

run "keeps_the_values_that_are_set" {
  variables {
    service = {
      name         = "search"
      port         = 9200
      replicas     = 3
      public       = true
      health_check = { path = "/_cluster/health" }
    }
  }

  assert {
    condition     = output.summary == "search: 3 replicas on port 9200, public, checked every 30s"
    error_message = "Expected summary \"search: 3 replicas on port 9200, public, checked every 30s\" (interval still defaults to 30), got ${jsonencode(output.summary)}."
  }

  assert {
    condition     = output.health_check_url == "http://search.internal:9200/_cluster/health"
    error_message = "Expected health_check_url \"http://search.internal:9200/_cluster/health\", got ${jsonencode(output.health_check_url)}."
  }
}

run "falls_back_when_owner_and_cost_centre_are_missing" {
  variables {
    service = { name = "cart" }
  }

  assert {
    condition     = output.owner == "platform"
    error_message = "With no owner, expected owner \"platform\", got ${jsonencode(output.owner)}."
  }

  assert {
    condition     = output.cost_centre == "shared"
    error_message = "With no cost-centre tag, expected cost_centre \"shared\", got ${jsonencode(output.cost_centre)}."
  }
}

run "uses_owner_and_cost_centre_when_set" {
  variables {
    service = {
      name  = "cart"
      owner = "team-checkout"
      tags = {
        "cost-centre" = "cc-1042"
        env           = "prod"
      }
    }
  }

  assert {
    condition     = output.owner == "team-checkout"
    error_message = "Expected owner \"team-checkout\", got ${jsonencode(output.owner)}."
  }

  assert {
    condition     = output.cost_centre == "cc-1042"
    error_message = "Expected cost_centre \"cc-1042\" (the cost-centre tag), got ${jsonencode(output.cost_centre)}."
  }
}

run "reads_the_database_port_from_raw_settings" {
  variables {
    raw_settings = {
      database = { port = 6432, pool_size = 20 }
    }
  }

  assert {
    condition     = output.db_port == 6432
    error_message = "With raw_settings.database.port = 6432, expected db_port 6432, got ${jsonencode(output.db_port)}."
  }
}

run "falls_back_when_the_database_has_no_port" {
  variables {
    raw_settings = {
      database = { pool_size = 20 }
      cache    = { port = 6379 }
    }
  }

  assert {
    condition     = output.db_port == 5432
    error_message = "raw_settings.database has no port, so expected db_port 5432, got ${jsonencode(output.db_port)}."
  }
}

run "treats_null_retention_as_the_default" {
  variables {
    log_retention_days = null
  }

  assert {
    condition     = output.log_retention_days == 30
    error_message = "With log_retention_days = null, expected the default 30, got ${jsonencode(output.log_retention_days)}."
  }
}

run "rejects_names_that_are_not_dns_safe" {
  command = plan

  variables {
    service = { name = "Cart Service" }
  }

  expect_failures = [var.service]
}
