variable "resource_group_name" {
  description = "Name of the target resource group"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "prefix" {
  description = "Naming prefix for security resources"
  type        = string
}

variable "unique_suffix" {
  description = "Globally unique alphanumeric suffix for Key Vault"
  type        = string
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}
