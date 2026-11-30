output "managed_identity_id" {
  value = azurerm_user_assigned_identity.app.id
}

output "managed_identity_principal_id" {
  value = azurerm_user_assigned_identity.app.principal_id
}

output "managed_identity_client_id" {
  value = azurerm_user_assigned_identity.app.client_id
}

output "key_vault_id" {
  value = azurerm_key_vault.main.id
}

output "key_vault_uri" {
  value = azurerm_key_vault.main.vault_uri
}

output "welcome_secret_uri" {
  value = azurerm_key_vault_secret.app_message.versionless_id
}
