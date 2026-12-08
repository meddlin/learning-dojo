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

resource "terraform_data" "autoscaling_group" {
  input = var.desired_count

  lifecycle {
    # An autoscaler owns this number once the group exists.
    ignore_changes = [input]
  }
}

resource "terraform_data" "release" {
  input = var.app_version
}

resource "terraform_data" "app_server" {
  input = var.instance_type

  lifecycle {
    replace_triggered_by  = [terraform_data.release]
    create_before_destroy = true
  }
}

output "desired_count" {
  description = "The count the autoscaling group was created with."
  value       = terraform_data.autoscaling_group.output
}

output "release_id" {
  description = "The release's id."
  value       = terraform_data.release.id
}

output "app_server_id" {
  description = "The app server's id."
  value       = terraform_data.app_server.id
}
