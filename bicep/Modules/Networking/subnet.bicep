targetScope = 'resourceGroup'

param vnetName string
param subnetName string
param subnetPrefix string

@description('Whether the subnet has default outbound internet access. false makes it a private subnet.')
param defaultOutboundAccess bool

resource vnet 'Microsoft.Network/virtualNetworks@2026-03-01' existing = {
  name: vnetName
}

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2026-03-01' = {
  name: subnetName
  parent: vnet

  properties: {
    addressPrefix: subnetPrefix
    defaultOutboundAccess: defaultOutboundAccess
    privateEndpointNetworkPolicies: 'Disabled'
  }
}

output subnetId string = subnet.id
