# terraform_data.backup[*] lists the backup's instances: none, or one. It works with and without count.

run "dev_gets_a_small_instance" {
  assert {
    condition     = output.instance_type == "t3.micro"
    error_message = "With environment = \"dev\", expected instance_type to be \"t3.micro\", got ${jsonencode(output.instance_type)}."
  }
}

run "prod_gets_a_large_instance" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = output.instance_type == "m5.large"
    error_message = "With environment = \"prod\", expected instance_type to be \"m5.large\", got ${jsonencode(output.instance_type)}."
  }
}

run "no_backup_by_default" {
  assert {
    condition     = output.backups_enabled == false
    error_message = "With the defaults (dev, enable_backups = false), expected backups_enabled to be false, got ${jsonencode(output.backups_enabled)}."
  }

  assert {
    condition     = length(terraform_data.backup[*]) == 0
    error_message = "With the defaults (dev, enable_backups = false), expected 0 instances of terraform_data.backup, got ${length(terraform_data.backup[*])}."
  }

  assert {
    condition     = output.backup_id == null
    error_message = "With no backup, expected backup_id to be null, got ${jsonencode(output.backup_id)}."
  }
}

run "backups_can_be_switched_on" {
  variables {
    enable_backups = true
  }

  assert {
    condition     = output.backups_enabled == true
    error_message = "With enable_backups = true, expected backups_enabled to be true, got ${jsonencode(output.backups_enabled)}."
  }

  assert {
    condition     = length(terraform_data.backup[*]) == 1
    error_message = "With enable_backups = true, expected 1 instance of terraform_data.backup, got ${length(terraform_data.backup[*])}."
  }

  assert {
    condition     = output.backup_id != null && output.backup_id == one(terraform_data.backup[*].id)
    error_message = "With enable_backups = true, expected backup_id to be the backup's id${length(terraform_data.backup[*]) == 1 ? ", ${jsonencode(one(terraform_data.backup[*].id))}" : " (and the backup to exist)"}; got ${jsonencode(output.backup_id)}."
  }
}

run "production_always_has_backups" {
  variables {
    environment    = "prod"
    enable_backups = false
  }

  assert {
    condition     = output.backups_enabled == true
    error_message = "With environment = \"prod\" and enable_backups = false, expected backups_enabled to be true (production always has backups), got ${jsonencode(output.backups_enabled)}."
  }

  assert {
    condition     = length(terraform_data.backup[*]) == 1
    error_message = "With environment = \"prod\" and enable_backups = false, expected 1 instance of terraform_data.backup (production always has backups), got ${length(terraform_data.backup[*])}."
  }

  assert {
    condition     = output.backup_id != null && output.backup_id == one(terraform_data.backup[*].id)
    error_message = "In production, expected backup_id to be the backup's id${length(terraform_data.backup[*]) == 1 ? ", ${jsonencode(one(terraform_data.backup[*].id))}" : " (and the backup to exist)"}; got ${jsonencode(output.backup_id)}."
  }
}

run "switching_backups_off_destroys_the_backup" {
  variables {
    environment    = "staging"
    enable_backups = false
  }

  assert {
    condition     = length(terraform_data.backup[*]) == 0
    error_message = "With environment = \"staging\" and enable_backups = false, the backup should be destroyed: expected 0 instances of terraform_data.backup, got ${length(terraform_data.backup[*])}."
  }

  assert {
    condition     = output.backup_id == null
    error_message = "With no backup, expected backup_id to be null, got ${jsonencode(output.backup_id)}."
  }
}
