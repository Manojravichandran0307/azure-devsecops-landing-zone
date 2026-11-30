variable "resource_group_name" {
  description = "Name of the target resource group"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "prefix" {
  description = "Naming prefix for compute resources"
  type        = string
}

variable "unique_suffix" {
  description = "Globally unique alphanumeric suffix"
  type        = string
}

variable "app_subnet_id" {
  description = "Subnet ID for VNet integration"
  type        = string
}

variable "managed_identity_id" {
  description = "Resource ID of the User-Assigned Managed Identity"
  type        = string
}

variable "managed_identity_principal_id" {
  description = "Principal ID of the User-Assigned Managed Identity"
  type        = string
}

variable "key_vault_id" {
  description = "Resource ID of the Key Vault for diagnostic logging"
  type        = string
}

variable "welcome_secret_uri" {
  description = "Versionless secret URI from Key Vault"
  type        = string
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}

variable "managed_identity_client_id" {
  description = "Client ID (UUID) of the User-Assigned Managed Identity"
  type        = string
}
