// Hub-spoke network lab: entry point
// Deploys at subscription scope: resource group, governance policies, network, optional test VMs.

targetScope = 'subscription'

@description('Azure region for all resources.')
param location string = 'germanywestcentral'

@description('Name of the resource group that holds the lab.')
param resourceGroupName string = 'rg-p1-network'

@description('Tags applied to every resource.')
param tags object = {
  project: 'p1'
}

@description('Deploy the governance policies (allowed SKUs, allowed locations, required tag).')
param deployPolicies bool = true

@description('VM sizes allowed in this subscription.')
param allowedVmSkus array = [
  'Standard_B2s'
  'Standard_B2als_v2'
  'Standard_D2als_v6'
]

@description('Regions allowed in this subscription.')
param allowedLocations array = [
  'germanywestcentral'
  'switzerlandnorth'
]

@description('Deploy one test VM in each VNet (no public IP). Delete them after testing.')
param deployTestVms bool = false

@description('Admin user name for the test VMs.')
param adminUsername string = 'labadmin'

@secure()
@description('Admin password for the test VMs. Only needed when deployTestVms = true.')
param adminPassword string = ''

@description('Size of the test VMs. Must be in allowedVmSkus.')
param vmSize string = 'Standard_D2als_v6'

// Policies first, so everything after is checked against them
module policies 'modules/policies.bicep' = if (deployPolicies) {
  name: 'p1-policies'
  params: {
    allowedVmSkus: allowedVmSkus
    allowedLocations: allowedLocations
    requiredTagName: 'project'
  }
}

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module network 'modules/network.bicep' = {
  name: 'p1-network'
  scope: rg
  params: {
    location: location
    tags: tags
  }
}

module vmHub 'modules/vm.bicep' = if (deployTestVms) {
  name: 'p1-vm-hub'
  scope: rg
  params: {
    name: 'vm-hub'
    location: location
    tags: tags
    subnetId: network.outputs.hubSubnetId
    vmSize: vmSize
    adminUsername: adminUsername
    adminPassword: adminPassword
  }
}

module vmSpoke 'modules/vm.bicep' = if (deployTestVms) {
  name: 'p1-vm-spoke'
  scope: rg
  params: {
    name: 'vm-spoke'
    location: location
    tags: tags
    subnetId: network.outputs.spokeSubnetId
    vmSize: vmSize
    adminUsername: adminUsername
    adminPassword: adminPassword
  }
}

output hubVnetId string = network.outputs.hubVnetId
output spokeVnetId string = network.outputs.spokeVnetId
