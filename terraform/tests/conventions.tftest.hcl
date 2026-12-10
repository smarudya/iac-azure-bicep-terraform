# Offline unit tests: mock provider, no Azure credentials, no state.
# Run: terraform init -backend=false && terraform test

mock_provider "azurerm" {
  override_data {
    target = data.azurerm_client_config.current
    values = {
      tenant_id = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  environment   = "dev"
  unique_suffix = "abc123"

  tags = {
    owner      = "platform-team"
    costCenter = "cc-1234"
  }
}

run "names_follow_caf_convention" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "rg-cloudapp-dev"
    error_message = "Resource group name must be rg-<app>-<env>."
  }

  assert {
    condition     = azurerm_key_vault.this.name == "kv-cloudapp-dev-abc123"
    error_message = "Key Vault name must be kv-<app>-<env>-<suffix>."
  }

  assert {
    condition     = azurerm_linux_web_app.this.name == "app-cloudapp-dev-abc123"
    error_message = "Web app name must be app-<app>-<env>-<suffix>."
  }
}

run "standard_and_cost_tags_applied" {
  command = plan

  assert {
    condition = alltrue([
      azurerm_resource_group.this.tags["owner"] == "platform-team",
      azurerm_resource_group.this.tags["costCenter"] == "cc-1234",
      azurerm_resource_group.this.tags["environment"] == "dev",
      azurerm_resource_group.this.tags["managedBy"] == "terraform",
    ])
    error_message = "Resource group must carry owner, costCenter, environment and managedBy tags."
  }

  assert {
    condition     = azurerm_linux_web_app.this.tags["costCenter"] == "cc-1234"
    error_message = "Cost tags must propagate to child resources."
  }
}

run "security_baseline" {
  command = plan

  assert {
    condition     = azurerm_linux_web_app.this.https_only && azurerm_linux_web_app.this.site_config[0].minimum_tls_version == "1.2"
    error_message = "Web app must be HTTPS-only with TLS >= 1.2."
  }

  assert {
    condition     = azurerm_linux_web_app.this.site_config[0].ftps_state == "Disabled"
    error_message = "FTP(S) deployment must be disabled."
  }

  assert {
    condition     = azurerm_key_vault.this.enable_rbac_authorization && azurerm_key_vault.this.purge_protection_enabled
    error_message = "Key Vault must use RBAC and purge protection."
  }
}

run "dev_uses_cheap_sku" {
  command = plan

  assert {
    condition     = azurerm_service_plan.this.sku_name == "B1"
    error_message = "Non-prod must use the B1 SKU to control cost."
  }
}

run "prod_uses_premium_sku" {
  command = plan

  variables {
    environment = "prod"
  }

  assert {
    condition     = azurerm_service_plan.this.sku_name == "P0v3"
    error_message = "Prod must use P0v3."
  }
}

run "key_vault_name_over_24_chars_is_rejected" {
  command = plan

  variables {
    environment   = "prod"
    unique_suffix = "abcd1234"
  }

  expect_failures = [azurerm_key_vault.this]
}

run "missing_cost_center_is_rejected" {
  command = plan

  variables {
    tags = {
      owner = "platform-team"
    }
  }

  expect_failures = [var.tags]
}

run "unknown_environment_is_rejected" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}
