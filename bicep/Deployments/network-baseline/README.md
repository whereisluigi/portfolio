# Network baseline

Minimal Bicep deployment of a virtual network and a private subnet. It reuses the shared networking modules in `bicep/Modules/Networking`.

## What it deploys

- Resource group (subscription-scope deployment), tagged with `Environment`
- Virtual network
- Subnet with default outbound access off (private)

## Files

- `main.bicep`: subscription-scope entry point. Creates the resource group, calls the modules, and holds parameter defaults.

## Deploy

Requires the Az PowerShell module and Bicep CLI.

```powershell
cd .\bicep\Deployments\network-baseline

# Validate only (creates nothing)
Test-AzSubscriptionDeployment -Location eastus -TemplateFile .\main.bicep

# Preview changes
New-AzSubscriptionDeployment -Name deploy-netbase -Location eastus -TemplateFile .\main.bicep -WhatIf

# Deploy
New-AzSubscriptionDeployment -Name deploy-netbase -Location eastus -TemplateFile .\main.bicep
```
