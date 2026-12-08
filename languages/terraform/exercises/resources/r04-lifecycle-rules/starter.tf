# The lifecycle block changes how Terraform updates, replaces and destroys a resource.

variable "desired_count" {
  description = "How many instances the autoscaling group starts with."
  type        = number
  default     = 2
}

variable "app_version" {
  description = "The application release to run."
  type        = string
  default     = "1.0.0"
}

variable "instance_type" {
  description = "Size of the app server."
  type        = string
  default     = "t3.small"
}

# TODO: resource "terraform_data" "autoscaling_group"
#       input = var.desired_count; ignore later changes to input

# TODO: resource "terraform_data" "release"
#       input = var.app_version

# TODO: resource "terraform_data" "app_server"
#       input = var.instance_type; replaced whenever release changes;
#       the replacement is created before the old one is destroyed

output "desired_count" {
  description = "The count the autoscaling group was created with."
  value       = null # TODO
}

output "release_id" {
  description = "The release's id."
  value       = null # TODO
}

output "app_server_id" {
  description = "The app server's id."
  value       = null # TODO
}
