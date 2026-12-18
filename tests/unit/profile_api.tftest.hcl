mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
    }
  }
}

mock_provider "azurerm" {}

variables {
  enable_telemetry    = false
  location            = "chinaeast2"
  name                = "test-profile"
  resource_group_name = "test-rg"
}

run "china_cdn_uses_supported_profile_api" {
  command = apply

  variables {
    sku = "Standard_ChinaCdn"
  }

  assert {
    condition = (
      output.resource.type == "Microsoft.Cdn/profiles@2024-02-01" &&
      output.resource.location == "Global" &&
      output.resource.body.sku.name == "Standard_ChinaCdn" &&
      output.resource.body.properties.originResponseTimeoutSeconds == 120
    )
    error_message = "The default profile API must support Azure China and preserve the CDN profile settings."
  }
}

run "front_door_honors_profile_api_override" {
  command = apply

  variables {
    resource_types = {
      cdn_profiles = "Microsoft.Cdn/profiles@2024-09-01"
    }
    managed_identities = {
      system_assigned            = true
      user_assigned_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/test-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/test-identity"]
    }
    response_timeout_seconds = 240
  }

  assert {
    condition = (
      output.resource.type == var.resource_types.cdn_profiles &&
      output.resource.body.sku.name == "Standard_AzureFrontDoor" &&
      output.resource.body.properties.originResponseTimeoutSeconds == 240 &&
      output.resource.identity[0].type == "SystemAssigned, UserAssigned" &&
      toset(output.resource.identity[0].identity_ids) == var.managed_identities.user_assigned_resource_ids
    )
    error_message = "Overriding the profile API must preserve the Front Door SKU, origin timeout and managed identities."
  }
}
