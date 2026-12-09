targetScope = 'resourceGroup'

@description('Name of the existing VM. The SQL VM resource must use the same name.')
param vmName string

@description('Resource ID of the VM. Passing the VM module output creates the deployment dependency.')
param vmId string

param location string

@allowed([
  'PAYG'
  'AHUB'
  'DR'
])
param sqlLicenseType string = 'PAYG'

@description('LUN of the managed data disk that holds SQL data files (and tempdb on VM sizes with no local temp disk). Must match a dataDisks entry on the VM.')
param dataDiskLun int

@description('LUN of the managed data disk that holds SQL transaction log files. Must match a dataDisks entry on the VM.')
param logDiskLun int

@description('Default SQL data file path. The SQL IaaS extension creates the volume and this folder.')
param sqlDataPath string = 'F:\\SQLData'

@description('Default SQL log file path. The SQL IaaS extension creates the volume and this folder.')
param sqlLogPath string = 'G:\\SQLLog'

resource sqlVM 'Microsoft.SqlVirtualMachine/sqlVirtualMachines@2023-10-01' = {
  name: vmName
  location: location
  properties: {
    virtualMachineResourceId: vmId

    sqlServerLicenseType: sqlLicenseType
    sqlManagement: 'Full'
    sqlImageSku: 'Standard'
    sqlImageOffer: 'SQL2022-WS2022'

    serverConfigurationsManagementSettings: {
      sqlConnectivityUpdateSettings: {
        connectivityType: 'PRIVATE'
        port: 1433
      }
    }

    storageConfigurationSettings: {
      diskConfigurationType: 'NEW'
      storageWorkloadType: 'GENERAL'
      sqlDataSettings: {
        defaultFilePath: sqlDataPath
        luns: [
          dataDiskLun
        ]
        useStoragePool: false
      }
      sqlLogSettings: {
        defaultFilePath: sqlLogPath
        luns: [
          logDiskLun
        ]
        useStoragePool: false
      }
    }
  }
}

output sqlVmId string = sqlVM.id
