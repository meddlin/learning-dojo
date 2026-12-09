run "creates_three_replicas_by_default" {
  assert {
    condition     = jsonencode(output.replica_names) == jsonencode(["replica-1", "replica-2", "replica-3"])
    error_message = "With the default replica_count of 3, expected replica_names to be [\"replica-1\", \"replica-2\", \"replica-3\"] (numbered from 1), got ${jsonencode(output.replica_names)}."
  }
}

run "replica_count_sets_how_many" {
  variables {
    replica_count = 5
  }

  assert {
    condition     = jsonencode(output.replica_names) == jsonencode(["replica-1", "replica-2", "replica-3", "replica-4", "replica-5"])
    error_message = "With replica_count = 5, expected replica_names to be [\"replica-1\", ..., \"replica-5\"], got ${jsonencode(output.replica_names)}."
  }
}

run "zero_replicas_creates_none" {
  variables {
    replica_count = 0
  }

  assert {
    condition     = jsonencode(output.replica_names) == "[]"
    error_message = "With replica_count = 0, expected replica_names to be [], got ${jsonencode(output.replica_names)}."
  }
}

run "every_replica_has_its_own_id" {
  variables {
    replica_count = 4
  }

  assert {
    condition     = try(length(output.replica_ids) == 4 && length(distinct(output.replica_ids)) == 4 && alltrue([for id in output.replica_ids : can(regex("^[0-9a-f-]{36}$", id))]), false)
    error_message = "With replica_count = 4, expected replica_ids to hold 4 different ids (the id attribute, a UUID), got ${jsonencode(output.replica_ids)}."
  }
}

run "workers_are_named_from_the_list" {
  variables {
    worker_names = ["alpha", "bravo", "charlie"]
  }

  assert {
    condition     = try(jsonencode(keys(output.worker_ids)) == jsonencode(["alpha", "bravo", "charlie"]), false)
    error_message = "Expected worker_ids to be a map with the keys alpha, bravo and charlie, got ${jsonencode(output.worker_ids)}."
  }
}

run "removing_a_middle_worker_disturbs_the_ones_after_it" {
  variables {
    worker_names = ["alpha", "charlie"]
  }

  assert {
    condition     = try(output.worker_ids["alpha"] == run.workers_are_named_from_the_list.worker_ids["alpha"], false)
    error_message = "alpha comes before the removed worker, so worker[0] should not change and alpha should keep its id. Before: ${jsonencode(run.workers_are_named_from_the_list.worker_ids)}. After removing bravo: ${jsonencode(output.worker_ids)}."
  }

  assert {
    condition     = try(output.worker_ids["charlie"] != run.workers_are_named_from_the_list.worker_ids["charlie"] && output.worker_ids["charlie"] != run.workers_are_named_from_the_list.worker_ids["bravo"], false)
    error_message = "charlie slid from worker[2] to worker[1]. worker[1]'s name changed from bravo to charlie, and the name is in triggers_replace, so it should be replaced (a brand-new id), and worker[2] destroyed. Before: ${jsonencode(run.workers_are_named_from_the_list.worker_ids)}. After removing bravo: ${jsonencode(output.worker_ids)}."
  }
}
