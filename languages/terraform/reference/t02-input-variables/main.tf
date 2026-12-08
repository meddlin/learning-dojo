variable "name" {
  description = "Who to greet."
  type        = string
  default     = "world"
}

variable "team" {
  description = "The team they are on. Required."
  type        = string
}

variable "port" {
  description = "Port of the internal service."
  type        = number
  default     = 8080
}

output "greeting" {
  description = "Says hello to var.name."
  value       = "Hello, ${var.name}!"
}

output "team_greeting" {
  description = "Who is on which team."
  value       = "${var.name} is on the ${var.team} team."
}

output "url" {
  description = "Address of the internal service."
  value       = "http://${var.name}.internal:${var.port}"
}
