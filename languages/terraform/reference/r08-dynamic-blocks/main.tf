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

data "archive_file" "package" {
  type        = "zip"
  output_path = "${path.module}/build/${var.function_name}.zip"

  # Always there: a static block.
  source {
    filename = "VERSION"
    content  = var.app_version
  }

  # One more source block per entry of the map.
  dynamic "source" {
    for_each = var.source_files
    iterator = file

    content {
      filename = file.key
      content  = file.value
    }
  }
}

output "package_path" {
  description = "Where the zip was written."
  value       = data.archive_file.package.output_path
}

output "source_code_hash" {
  description = "Base64 SHA-256 of the zip, as Lambda's source_code_hash expects."
  value       = data.archive_file.package.output_base64sha256
}
