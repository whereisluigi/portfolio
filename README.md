# Portfolio

Bicep Infrastructure as code and cloud engineering projects. Each project is self-contained with its own README, and all names, addresses and identifiers are placeholders.

## Projects

| Project | Stack | Description |
| --- | --- | --- |
| [SQL Server on Azure VM](bicep/Deployments/sql-server-vm) | Bicep | Modular deployment of a SQL Server 2022 VM with Trusted Launch, Entra ID login, and separate data and log disks |
| [Network baseline](bicep/Deployments/network-baseline) | Bicep | Minimal VNet and private subnet built from the shared networking modules; deployed through GitHub Actions |

## Pipeline

Deployments run through GitHub Actions, using one reusable workflow and one small caller per deployment.

- Pull requests lint only the deployments they touch (path filters), with no Azure access.
- Manual runs preview with what-if, then deploy, behind an environment approval.
- Azure sign-in uses OIDC with an environment-scoped trust and narrow roles, so no credential is stored.

Details, setup steps and troubleshooting are in [docs/pipeline.md](docs/pipeline.md).

## Repository layout

```
.github/workflows/   One reusable deploy workflow plus one small caller per deployment
bicep/
  Deployments/       One folder per deployment, each with its own README
  Modules/           Reusable modules shared by deployments (Compute, Networking, SQL)
docs/                Pipeline documentation
```

## Conventions

- Modules are single-purpose and reused across deployments.
- Secrets are never stored in the repo. Sensitive values are `@secure()` parameters supplied at deploy time.
- Deployments are validated and previewed (`Test-` and `-WhatIf`) before they are applied.
