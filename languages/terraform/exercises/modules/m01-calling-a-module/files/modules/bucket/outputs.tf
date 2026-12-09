# The module's outputs: the only values a caller can read, as module.<name>.<output>.

output "id" {
  description = "Unique id of the bucket, assigned when it is created."
  value       = terraform_data.bucket.id
}

output "name" {
  description = "Full name of the bucket, such as \"acme-dev-logs\"."
  value       = terraform_data.bucket.output.name
}

output "arn" {
  description = "Amazon Resource Name of the bucket, such as \"arn:aws:s3:::acme-dev-logs\"."
  value       = "arn:aws:s3:::${terraform_data.bucket.output.name}"
}

output "versioning" {
  description = "Whether versioning is on."
  value       = terraform_data.bucket.output.versioning
}

output "tags" {
  description = "Every tag on the bucket, the standard ones included."
  value       = terraform_data.bucket.output.tags
}
