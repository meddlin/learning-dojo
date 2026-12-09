# Adopt objects that were made by hand, without replacing them.

terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

locals {
  # Ports picked by hand before Terraform, worker => port, all from 9000-9099.
  existing_worker_ports = {
    blue   = 9001
    green  = 9002
    canary = 9050
  }
}

# TODO: import block and resource "random_integer" "api_port"         (import id "8443,8000,8999")
# TODO: import block and resource "random_string" "bucket_suffix"     (import id "q7zk2m")
# TODO: one import block with for_each, and resource "random_integer" "worker_port"
#       (one per entry of local.existing_worker_ports, import id "<port>,9000,9099")

output "api_port" {
  description = "The port the API listens on."
  value       = null # TODO: the imported port, as a number
}

# TODO: output "bucket_name"   "acme-logs-<suffix>"
# TODO: output "worker_ports"  worker => port, as numbers
