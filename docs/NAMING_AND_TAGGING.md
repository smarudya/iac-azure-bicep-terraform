# Naming, tagging and cost conventions

Both stacks follow the same rules so a resource is identifiable, billable and ownable from its name and tags alone.

## Naming

Pattern: `<type-abbreviation>-<application>-<environment>[-<uniqueSuffix>]`, lowercase, hyphen-separated.
Abbreviations follow the Microsoft Cloud Adoption Framework (CAF).

| Resource | Abbrev. | Example | Global uniqueness |
|---|---|---|---|
| Resource group | `rg` | `rg-cloudapp-dev` | no |
| Log Analytics workspace | `log` | `log-cloudapp-dev` | no |
| Application Insights | `appi` | `appi-cloudapp-dev` | no |
| App Service plan | `asp` | `asp-cloudapp-dev` | no |
| Key Vault | `kv` | `kv-cloudapp-dev-a1b2c3d4` | **yes** (3–24 chars) |
| Web app | `app` | `app-cloudapp-dev-a1b2c3d4` | **yes** (DNS name) |

- `environment` is constrained to `dev | test | prod` in both stacks.
- Suffix: Bicep derives it deterministically (`uniqueString(subscription, rg)`); Terraform takes an explicit
  3–8 char `unique_suffix` so names stay stable across state moves.
- Key Vault names are capped at 24 characters (`kv-cloudapp-prod-` + an 8-char suffix would be 25).
  Bicep trims the suffix with `take(..., 24)`; Terraform fails the plan through a `precondition`
  (asserted by the `key_vault_name_over_24_chars_is_rejected` test). Keep `applicationName` short.

## Tagging

| Tag | Source | Required | Purpose |
|---|---|---|---|
| `application` | stack | yes (automatic) | workload grouping |
| `environment` | stack | yes (automatic) | dev/test/prod split in cost reports |
| `managedBy` | stack | yes (automatic) | `bicep` or `terraform`; flags drift from portal edits |
| `owner` | input | **yes, enforced** | accountable team for alerts and cost |
| `costCenter` | input | **yes, enforced** | chargeback / showback |
| `dataClassification` | input | recommended | e.g. `public`, `internal`, `confidential` |

Enforcement:

- **Terraform:** `var.tags` validation rejects a plan without non-empty `owner` and `costCenter`
  (covered by `terraform/tests/conventions.tftest.hcl`, run in CI with a mock provider).
- **Bicep:** `owner` and `costCenter` are required parameters (`@minLength(2)`), merged into every resource's tags.
- **Production:** add Azure Policy `Require a tag on resource groups` + `Inherit a tag from the resource group`
  so portal-created resources are covered too.

## Cost guardrails

| Lever | Lab setting | Notes |
|---|---|---|
| App Service SKU | `B1` non-prod, `P0v3` prod | asserted by Terraform tests |
| Log Analytics retention | 30 days | longer retention = higher cost; archive tier for compliance |
| App Insights | workspace-based | add sampling for high-volume apps |
| Budgets | not deployed | add `Microsoft.Consumption/budgets` per RG with alerts at 50/80/100 % |

Tear down demo environments after use (`terraform destroy` or delete the resource group).
