# Architecture

This repository expresses the same small Azure application platform in Bicep and Terraform. Choose one implementation per environment; do not apply both to the same resource group.

```mermaid
flowchart TB
    User[HTTPS client] --> App[Linux Web App<br/>.NET 8]
    App -->|managed identity| KV[Azure Key Vault]
    App -->|telemetry| AI[Application Insights]
    AI --> LAW[Log Analytics Workspace]
    Plan[App Service Plan] --> App

    subgraph RG[Resource Group]
      Plan
      App
      KV
      AI
      LAW
    end
```

## Trust boundaries

| Boundary | Lab control | Production addition |
|---|---|---|
| Internet → Web App | HTTPS only, TLS 1.2+, FTPS disabled | Front Door / App Gateway WAF, access restrictions |
| Web App → Key Vault | system-assigned managed identity, `Key Vault Secrets User` only | private endpoint + private DNS, public network access off |
| CI → Azure | none: CI never authenticates or applies | OIDC federated credential, environment approvals |
| Engineers → state | local state, gitignored | Azure Storage backend with locking, RBAC, versioning |

## Lab vs production

This repository is a **portfolio lab for senior cloud / platform roles**: code is validated (compile, fmt, validate,
mock-provider tests) but nothing here claims to run a production estate.

## Design decisions

- **Two equivalent implementations:** Bicep demonstrates Azure-native modularity; Terraform demonstrates provider-based, stateful IaC.
- **Managed identity and RBAC:** the Web App receives a system-assigned identity and the least-privilege `Key Vault Secrets User` role. No application secret is stored in source.
- **Workspace-based monitoring:** Application Insights sends telemetry to Log Analytics for centralized querying and retention.
- **Environment-aware compute:** non-production uses B1; production uses P0v3. Teams should tune SKU, scale, and availability requirements before production.
- **Globally unique names:** Bicep derives a deterministic suffix. Terraform requires an explicit suffix so naming remains predictable across state migrations.
- **Safe CI:** pull requests compile and lint Bicep, statically validate Terraform and run `terraform test` against a mock provider. CI never authenticates to Azure or applies infrastructure.
- **Naming and cost tags:** CAF abbreviations and mandatory `owner` / `costCenter` tags — see [NAMING_AND_TAGGING.md](NAMING_AND_TAGGING.md).

## Production hardening

For a production workload, add private endpoints and private DNS for Key Vault, restrict App Service ingress, configure diagnostic settings and alerts, use deployment slots, define autoscale, apply Azure Policy, and keep Terraform state in a locked and versioned Azure Storage backend.
