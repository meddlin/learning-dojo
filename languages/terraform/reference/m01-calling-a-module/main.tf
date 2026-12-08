variable "environment" {
  description = "Environment to deploy, such as \"dev\" or \"prod\"."
  type        = string
  default     = "dev"
}

module "logs" {
  source = "./modules/bucket"

  name        = "logs"
  environment = var.environment
}

module "assets" {
  source = "./modules/bucket"

  name        = "assets"
  environment = var.environment
  versioning  = false
  tags = {
    team = "web"
  }
}

output "logs_bucket" {
  description = "Full name of the logs bucket."
  value       = module.logs.name
}

output "assets_arn" {
  description = "ARN of the assets bucket."
  value       = module.assets.arn
}

output "assets_tags" {
  description = "Every tag on the assets bucket."
  value       = module.assets.tags
}

output "versioning" {
  description = "Whether each bucket keeps old versions."
  value = {
    logs   = module.logs.versioning
    assets = module.assets.versioning
  }
}

output "bucket_ids" {
  description = "The id of each bucket."
  value = {
    logs   = module.logs.id
    assets = module.assets.id
  }
}
