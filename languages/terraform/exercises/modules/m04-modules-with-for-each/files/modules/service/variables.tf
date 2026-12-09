variable "name" {
  description = "Name of the service, such as \"api\"."
  type        = string
}

variable "environment" {
  description = "Environment the service runs in, such as \"dev\"."
  type        = string
}

variable "image" {
  description = "Container image to run, such as \"acme/api:1.4.0\"."
  type        = string
}

variable "replicas" {
  description = "How many copies of the service to run."
  type        = number
  default     = 1
}

variable "port" {
  description = "Port the service listens on."
  type        = number
  default     = 8080
}
