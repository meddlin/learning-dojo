variable "name" {
  description = "Name of the database, such as \"orders\"."
  type        = string
}

variable "engine" {
  description = "Database engine."
  type        = string
  default     = "postgres"
}
