/*
Validates the template against Azure, creates nothing
Test-AzSubscriptionDeployment -Location eastus -TemplateFile .\main.bicep

Preview of what would be created
New-AzSubscriptionDeployment -Name deploy-netbase -Location eastus -TemplateFile .\main.bicep -WhatIf

Deploy
New-AzSubscriptionDeployment -Name deploy-netbase -Location eastus -TemplateFile .\main.bicep
*/

targetScope = 'subscription'

@description('Azure region for the resource group and all resources.')
param location string = 'eastus'

@description('Name of the resource group to create.')
param resourceGroupName string = 'rg-netbase-demo'

@description('Tags applied to the resource group. A "Require a tag on resource groups" policy expects the Environment key.')
param tags object = {
  Environment: 'sandbox'
}

@description('Name of the virtual network.')
param vnetName string = 'vnet-netbase-demo-eastus'

@description('Address space of the virtual network.')
param vnetAddressPrefix string = '10.1.0.0/24'

@description('Name of the subnet.')
param subnetName string = 'snet-netbase-demo'

@description('Address prefix of the subnet.')
param subnetPrefix string = '10.1.0.0/27'

@description('Default outbound internet access for the subnet. false = private subnet.')
param defaultOutboundAccess bool = false

// Create resource group
resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module vnet '../../Modules/Networking/vnet.bicep' = {
  name: 'deploy-netbase-vnet'
  scope: rg
  params: {
    location: location
    vnetName: vnetName
    vnetAddressPrefix: vnetAddressPrefix
  }
}

module subnet '../../Modules/Networking/subnet.bicep' = {
  name: 'deploy-netbase-subnet'
  scope: rg
  params: {
    vnetName: vnet.outputs.vnetName
    subnetName: subnetName
    subnetPrefix: subnetPrefix
    defaultOutboundAccess: defaultOutboundAccess
  }
}

output vnetId string = vnet.outputs.vnetId
output subnetId string = subnet.outputs.subnetId
