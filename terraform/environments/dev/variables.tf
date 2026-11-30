variable "location" {
  description = "Azure region for dev environment"
  type        = string
  default     = "centralindia"
}

variable "environment" {
  description = "Environment identifier"
  type        = string
  default     = "dev"
}
