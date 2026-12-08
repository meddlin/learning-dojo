# Dynamic blocks: generate repeated nested blocks from a collection.

terraform {
  required_providers {
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
  }
}

variable "function_name" {
  description = "Name of the function; the zip is called <function_name>.zip."
  type        = string
  default     = "thumbnailer"
}

variable "app_version" {
  description = "Version written to the VERSION file in the package."
  type        = string
  default     = "1.0.0"
}

variable "source_files" {
  description = "File name in the zip => file content."
  type        = map(string)
  default = {
    "handler.py"    = "def handler(event, context):\n    return {\"statusCode\": 200}\n"
    "settings.json" = "{\"max_width\": 1024}\n"
  }
}

# TODO: data "archive_file" "package"
#       a zip at "${path.module}/build/<function_name>.zip" holding
#       - a file VERSION whose content is var.app_version (a static source block)
#       - one file per entry of var.source_files (a dynamic "source" block)

output "package_path" {
  description = "Where the zip was written."
  value       = null # TODO
}

output "source_code_hash" {
  description = "Base64 SHA-256 of the zip, as Lambda's source_code_hash expects."
  value       = null # TODO
}
