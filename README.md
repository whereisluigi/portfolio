# Portfolio

Bicep Infrastructure as code and cloud engineering projects. Each project is self-contained with its own README, and all names, addresses and identifiers are placeholders.

## Projects

| Project | Stack | Description |
| --- | --- | --- |
| [SQL Server on Azure VM](bicep/Deployments/sql-server-vm) | Bicep | Modular deployment of a SQL Server 2022 VM with Trusted Launch, Entra ID login, and separate data and log disks |
| [Network baseline](bicep/Deployments/network-baseline) | Bicep | Minimal VNet and private subnet built from the shared networking modules; deployed through GitHub Actions |

## Repository layout

```
bicep/
  Deployments/   One folder per deployment, each with its own README
  Modules/       Reusable modules shared by deployments (Compute, Networking, SQL)
```

## Conventions

- Modules are single-purpose and reused across deployments.
- Secrets are never stored in the repo. Sensitive values are `@secure()` parameters supplied at deploy time.
- Deployments are validated and previewed (`Test-` and `-WhatIf`) before they are applied.
