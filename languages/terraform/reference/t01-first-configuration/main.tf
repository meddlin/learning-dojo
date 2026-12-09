output "greeting" {
  description = "A friendly hello."
  value       = "Hello, Terraform!"
}

output "answer" {
  description = "The answer, as a number."
  value       = 42
}

output "ready" {
  description = "Whether everything is ready."
  value       = true
}

output "languages" {
  description = "Languages Terraform configuration can be written in."
  value       = ["hcl", "json"]
}

output "owner" {
  description = "Who owns this configuration."
  value = {
    name = "Ada"
    team = "platform"
  }
}
