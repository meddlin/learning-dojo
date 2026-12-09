# A storage bucket, the way a module for aws_s3_bucket would build one.
# terraform_data stands in for the real resource, so nothing leaves your machine.

locals {
  full_name = "acme-${var.environment}-${var.name}"

  tags = merge(
    {
      environment = var.environment
      managed_by  = "terraform"
    },
    var.tags,
  )
}

resource "terraform_data" "bucket" {
  input = {
    name       = local.full_name
    versioning = var.versioning
    tags       = local.tags
  }
}
