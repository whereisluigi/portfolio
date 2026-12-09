targetScope = 'resourceGroup'

param location string
param vnetName string
param vnetAddressPrefix string

resource vnet 'Microsoft.Network/virtualNetworks@2026-03-01' = {
  name: vnetName
  location: location

  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
  }
}

output vnetId string = vnet.id
output vnetName string = vnet.name
