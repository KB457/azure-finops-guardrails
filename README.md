# Azure FinOps Guardrails

Budgets, policy and automatic clean-up that keep Azure spend under control.
Built with Terraform, with Logic Apps for the automation.

## Why
Azure bills grow quietly: a forgotten VM, a gateway left running, a test
environment nobody deleted. Alerts tell you after the fact. This setup adds
limits that stop expensive resources being created, and automation that
removes temporary resources on a schedule or when a budget is exceeded.

## What it does
- **Budget alerts:** monthly subscription budget with email alerts at 50%, 80%
  and 100% of actual spend, plus 100% of forecast spend.
- **Policy guardrails:** resource groups must carry `project`, `ephemeral`
  and `expiry` tags. Expensive resource types (VPN/ExpressRoute gateways,
  dedicated hosts, firewalls) and large VM sizes are denied.
- **Delete locks:** the state and FinOps resource groups cannot be deleted.
- **Two layers of protection:** groups tagged `ephemeral=false` are ignored by
  the automation, and the delete locks block deletion even if a tag is wrong
  or the automation misbehaves.
- **Expiry reaper:** a daily Logic App finds resource groups tagged
  `ephemeral=true` whose `expiry` date has passed, and deletes them.
- **Kill switch:** an action group triggers a Logic App that deletes
  ephemeral resource groups when a budget alert fires.
- **Weekly cost email** from Cost Management.

## Tag standard
| Tag | Values | Meaning |
|---|---|---|
| project | text | what the group belongs to |
| ephemeral | true / false | true = may be deleted automatically |
| expiry | YYYY-MM-DD or none | date after which an ephemeral group is deleted |

## Architecture
- Terraform with remote state in Azure Blob Storage (own resource group,
  locked against deletion).
- Terraform manages: resource group, action group, subscription budget,
  five policy assignments and the delete locks.
- Logic Apps (Consumption, pay per run) for the reaper and the kill switch,
  using managed identities with least privilege: Reader on the subscription,
  delete rights only where explicitly granted.
- Region: Sweden Central.

## Evidence
- Policy denies a VPN gateway: `docs/screenshots/08-17-gateway-denied-demo.mp4`
- Policy compliance after the Terraform rebuild:
  `docs/screenshots/08-10b-compliance-after.png`
- Remote state in Blob Storage: `docs/screenshots/08-15-remote-state.png`
- Delete locks: `docs/screenshots/08-18-resource-lock.png`
- Reaper finds and deletes an expired group:
  `docs/screenshots/08-22-reaper-filter-expired.png`
- Kill switch blocked on a protected group:
  `docs/screenshots/08-34-killswitch-blocked-on-protected.png`

## Deploy
1. Create a storage account and container for Terraform state, and update the
   `backend` block in `main.tf`.
2. Create `terraform.tfvars` (not committed):
   subscription_id = "<your subscription id>"
   alert_email     = "<your email>"
3. `terraform init`, `terraform plan -out=tfplan`, `terraform apply tfplan`.

## Limitations
- Cost data lags by hours, so budget alerts are not instant.
- Policy enforces that tags exist, not that their values make sense.
- The Logic Apps were built in the portal and are not yet in Terraform.
- The kill switch is tested through the action group test feature and is not
  yet attached to the live budget. Its delete rights were scoped to a test
  group for safety.
- A VM quota of zero for some families acts as an extra natural cost guard.
- The Defender default initiative (ASC Default) shows as non-compliant in the
  policy dashboard. It is Microsoft's own initiative and not part of this setup.

## Runbook
See `docs/runbook.md`.