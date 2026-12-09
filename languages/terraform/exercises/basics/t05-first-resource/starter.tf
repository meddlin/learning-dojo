# Your first resource.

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

# TODO: resource "terraform_data" "release"
#       input = an object with app (the app name) and version (the app version)

output "release_id" {
  description = "The id the release got when it was created."
  value       = null # TODO: the id attribute of terraform_data.release
}

# TODO: output "release_label"  "<app>@<version>", read from the resource's output attribute
