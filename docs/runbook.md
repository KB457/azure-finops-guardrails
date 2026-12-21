# FinOps Guardrails Runbook

## Purpose
Control cost in an Azure subscription. Budgets warn early, policies stop
expensive resources, and automation removes anything temporary.

## Tag standard
Every resource group must have:
- project: what it belongs to
- ephemeral: true (temporary) or false (keep)
- expiry: a date as YYYY-MM-DD, or "none"

## Guardrails
1. Budget: monthly amount set in Terraform (monthly_budget). Email alerts at
   50%, 80% and 100% of actual spend, plus 100% of forecast spend.
2. Policy: resource groups need the three tags; expensive types are blocked
   (VPN/ExpressRoute gateways, dedicated hosts, firewalls); VM sizes limited
   to small B-series.
3. Locks: rg-tfstate and rg-finops cannot be deleted.
4. Expiry reaper: daily, deletes groups with ephemeral=true and a past expiry.
5. Kill switch: budget alert at 100% triggers deletion of ephemeral groups.
6. Weekly cost email (Sundays).

## Daily use
- Create a project: make a resource group with the three tags and a short expiry.
- Extend a project: change its expiry tag.
- Protect a group: set ephemeral=false.

## If a budget alert fires
1. Check Cost analysis: group by resource group to find the source.
2. Delete or stop the offending resources.
3. If it is a real emergency, trigger the kill switch (Test action group).

## Teardown
Remove the delete lock on rg-finops before deleting anything inside it.
Delete the Logic Apps and action groups last.

## Known limits
- Cost data lags by hours, so alerts are not instant.
- The kill switch only deletes where it has been given delete rights.
- Policy cannot force tags to hold sensible values, only to exist.