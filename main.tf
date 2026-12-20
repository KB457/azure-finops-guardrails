terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "sttfstate59274"
    container_name       = "tfstate-finops"
    key                  = "finops.tfstate"
  }
}

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
}

resource "azurerm_resource_group" "finops" {
  name     = "rg-finops"
  location = var.location

  tags = {
    project   = "finops"
    ephemeral = "false"
    expiry    = "none"
  }
}

resource "azurerm_monitor_action_group" "finops_email" {
  name                = "ag-finops-email"
  resource_group_name = azurerm_resource_group.finops.name
  short_name          = "finops-alert"

  email_receiver {
    name                    = "finops-email"
    email_address           = var.alert_email
    use_common_alert_schema = true
  }
}

resource "azurerm_consumption_budget_subscription" "monthly" {
  name            = "budget-sub-monthly"
  subscription_id = "/subscriptions/${var.subscription_id}"
  amount          = var.monthly_budget
  time_grain      = "Monthly"

  time_period {
    start_date = "2026-12-01T00:00:00Z"
  }

  notification {
    enabled        = true
    threshold      = 50
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = [var.alert_email]
    contact_groups = [azurerm_monitor_action_group.finops_email.id]
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = [var.alert_email]
    contact_groups = [azurerm_monitor_action_group.finops_email.id]
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = [var.alert_email]
    contact_groups = [azurerm_monitor_action_group.finops_email.id]
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Forecasted"
    contact_emails = [var.alert_email]
    contact_groups = [azurerm_monitor_action_group.finops_email.id]
  }
}

resource "azurerm_subscription_policy_assignment" "require_tag_project" {
  name                 = "require-tag-project"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025"

  parameters = jsonencode({
    tagName = {
      value = "project"
    }
  })
}

resource "azurerm_subscription_policy_assignment" "require_tag_ephemeral" {
  name                 = "require-tag-ephemeral"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025"

  parameters = jsonencode({
    tagName = {
      value = "ephemeral"
    }
  })
}

resource "azurerm_subscription_policy_assignment" "require_tag_expiry" {
  name                 = "require-tag-expiry"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025"

  parameters = jsonencode({
    tagName = {
      value = "expiry"
    }
  })
}

resource "azurerm_subscription_policy_assignment" "block_expensive_types" {
  name                 = "block-expensive-types"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/6c112d4e-5bc7-47ae-a041-ea2d9dccd749"

  parameters = jsonencode({
    listOfResourceTypesNotAllowed = {
      value = [
        "Microsoft.Network/virtualNetworkGateways",
        "Microsoft.Network/expressRouteCircuits",
        "Microsoft.Compute/hostGroups",
        "Microsoft.Network/azureFirewalls"
      ]
    }
  })
}

resource "azurerm_subscription_policy_assignment" "allowed_vm_sizes" {
  name                 = "allowed-vm-sizes"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/cccc23c7-8427-4f53-ad12-b6a63eb452b3"

  parameters = jsonencode({
    listOfAllowedSKUs = {
      value = [
        "Standard_B1s",
        "Standard_B1ms",
        "Standard_B2s",
        "Standard_B2ats_v2"
      ]
    }
  })
}

data "azurerm_resource_group" "tfstate" {
  name = "rg-tfstate"
}

resource "azurerm_management_lock" "tfstate" {
  name       = "lock-no-delete"
  scope      = data.azurerm_resource_group.tfstate.id
  lock_level = "CanNotDelete"
  notes      = "Holds Terraform state. Never delete."
}

resource "azurerm_management_lock" "finops" {
  name       = "lock-no-delete"
  scope      = azurerm_resource_group.finops.id
  lock_level = "CanNotDelete"
  notes      = "Holds the FinOps alerts and automation. Never delete."
}