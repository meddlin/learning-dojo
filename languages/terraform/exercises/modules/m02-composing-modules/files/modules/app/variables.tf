variable "name" {
  description = "Name of the application, such as \"shop\"."
  type        = string
}

variable "network_id" {
  description = "Id of the network the application runs in."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets the application's instances are spread across."
  type        = list(string)
}

variable "database_endpoint" {
  description = "host:port of the database the application uses."
  type        = string
}

variable "replicas" {
  description = "How many copies of the application to run."
  type        = number
  default     = 2
}
