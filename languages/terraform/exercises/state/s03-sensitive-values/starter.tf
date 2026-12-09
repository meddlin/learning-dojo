# Keep secrets out of plans, logs and outputs.

terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

variable "db_password" {
  description = "Password for the orders database. Leave it unset to generate one."
  type        = string
  default     = null

  # TODO: mark it sensitive
  # TODO: a validation: either null or at least 16 characters (and keep the value out of the message)
}

# TODO: resource "random_password" "db"
#       24 characters; the only special characters allowed are - _ . ~

# TODO: the password to use: var.db_password if set, otherwise the generated one
# TODO: the connection string: "postgresql://app:<password>@db.internal:5432/orders"
# TODO: the payments API key: the contents of payments-api-key.txt, trimmed, marked sensitive

# TODO: resource "terraform_data" "app_release"
#       triggers_replace = { database_url = <connection string>, payments_api_key = <the key>, log_level = "info" }

output "password_source" {
  description = "Whether the password was supplied or generated."
  value       = null # TODO: "supplied" or "generated"
}

# TODO: output "connection_string" (sensitive)
