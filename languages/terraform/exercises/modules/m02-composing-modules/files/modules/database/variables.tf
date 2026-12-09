variable "name" {
  description = "Name of the database instance, such as \"shop-db\"."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets the database may be placed in (they become its subnet group)."
  type        = list(string)
}

variable "engine" {
  description = "Database engine."
  type        = string
  default     = "postgres"
}

variable "port" {
  description = "Port the database listens on."
  type        = number
  default     = 5432
}
