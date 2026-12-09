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

locals {
  backups_enabled = var.enable_backups || var.environment == "prod"
}

output "instance_type" {
  value = var.environment == "prod" ? "m5.large" : "t3.micro"
}

output "backups_enabled" {
  value = local.backups_enabled
}

resource "terraform_data" "backup" {
  count = local.backups_enabled ? 1 : 0

  input = "${var.environment}-backups"
}

output "backup_id" {
  # Zero or one ids; one() gives the id, or null when there is no backup.
  value = one(terraform_data.backup[*].id)
}
