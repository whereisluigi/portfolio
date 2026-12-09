/*
Docs
https://learn.microsoft.com/en-us/azure/templates/microsoft.compute/virtualmachines?pivots=deployment-language-bicep
https://learn.microsoft.com/en-us/azure/azure-sql/virtual-machines/windows/create-sql-vm-bicep?view=azuresql&tabs=CLI
*/

targetScope = 'resourceGroup'

// Defaults live in main.bicep. These are required inputs so the two files cannot drift.
param location string
param vmName string
param computerName string
param adminUsername string
@secure()
param adminPassword string
param vnetName string
param vnetAddressPrefix string
param subnetName string
param subnetPrefix string
param defaultOutboundAccess bool
param privateIPAddress string

// SQL disk LUNs. Defined once here and passed to both the VM and the SQL VM modules so they always match.
var dataDiskLun = 0
var logDiskLun = 1

module vnet '../../Modules/Networking/vnet.bicep' = {
  name: 'deploy-sqlvm-vnet'
  params: {
    location: location
    vnetAddressPrefix: vnetAddressPrefix
    vnetName: vnetName
  }
}

module subnet '../../Modules/Networking/subnet.bicep' = {
  name: 'deploy-sqlvm-subnet'
  params: {
    subnetName: subnetName
    subnetPrefix: subnetPrefix
    defaultOutboundAccess: defaultOutboundAccess
    vnetName: vnet.outputs.vnetName
  }
}

module nic '../../Modules/Networking/nic.bicep' = {
  name: 'deploy-sqlvm-nic'
  params: {
    location: location
    nicName: '${vmName}-nic'
    subnetId: subnet.outputs.subnetId
    privateIPAddress: privateIPAddress
  }
}

module vm '../../Modules/Compute/windows-sql-vm.bicep' = {
  name: 'deploy-sqlvm-vm'
  params: {
    location: location
    adminPassword: adminPassword
    adminUsername: adminUsername
    nicID: nic.outputs.nicId
    vmName: vmName
    computerName: computerName
    dataDiskLun: dataDiskLun
    logDiskLun: logDiskLun
  }
}

module sqlConfig '../../Modules/SQL/sql-vm-config.bicep' = {
  name: 'deploy-sqlvm-sql-config'
  params: {
    location: location
    vmName: vmName
    vmId: vm.outputs.vmID
    sqlLicenseType: 'PAYG'
    dataDiskLun: dataDiskLun
    logDiskLun: logDiskLun
  }
}

output vmId string = vm.outputs.vmID
output nicId string = nic.outputs.nicId
output subnetId string = subnet.outputs.subnetId
output vnetId string = vnet.outputs.vnetId
output sqlVmId string = sqlConfig.outputs.sqlVmId
