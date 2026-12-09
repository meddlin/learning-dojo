# Conditional expressions, and count to make a resource optional.

variable "environment" {
  description = "Which environment this is: dev, staging or prod."
  type        = string
  default     = "dev"
}

variable "enable_backups" {
  description = "Turn on backups outside production (production always has them)."
  type        = bool
  default     = false
}

output "instance_type" {
  value = null # TODO: "m5.large" in prod, "t3.micro" everywhere else
}

# TODO: output "backups_enabled"  true when enable_backups is true or the environment is "prod"

resource "terraform_data" "backup" {
  # TODO: create this only when backups are enabled
  input = "${var.environment}-backups"
}

# TODO: output "backup_id"  the backup's id, or null when there is no backup
