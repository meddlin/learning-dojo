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

resource "terraform_data" "replica" {
  count = var.replica_count

  input = "replica-${count.index + 1}"
}

resource "terraform_data" "worker" {
  count = length(var.worker_names)

  input            = var.worker_names[count.index]
  triggers_replace = var.worker_names[count.index]
}

output "replica_names" {
  description = "The name of every replica, in order."
  value       = terraform_data.replica[*].output
}

output "replica_ids" {
  description = "The id of every replica, in order."
  value       = terraform_data.replica[*].id
}

output "worker_ids" {
  description = "Worker name => id."
  value       = { for w in terraform_data.worker : w.output => w.id }
}
