/*
Docs - https://learn.microsoft.com/en-us/azure/azure-sql/virtual-machines/windows/create-sql-vm-bicep?view=azuresql&tabs=CLI
*/

targetScope = 'resourceGroup'

param location string
param vmName string

@description('Windows computer name (NetBIOS name) of the guest OS. Windows limits this to 15 characters.')
@minLength(1)
@maxLength(15)
param computerName string = 'SQLVM-DEMO'

param vmSize string = 'Standard_D4as_v5'
param nicID string
param adminUsername string
@secure()
param adminPassword string

@description('Storage SKU for the SQL data and log disks.')
@allowed([
  'Premium_LRS'
  'StandardSSD_LRS'
])
param sqlDiskStorageAccountType string = 'Premium_LRS'

@description('LUN of the SQL data disk. Must match dataDiskLun in sql-vm-config.bicep.')
param dataDiskLun int

@description('Size of the SQL data disk in GB.')
param dataDiskSizeGB int = 128

@description('LUN of the SQL log disk. Must match logDiskLun in sql-vm-config.bicep.')
param logDiskLun int

@description('Size of the SQL log disk in GB.')
param logDiskSizeGB int = 64

resource vm 'Microsoft.Compute/virtualMachines@2026-04-01' = {
  name: vmName
  location: location

  // Required by the AADLoginForWindows extension below.
  identity: {
    type: 'SystemAssigned'
  }

  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }

    securityProfile: {
      /*
      Encrypts temp disk and caches end to end. Needs the EncryptionAtHost feature registered on the subscription.

      Register-AzProviderFeature -ProviderNamespace Microsoft.Compute -FeatureName EncryptionAtHost
      Get-AzProviderFeature -ProviderNamespace Microsoft.Compute -FeatureName EncryptionAtHost
      Register-AzResourceProvider -ProviderNamespace Microsoft.Compute

      */
      encryptionAtHost: true
      securityType: 'TrustedLaunch'
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
    }

    osProfile: {
      computerName: computerName
      adminUsername: adminUsername
      adminPassword: adminPassword
    }

    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftSQLServer'
        offer: 'sql2022-ws2022'
        sku: 'standard-gen2'
        version: 'latest'
      }

      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }

        diskSizeGB: 128
      }

      dataDisks: [
        {
          // SQL data files
          lun: dataDiskLun
          createOption: 'Empty'
          diskSizeGB: dataDiskSizeGB
          caching: 'ReadOnly'
          managedDisk: {
            storageAccountType: sqlDiskStorageAccountType
          }
        }
        {
          // SQL transaction log files
          lun: logDiskLun
          createOption: 'Empty'
          diskSizeGB: logDiskSizeGB
          caching: 'None'
          managedDisk: {
            storageAccountType: sqlDiskStorageAccountType
          }
        }
      ]
    }

    networkProfile: {
      networkInterfaces: [
        { id: nicID }
      ]
    }
  }
}

// Joins the VM to Microsoft Entra ID and enables Entra sign-in.
// Needs the system-assigned identity above and outbound HTTPS to Entra endpoints at deploy time.
// Azure roles (Virtual Machine Administrator Login / User Login) are assigned outside this template.
resource aadLogin 'Microsoft.Compute/virtualMachines/extensions@2026-04-01' = {
  parent: vm
  name: 'AADLoginForWindows'
  location: location
  properties: {
    publisher: 'Microsoft.Azure.ActiveDirectory'
    type: 'AADLoginForWindows'
    typeHandlerVersion: '2.0'
    autoUpgradeMinorVersion: true
  }
}

output vmID string = vm.id
