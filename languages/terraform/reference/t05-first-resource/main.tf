variable "app_name" {
  description = "Name of the application being released."
  type        = string
  default     = "web"
}

variable "app_version" {
  description = "Version being released."
  type        = string
  default     = "1.0.0"
}

resource "terraform_data" "release" {
  input = {
    app     = var.app_name
    version = var.app_version
  }
}

output "release_id" {
  description = "The id the release got when it was created."
  value       = terraform_data.release.id
}

output "release_label" {
  description = "What was released, as <app>@<version>."
  value       = "${terraform_data.release.output.app}@${terraform_data.release.output.version}"
}
