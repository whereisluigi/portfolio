targetScope = 'resourceGroup'

param location string
param nicName string
param subnetId string

@description('Static private IP for the NIC. Must be inside the subnet range and not one of the first four or last address, which Azure reserves.')
param privateIPAddress string

resource nic 'Microsoft.Network/networkInterfaces@2026-03-01' = {
  name: nicName
  location: location
  properties: {
    enableAcceleratedNetworking: true
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Static'
          privateIPAddress: privateIPAddress
          subnet: {
            id: subnetId
          }
        }
      }
    ]
  }
}

output nicId string = nic.id
