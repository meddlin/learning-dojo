# The module's inputs. A caller sets them as arguments in its module block.

variable "name" {
  description = "Short name of the bucket, such as \"logs\". The full name adds the company and the environment."
  type        = string
}

variable "environment" {
  description = "Environment the bucket belongs to, such as \"dev\" or \"prod\"."
  type        = string
}

variable "versioning" {
  description = "Whether to keep old versions of every object. Optional: on unless the caller turns it off."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Extra tags. They are added to the tags every bucket gets (environment and managed_by)."
  type        = map(string)
  default     = {}
}
