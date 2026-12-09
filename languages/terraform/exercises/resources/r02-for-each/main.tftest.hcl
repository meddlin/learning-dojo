run "creates_one_server_per_name" {
  variables {
    server_names = ["web", "api", "worker"]
  }

  assert {
    condition     = try(jsonencode(keys(output.server_ids)) == jsonencode(["api", "web", "worker"]), false)
    error_message = "With server_names = [\"web\", \"api\", \"worker\"], expected server_ids to be a map with the keys api, web and worker, got ${jsonencode(output.server_ids)}."
  }
}

run "hostnames_come_from_each_key" {
  variables {
    server_names = ["web", "api", "worker"]
  }

  assert {
    condition     = jsonencode(output.hostnames) == jsonencode(["api.internal", "web.internal", "worker.internal"])
    error_message = "Expected hostnames to be [\"api.internal\", \"web.internal\", \"worker.internal\"] (in name order), got ${jsonencode(output.hostnames)}."
  }
}

run "removing_a_server_keeps_the_others" {
  variables {
    server_names = ["web", "worker"]
  }

  assert {
    condition     = try(jsonencode(keys(output.server_ids)) == jsonencode(["web", "worker"]), false)
    error_message = "After removing api, expected server_ids to have the keys web and worker, got ${jsonencode(output.server_ids)}."
  }

  assert {
    condition     = try(output.server_ids["web"] == run.creates_one_server_per_name.server_ids["web"] && output.server_ids["worker"] == run.creates_one_server_per_name.server_ids["worker"], false)
    error_message = "Removing api must not touch web or worker: their ids should stay the same. Before: ${jsonencode(run.creates_one_server_per_name.server_ids)}. After: ${jsonencode(output.server_ids)}. (With count, worker slides into api's position and is replaced; with for_each it keeps its key.)"
  }
}

run "adding_a_server_at_the_front_keeps_the_others" {
  variables {
    server_names = ["cache", "web", "worker"]
  }

  assert {
    condition     = try(output.server_ids["web"] == run.creates_one_server_per_name.server_ids["web"] && output.server_ids["worker"] == run.creates_one_server_per_name.server_ids["worker"], false)
    error_message = "Adding cache at the front of the list must not touch web or worker. Ids at the start: ${jsonencode(run.creates_one_server_per_name.server_ids)}. Now: ${jsonencode(output.server_ids)}."
  }
}

run "repeated_names_make_one_server" {
  variables {
    server_names = ["web", "api", "web"]
  }

  assert {
    condition     = jsonencode(output.hostnames) == jsonencode(["api.internal", "web.internal"])
    error_message = "With server_names = [\"web\", \"api\", \"web\"], a set holds web once, so expected hostnames to be [\"api.internal\", \"web.internal\"], got ${jsonencode(output.hostnames)}."
  }
}

run "records_come_from_a_map" {
  variables {
    dns_records = {
      www  = "10.0.0.10"
      mail = "10.0.0.25"
    }
  }

  assert {
    condition     = jsonencode(output.records) == jsonencode({ mail = "mail.example.com A 10.0.0.25", www = "www.example.com A 10.0.0.10" })
    error_message = "With dns_records = { www = \"10.0.0.10\", mail = \"10.0.0.25\" }, expected records to be {mail = \"mail.example.com A 10.0.0.25\", www = \"www.example.com A 10.0.0.10\"}, got ${jsonencode(output.records)}."
  }
}
