using 'main.bicep'

param location = 'germanywestcentral'
param resourceGroupName = 'rg-p1-network'
param tags = {
  project: 'p1'
}
param deployPolicies = true
param deployTestVms = false
// adminPassword is never stored here: pass it at deploy time (see scripts/deploy.ps1)
