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

import {
  to = random_integer.api_port
  id = "8443,8000,8999"
}

resource "random_integer" "api_port" {
  min = 8000
  max = 8999
}

import {
  to = random_string.bucket_suffix
  id = "q7zk2m"
}

# Import records the length from the value and leaves every other setting at its default.
resource "random_string" "bucket_suffix" {
  length = 6
}

import {
  for_each = local.existing_worker_ports
  to       = random_integer.worker_port[each.key]
  id       = "${each.value},9000,9099"
}

resource "random_integer" "worker_port" {
  for_each = local.existing_worker_ports

  min = 9000
  max = 9099
}

output "api_port" {
  description = "The port the API listens on."
  value       = random_integer.api_port.result
}

output "bucket_name" {
  description = "The log bucket's name."
  value       = "acme-logs-${random_string.bucket_suffix.result}"
}

output "worker_ports" {
  description = "Each worker's port."
  value       = { for name, port in random_integer.worker_port : name => port.result }
}
