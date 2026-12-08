# count: several copies from one resource block.

variable "replica_count" {
  description = "How many identical replicas to run."
  type        = number
  default     = 3
}

variable "worker_names" {
  description = "One worker per name."
  type        = list(string)
  default     = ["alpha", "bravo", "charlie"]
}

# TODO: resource "terraform_data" "replica"
#       var.replica_count copies, input "replica-1", "replica-2", ... (numbered from 1)

# TODO: resource "terraform_data" "worker"
#       one copy per name in var.worker_names (with count),
#       input and triggers_replace both set to the worker's name

output "replica_names" {
  description = "The name of every replica, in order."
  value       = null # TODO: a splat over terraform_data.replica
}

output "replica_ids" {
  description = "The id of every replica, in order."
  value       = null # TODO
}

output "worker_ids" {
  description = "Worker name => id."
  value       = null # TODO: a map built with a for expression
}
