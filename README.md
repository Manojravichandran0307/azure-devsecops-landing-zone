# Zero-Trust Azure Cloud Landing Zone & Automated DevSecOps Pipeline

[![Infrastructure CI/CD (Terraform + Checkov)](https://github.com/Manojravichandran0307/azure-devsecops-landing-zone/actions/workflows/terraform.yml/badge.svg)](https://github.com/Manojravichandran0307/azure-devsecops-landing-zone/actions/workflows/terraform.yml)
[![App DevSecOps Pipeline (Docker + Trivy + ACR)](https://github.com/Manojravichandran0307/azure-devsecops-landing-zone/actions/workflows/app-deploy.yml/badge.svg)](https://github.com/Manojravichandran0307/azure-devsecops-landing-zone/actions/workflows/app-deploy.yml)

An enterprise-grade, modular **Terraform** infrastructure and automated **DevSecOps** delivery pipeline on **Microsoft Azure** (`centralindia`). Built around **Zero-Trust identity principles** - eliminating long-lived service principal secrets, container registry admin passwords, and hardcoded application secrets.

---

## Architecture Overview

```mermaid
flowchart LR
    Dev[Developer Push / PR] --> GHA[GitHub Actions CI/CD]
    GHA -- OIDC Token Exchange --> Entra[Azure Entra ID]
    GHA -- Checkov IaC Scan --> TF[Terraform Modular Engine]
    GHA -- Trivy CVE Gate --> ACR[Azure Container Registry]
    TF -- Remote State + Lease Lock --> Blob[(Azure Blob Storage)]
    TF --> VNet[Azure VNet 10.0.0.0/16]
    subgraph VNet
        AppSnet[App Subnet 10.0.1.0/24 + NSG] --> App[Azure Linux Web App]
        PrivSnet[Private Subnet 10.0.2.0/24 + NSG]
    end
    App -- User-Assigned Managed Identity --> ACR
    App -- RBAC Key Vault Secrets User --> KV[Azure Key Vault]
    KV -- AuditEvent Logs --> LAW[Log Analytics Workspace]
```

---

## Security & DevSecOps Controls

| Layer | Implementation | Security Benefit |
| :--- | :--- | :--- |
| **CI/CD Authentication** | GitHub Actions OIDC Workload Identity Federation (`azure/login@v2`) | Zero stored client secrets or certificate rotation overhead |
| **IaC Security Gate** | Checkov static analysis on every PR & push | Detects misconfigurations (TLS versions, NSG rules, RBAC) pre-deploy |
| **Container Hardening** | Multi-stage `python:3.12-slim` non-root `Dockerfile` (`appuser`) | Minimizes attack surface and blocks root container privilege escalation |
| **Supply-Chain CVE Gate** | Trivy (`ghcr.io/aquasecurity/trivy:latest`) with `--exit-code 1` | Blocks images with `CRITICAL` OS/library vulnerabilities before ACR push |
| **Registry Access** | Private ACR (`admin_enabled = false`) + `AcrPull` RBAC | Disables static admin credentials; enforces Managed Identity image pulls |
| **Secrets Management** | Azure Key Vault (`rbac_authorization_enabled = true`) | App Service resolves `@Microsoft.KeyVault(...)` references natively at runtime |
| **Network Segmentation** | VNet (`10.0.0.0/16`) + Subnet Delegation + Default-Deny NSGs | Isolates app tier (`10.0.1.0/24`) and private tier (`10.0.2.0/24`) |
| **Observability & FinOps** | Log Analytics `AuditEvent` diagnostics + `workflow_dispatch` teardown | Centralizes Key Vault access telemetry and prevents idle overnight billing |

---

## Repository Structure

```text
├── .github/workflows/
│   ├── terraform.yml          # Checkov scan, OIDC auth, Terraform plan/apply/destroy
│   └── app-deploy.yml         # Docker build, Trivy CVE scan, ACR push & App restart
├── app/
│   ├── Dockerfile             # Multi-stage, non-root hardened container image
│   ├── main.py                # FastAPI microservice consuming Key Vault secrets
│   └── requirements.txt
└── terraform/
    ├── environments/dev/      # Environment root wiring modules & azurerm backend
    │   ├── backend.tf         # Azure Blob Storage remote state with OIDC & lease lock
    │   ├── main.tf
    │   ├── terraform.tfvars
    │   └── variables.tf
    └── modules/
        ├── network/           # VNet, delegated subnets, default-deny NSGs
        ├── security/          # User-Assigned Managed Identity, RBAC Key Vault & Secret
        └── compute/           # ACR, Linux App Service, Log Analytics diagnostics
```

---

## End-to-End Verification

When deployed, the FastAPI microservice (`app/main.py`) reads the `WELCOME_MESSAGE` environment variable injected natively by Azure App Service from Azure Key Vault via its User-Assigned Managed Identity (`Key Vault Secrets User` RBAC role):

```bash
$ curl -i https://<webapp-name>.azurewebsites.net
HTTP/1.1 200 OK
Content-Type: application/json
Server: uvicorn

{
  "status": "online",
  "architecture": "Zero-Trust Azure Landing Zone",
  "secret_from_key_vault": "Zero-Trust Authenticated via Azure Managed Identity & Key Vault RBAC!",
  "hostname": "fc34ea702de9",
  "timestamp_utc": "2026-12-01T13:24:03.470502+00:00"
}
```

### Live Deployment & Pipeline Proof

![GitHub Actions DevSecOps Pipelines](docs/actions.passed.png)

![Zero-Trust Live Endpoint Response](docs/end-point.png)

### API Endpoints
* `GET /` — Returns service health, container hostname, UTC timestamp, and the runtime secret resolved from Azure Key Vault.
* `GET /health` — Lightweight readiness/liveness probe (`{"status": "healthy"}`) monitored by Azure App Service health checks.
* `GET /docs` — Interactive OpenAPI (Swagger) documentation generated by FastAPI.

---

## Deployment & FinOps Lifecycle

1. **Provision Infrastructure:** Trigger **Infrastructure CI/CD (Terraform + Checkov)** via push to `main` or `workflow_dispatch` (`action: apply`). Terraform validates formatting, runs Checkov, authenticates via OIDC, and provisions all modules using remote state in `rg-tfstate-prod`.
2. **Build, Scan & Deploy Container:** Trigger **App DevSecOps Pipeline (Docker + Trivy + ACR)** to build the multi-stage Docker image, gate on `CRITICAL` CVEs via Trivy, push to ACR, and restart the Linux Web App.
3. **Overnight Cost Control:** Trigger **Infrastructure CI/CD (Terraform + Checkov)** via `workflow_dispatch` with `action: destroy` to tear down hourly compute/registry resources (`rg-zt-dev-landingzone`) while preserving the remote state storage backend (`rg-tfstate-prod`).

---

## Engineering Troubleshooting Log

Real-world cloud and CI/CD issues diagnosed and resolved during implementation:

1. **GitHub Immutable OIDC Subject Claims (`AADSTS700213`):** GitHub enforces repository- and owner-ID-pinned OIDC subject claims (`repo:Manojravichandran0307@208304263/azure-devsecops-landing-zone@1477993215:ref:refs/heads/main`) on new repositories to prevent repository-rename hijacking. Resolved by registering ID-pinned federated credentials in Azure Entra ID alongside branch and pull request subjects.
2. **AzureRM v4 Provider Schema Enforcement:** Updated `azurerm_linux_web_app` in `terraform/modules/compute/main.tf` to pass the Managed Identity's `client_id` UUID (rather than its ARM resource ID) to `container_registry_managed_identity_client_id` and explicitly paired `health_check_eviction_time_in_min = 2` with `health_check_path = "/health"`.
3. **Security Scanner Registry Migration:** Migrated Trivy CI scanning from third-party action tags and Docker Hub to GitHub Container Registry (`ghcr.io/aquasecurity/trivy:latest`) to ensure reliable, unthrottled vulnerability scanning inside GitHub Actions runners.

---

## Author

**Manoj Ravichandran**  
* [GitHub](https://github.com/Manojravichandran0307)
