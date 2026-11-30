terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  prefix = "zt-${var.environment}"
  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
    Project     = "ZeroTrust-LandingZone"
    Security    = "DevSecOps-Validated"
  }
}

resource "azurerm_resource_group" "dev" {
  name     = "rg-${local.prefix}-landingzone"
  location = var.location
  tags     = local.tags
}

module "network" {
  source              = "../../modules/network"
  resource_group_name = azurerm_resource_group.dev.name
  location            = azurerm_resource_group.dev.location
  prefix              = local.prefix
  tags                = local.tags
}

module "security" {
  source              = "../../modules/security"
  resource_group_name = azurerm_resource_group.dev.name
  location            = azurerm_resource_group.dev.location
  prefix              = local.prefix
  unique_suffix       = random_string.suffix.result
  tags                = local.tags
}

module "compute" {
  source                        = "../../modules/compute"
  resource_group_name           = azurerm_resource_group.dev.name
  location                      = azurerm_resource_group.dev.location
  prefix                        = local.prefix
  unique_suffix                 = random_string.suffix.result
  app_subnet_id                 = module.network.app_subnet_id
  managed_identity_id           = module.security.managed_identity_id
  managed_identity_client_id    = module.security.managed_identity_client_id
  managed_identity_principal_id = module.security.managed_identity_principal_id
  key_vault_id                  = module.security.key_vault_id
  welcome_secret_uri            = module.security.welcome_secret_uri
  tags                          = local.tags
}

output "acr_login_server" {
  value = module.compute.acr_login_server
}

output "acr_name" {
  value = module.compute.acr_name
}

output "web_app_name" {
  value = module.compute.web_app_name
}

output "web_app_url" {
  value = module.compute.web_app_url
}
