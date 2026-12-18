// Governance guardrails at subscription scope, using built-in policy definitions.

targetScope = 'subscription'

param allowedVmSkus array
param allowedLocations array
param requiredTagName string

// Built-in definition IDs
var allowedVmSkusDefinition = '/providers/Microsoft.Authorization/policyDefinitions/cccc23c7-8427-4f53-ad12-b6a63eb452b3'
var allowedLocationsDefinition = '/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c'
var requireTagOnRgDefinition = '/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025'

resource allowedSkus 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'allowed-vm-skus'
  properties: {
    displayName: 'Allowed VM SKUs'
    description: 'Only small, cheap VM sizes may be deployed in the lab.'
    policyDefinitionId: allowedVmSkusDefinition
    parameters: {
      listOfAllowedSKUs: {
        value: allowedVmSkus
      }
    }
  }
}

resource allowedLocs 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'allowed-locations'
  properties: {
    displayName: 'Allowed locations'
    description: 'Resources may only be created in the approved regions.'
    policyDefinitionId: allowedLocationsDefinition
    parameters: {
      listOfAllowedLocations: {
        value: allowedLocations
      }
    }
  }
}

resource requireTag 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'require-rg-tag'
  properties: {
    displayName: 'Require tag on resource groups'
    description: 'Every resource group needs the tag "${requiredTagName}" for cost tracking and cleanup.'
    policyDefinitionId: requireTagOnRgDefinition
    parameters: {
      tagName: {
        value: requiredTagName
      }
    }
  }
}
