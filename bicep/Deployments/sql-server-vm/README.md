# SQL Server on Azure VM

Modular Bicep deployment of a SQL Server 2022 VM on Windows Server 2022, built without Azure Verified Modules so each resource is explicit and readable. Uses the shared modules in `bicep/Modules`.

## What it deploys

- Resource group (subscription-scope deployment)
- Virtual network and private subnet (default outbound access off by default)
- NIC with a static private IP and accelerated networking
- Windows VM from the SQL Server 2022 marketplace image
  - Trusted Launch, secure boot, vTPM, encryption at host
  - System-assigned identity and the Entra ID login extension
  - Separate Premium SSD data and log disks
- SQL IaaS extension (full management, private connectivity on 1433, storage layout for data and log volumes)

## Files

- `main.bicep`: subscription-scope entry point. Creates the resource group and holds parameter defaults.
- `resources.bicep`: resource-group-scope orchestration that wires the shared modules together.

## Design notes

- The admin password has no default. It is a `@secure()` parameter supplied at deploy time as a SecureString.
- Data and log disk LUNs are defined once in `resources.bicep` and passed to both the VM and SQL config modules so they cannot drift.
- Subnets are private by default. Set `defaultOutboundAccess` to `true` only for a first deployment that needs outbound internet before hub connectivity exists.
- Entra role assignments (Virtual Machine Administrator Login / User Login) are intentionally outside the template.
- Encryption at host requires the `EncryptionAtHost` feature registered on the subscription (commands are in `Modules/Compute/windows-sql-vm.bicep`).

## Deploy

Requires the Az PowerShell module and Bicep CLI. All names and addresses are placeholders; adjust the parameters in `main.bicep`.

```powershell
cd .\bicep\Deployments\sql-server-vm
$pw = Read-Host -AsSecureString 'SQL VM admin password'

# Validate only (creates nothing)
Test-AzSubscriptionDeployment -Location eastus -TemplateFile .\main.bicep -adminPassword $pw

# Preview changes
New-AzSubscriptionDeployment -Name deploy-sqlvm -Location eastus -TemplateFile .\main.bicep -adminPassword $pw -WhatIf

# Deploy (private subnet)
New-AzSubscriptionDeployment -Name deploy-sqlvm -Location eastus -TemplateFile .\main.bicep -adminPassword $pw

# Deploy with temporary outbound internet access
New-AzSubscriptionDeployment -Name deploy-sqlvm -Location eastus -TemplateFile .\main.bicep -adminPassword $pw -defaultOutboundAccess $true
```
