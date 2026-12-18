// Hub and spoke VNets, subnet NSG on the spoke, peering in both directions.

param location string
param tags object

param hubVnetName string = 'vnet-hub'
param hubAddressPrefix string = '10.20.0.0/16'
param hubSubnetPrefix string = '10.20.1.0/24'

param spokeVnetName string = 'vnet-spoke'
param spokeAddressPrefix string = '10.30.0.0/16'
param spokeSubnetPrefix string = '10.30.1.0/24'

// Spoke NSG: only RDP and ping from the hub subnet, everything else from the VNet/peering is denied.
// Rule 4000 sits above the default AllowVnetInBound (65000), so the default never applies.
resource nsgSpoke 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: 'nsg-spoke'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'Allow-RDP-from-Hub'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: hubSubnetPrefix
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
      {
        name: 'Allow-Ping-from-Hub'
        properties: {
          priority: 110
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Icmp'
          sourceAddressPrefix: hubSubnetPrefix
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
      {
        name: 'Deny-All-VNet'
        properties: {
          priority: 4000
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource vnetHub 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: hubVnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        hubAddressPrefix
      ]
    }
    subnets: [
      {
        name: 'snet-hub'
        properties: {
          addressPrefix: hubSubnetPrefix
          defaultOutboundAccess: false // private subnet: no implicit internet access
        }
      }
    ]
  }
}

resource vnetSpoke 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: spokeVnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        spokeAddressPrefix
      ]
    }
    subnets: [
      {
        name: 'snet-spoke'
        properties: {
          addressPrefix: spokeSubnetPrefix
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: nsgSpoke.id
          }
        }
      }
    ]
  }
}

// Peering has to be created on both sides. Gateway transit and forwarded traffic stay off:
// there is no VPN gateway or firewall appliance in the hub (yet).
resource hubToSpoke 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2024-05-01' = {
  parent: vnetHub
  name: 'hub-to-spoke'
  properties: {
    remoteVirtualNetwork: {
      id: vnetSpoke.id
    }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: false
    allowGatewayTransit: false
    useRemoteGateways: false
  }
}

resource spokeToHub 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2024-05-01' = {
  parent: vnetSpoke
  name: 'spoke-to-hub'
  properties: {
    remoteVirtualNetwork: {
      id: vnetHub.id
    }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: false
    allowGatewayTransit: false
    useRemoteGateways: false
  }
}

output hubVnetId string = vnetHub.id
output spokeVnetId string = vnetSpoke.id
output hubSubnetId string = vnetHub.properties.subnets[0].id
output spokeSubnetId string = vnetSpoke.properties.subnets[0].id
