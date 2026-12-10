# Azure IaC: Bicep and Terraform

An interview-ready, dual-stack implementation of a small Azure application platform. Bicep and Terraform describe equivalent infrastructure; deploy **one stack per environment**, not both.

## Architecture

| Resource | Purpose |
| --- | --- |
| Resource Group | Lifecycle and access boundary for the workload |
| App Service Plan | Linux compute; B1 outside production and P0v3 in production |
| Linux Web App | Hosts a .NET 8 application with HTTPS, TLS 1.2+, and managed identity |
| Key Vault | Stores application secrets; access uses Azure RBAC instead of credentials |
| Application Insights | Collects application performance and request telemetry |
| Log Analytics | Centralizes Application Insights logs with 30-day retention |

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the diagram, trust boundaries, decisions, and production-hardening recommendations, and [docs/NAMING_AND_TAGGING.md](docs/NAMING_AND_TAGGING.md) for naming conventions, mandatory cost tags and cost guardrails.

## Prerequisites

- Azure CLI with the Bicep CLI installed
- Terraform 1.7 or newer
- An Azure account authorized to create resources and role assignments

Authenticate manually:

```console
az login
az account set --subscription "<subscription-id>"
```

## Deploy with Bicep

Review the placeholder `owner`, `costCenter`, tags and region in `bicep/parameters.dev.json` (both cost tags are required), then run:

```console
az deployment sub what-if \
  --location eastus \
  --template-file bicep/main.bicep \
  --parameters bicep/parameters.dev.json

az deployment sub create \
  --name cloudapp-dev \
  --location eastus \
  --template-file bicep/main.bicep \
  --parameters bicep/parameters.dev.json
```

The subscription-scope deployment creates the resource group and deploys scoped modules into it.

## Deploy with Terraform

Copy the examples, replace placeholders, and review the plan:

```console
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Optional for team use: copy backend.tf.example to backend.tf and configure Azure Storage.
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

Do not commit `terraform.tfvars`, backend configuration, plans, or state. For team use, store state in a versioned Azure Storage account with locking controls and tightly scoped access.

## Validation

Run `scripts/validate.ps1` on PowerShell or `scripts/validate.sh` on Bash. The scripts compile Bicep and run Terraform formatting, validation and `terraform test`. The tests in `terraform/tests/` use a **mock provider**, so they assert naming, mandatory cost tags, SKU-per-environment and the HTTPS/TLS/Key Vault baseline without Azure credentials. GitHub Actions performs the same checks plus `bicep lint` and never runs `apply`.

## Security and cost

- No real secrets, credentials, subscription IDs, or state files belong in this repository.
- The Web App uses managed identity and receives only the `Key Vault Secrets User` role.
- Key Vault purge protection prevents immediate destructive deletion.
- Public endpoints are retained for demo deployability. Use private endpoints, access restrictions, and private DNS for production.
- **Cost warning:** App Service, Application Insights, and Log Analytics can incur ongoing charges. Review current Azure pricing, telemetry volume, and the selected SKU; destroy demonstration resources when finished.

## Portfolio map

This repo is one of ten **portfolio labs for senior cloud / platform roles** (.NET 8, Azure, platform engineering).
Each lab is deliberately scoped and lists its limits; none claims to be a production system.

| Pack | Repo | Focus |
|---|---|---|
| Cloud engineering | [azure-orders-microservice](https://github.com/smarudya/azure-orders-microservice) | Orders API, transactional outbox, Service Bus, problem details |
| Cloud engineering | [dotnet-aci-k8s-lab](https://github.com/smarudya/dotnet-aci-k8s-lab) | Hardened container, Kubernetes probes, HPA, PDB, network policy |
| Cloud engineering | [iac-azure-bicep-terraform](https://github.com/smarudya/iac-azure-bicep-terraform) | Bicep + Terraform, naming and cost-tag conventions, mock-provider tests |
| Cloud engineering | [cloud-observability-demo](https://github.com/smarudya/cloud-observability-demo) | OpenTelemetry, KQL, SLIs/SLOs, burn-rate alerts, incident runbook |
| Cloud engineering | [ai-assist-api-azure](https://github.com/smarudya/ai-assist-api-azure) | Azure OpenAI assist API, per-client rate limits, request size limits |
| Institutional | [entra-oidc-secure-api](https://github.com/smarudya/entra-oidc-secure-api) | Entra ID / OIDC resource server, exact-scope policies, JWKS |
| Institutional | [multi-tenant-saas-dotnet](https://github.com/smarudya/multi-tenant-saas-dotnet) | Tenant isolation, per-tenant quotas and rate limits |
| Institutional | [event-payments-saga](https://github.com/smarudya/event-payments-saga) | Idempotent payments, saga + compensation, outbox, audit |
| Institutional | [gdpr-data-residency-lab](https://github.com/smarudya/gdpr-data-residency-lab) | Fail-closed data residency, PII log redaction |
| Institutional | [platform-golden-path](https://github.com/smarudya/platform-golden-path) | Service template, shared HTTP baseline (ADR-0002), CODEOWNERS |

Every ASP.NET Core API in the portfolio follows the same HTTP baseline: `X-Correlation-ID`, security headers,
RFC 7807 problem details and `/health` + `/ready` probes
([ADR-0002](https://github.com/smarudya/platform-golden-path/blob/main/docs/adr/0002-service-baseline.md)).
