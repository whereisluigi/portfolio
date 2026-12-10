/*
To deploy:
Prompts for the password, stores it as a SecureString only
$pw = Read-Host -AsSecureString 'SQL VM admin password'

Validates the template against Azure, creates nothing
Test-AzSubscriptionDeployment -Location eastus -TemplateFile .\main.bicep -adminPassword $pw

Preview of what would be created
New-AzSubscriptionDeployment -Name deploy-sqlvm -Location eastus -TemplateFile .\main.bicep -adminPassword $pw -WhatIf

No outbound internet access
New-AzSubscriptionDeployment -Name deploy-sqlvm -Location eastus -TemplateFile .\main.bicep -adminPassword $pw

With outbound internet access
New-AzSubscriptionDeployment -Name deploy-sqlvm -Location eastus -TemplateFile .\main.bicep -adminPassword $pw -defaultOutboundAccess $true
*/

targetScope = 'subscription'

@description('Azure region for the resource group and all resources.')
param location string = 'eastus'

@description('Name of the resource group to create.')
param resourceGroupName string = 'rg-sqlvm-demo'

@description('Tags applied to the resource group. A "Require a tag on resource groups" policy expects the Environment key.')
param tags object = {
  Environment: 'sandbox'
}

@description('Azure VM resource name. The SQL VM resource uses the same name.')
param vmName string = 'vm-sqlvm-demo'

@description('Windows computer name of the guest OS. Windows limits this to 15 characters.')
@minLength(1)
@maxLength(15)
param computerName string = 'SQLVM-DEMO'

@description('Local administrator username for the VM.')
param adminUsername string = 'localadmin'

@description('Local administrator password for the VM. No default: pass it as a SecureString at deployment time.')
@secure()
param adminPassword string

@description('Name of the virtual network.')
param vnetName string = 'vnet-sqlvm-demo-eastus'

@description('Address space of the virtual network.')
param vnetAddressPrefix string = '10.0.0.0/24'

@description('Name of the subnet the VM NIC attaches to.')
param subnetName string = 'snet-sqlvm-demo'

@description('Address prefix of the subnet.')
param subnetPrefix string = '10.0.0.0/27'

@description('Default outbound internet access for the subnet. false = private subnet (final state, outbound comes from the hub peering). Set true only temporarily for the first deployment, before the peering exists.')
param defaultOutboundAccess bool = false

@description('Static private IP of the VM NIC. Must be a usable address inside subnetPrefix (in a /27, .4 through .30). Hub firewall rules and DNS records will depend on it.')
param privateIPAddress string = '10.0.0.4'

// Create resource group
resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module resources 'resources.bicep' = {
  name: 'deploy-sqlvm-resources'
  scope: rg
  params: {
    location: location
    vmName: vmName
    computerName: computerName
    adminUsername: adminUsername
    adminPassword: adminPassword
    vnetName: vnetName
    vnetAddressPrefix: vnetAddressPrefix
    subnetName: subnetName
    subnetPrefix: subnetPrefix
    defaultOutboundAccess: defaultOutboundAccess
    privateIPAddress: privateIPAddress
  }
}
