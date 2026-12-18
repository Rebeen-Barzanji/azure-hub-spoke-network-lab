# Azure Hub-Spoke Network Lab

A segmented hub-spoke network in Azure, built first in the portal and then as Bicep code. Includes subnet-level NSGs following least privilege, VNet peering, no public IPs, and governance guardrails with Azure Policy.

Built in a dedicated sandbox subscription with a budget alert, fully separated from production.

## Architecture

```mermaid
flowchart LR
    subgraph HUB["vnet-hub · 10.20.0.0/16"]
        H["snet-hub · 10.20.1.0/24<br/>vm-hub (no public IP)"]
    end
    subgraph SPOKE["vnet-spoke · 10.30.0.0/16"]
        S["snet-spoke · 10.30.1.0/24<br/>vm-spoke (no public IP)"]
        NSG{{"nsg-spoke<br/>100 Allow RDP from hub<br/>110 Allow ICMP from hub<br/>4000 Deny all VNet"}}
    end
    H <-->|VNet peering| S
    NSG -.-> S
    INET((Internet)) -. no public IPs .-x H
    INET -.-x S
```

**Governance (subscription scope):**

| Policy | Effect |
|---|---|
| Allowed VM SKUs | Only small, cheap sizes can be deployed |
| Allowed locations | Germany West Central, Switzerland North |
| Require tag on resource groups | Every RG needs a `project` tag |

## What this shows

- **Address planning:** non-overlapping CIDR ranges so the lab could later be connected to other networks
- **Peering:** private connection over the Microsoft backbone; not transitive, so each spoke peers with the hub
- **Segmentation:** the spoke only accepts RDP and ping from the hub subnet. Rule 4000 denies everything else from the VNet before the default `AllowVnetInBound` (65000) can allow it
- **No internet exposure:** no public IPs, private subnets (`defaultOutboundAccess: false`)
- **Governance:** Deny policies stop expensive or non-compliant deployments before they cost anything
- **Infrastructure as code:** the whole setup is reproducible with one command

## Proof

**Peering connected**

![Peering hub to spoke connected](docs/screenshots/p1-peering-connected.png)

**NSG rules on the spoke subnet**

![NSG inbound rules](docs/screenshots/p1-nsg-spoke-rules.png)

**Segmentation test from vm-hub (via Run Command, no RDP needed):** RDP to the spoke succeeds, SMB is blocked.

![Run Command test result](docs/screenshots/p1-nsg-test-runcommand.png)

**Policy assignments on the sandbox subscription**

![Policy assignments](docs/screenshots/p1-policy-assignments.png)

## Repository structure

```
bicep/
  main.bicep              subscription-scope entry point
  main.bicepparam         parameters (no secrets)
  modules/
    network.bicep         VNets, subnets, NSG, peering
    vm.bicep              optional test VM, auto-shutdown, disk/NIC deleted with VM
    policies.bicep        built-in policy assignments
scripts/
  deploy.ps1              what-if, then deploy
  test-connectivity.ps1   runs the port test from vm-hub
  cleanup.ps1             removes test VMs (or the whole RG with -All)
docs/
  lessons-learned.md      what went wrong and what I learned
  screenshots/
```

## Deploy

Requires Azure CLI and rights to assign policies on the target subscription.

```powershell
# Network + policies only (free)
./scripts/deploy.ps1 -SubscriptionName "<your-sandbox>"

# Including the two test VMs (prompts for an admin password)
./scripts/deploy.ps1 -SubscriptionName "<your-sandbox>" -WithTestVms

# Test, then remove the VMs again
./scripts/test-connectivity.ps1
./scripts/cleanup.ps1
```

## Cost

VNets, peering (within a region, idle) and NSGs cost nothing. The two test VMs cost roughly USD 0.19 per hour each while running, so they're deployed only for testing and deleted right after. Auto-shutdown at 19:00 is a safety net.

## Lessons learned

The interesting part was what went wrong: overlapping address ranges, my own policy blocking my VM, vCPU quota on a new subscription, and Azure's auto-created `NetworkWatcherRG` being denied by the tag policy. Details in [docs/lessons-learned.md](docs/lessons-learned.md).

## Next steps

- Azure Bastion for admin access to the hub
- Private endpoint for a storage account in the spoke
- Azure Firewall in the hub with forced tunnelling from the spoke
