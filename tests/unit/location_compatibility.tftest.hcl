mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id          = "00000000-0000-0000-0000-000000000000"
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "azapi_resource" {
    defaults = {
      id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/test-rg/providers/Microsoft.Cdn/profiles/test-profile"
      name = "test-profile"
    }
  }
}

mock_provider "azurerm" {}

variables {
  location            = "eastus"
  name                = "test-profile"
  resource_group_name = "test-rg"
  sku                 = "Standard_Microsoft"

  cdn_endpoints = {
    test = {
      name = "test-endpoint"
      origins = {
        test = {
          name      = "test-origin"
          host_name = "example.com"
        }
      }
    }
  }
}

run "regional_telemetry_keeps_default_endpoint_location" {
  command = apply

  assert {
    condition     = azapi_resource.telemetry[0].location == "eastus"
    error_message = "The telemetry deployment must use the regional module location."
  }

  assert {
    condition     = azurerm_cdn_endpoint.endpoints["test"].location == "Global"
    error_message = "The legacy CDN endpoint location must remain Global when no override is supplied."
  }
}

run "endpoint_location_can_be_set_independently" {
  command = apply

  variables {
    cdn_endpoint_location = "westus"
  }

  assert {
    condition     = azapi_resource.telemetry[0].location == "eastus"
    error_message = "An endpoint location override must not change telemetry location."
  }

  assert {
    condition     = azurerm_cdn_endpoint.endpoints["test"].location == "westus"
    error_message = "The legacy CDN endpoint location must honor its dedicated input."
  }
}
