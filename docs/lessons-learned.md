# Lessons learned

Things that went wrong while building this lab, and what each one taught me.

## 1. Default address space overlapped with production
The portal suggests `10.0.0.0/16` for every new VNet. That range was already used by an existing production VNet, which would have made peering or VPN between them impossible later.
**Fix:** planned non-overlapping ranges up front (`10.20.0.0/16` hub, `10.30.0.0/16` spoke). Azure won't let you remove an address range while a subnet still sits in it, so the order is: new range → new subnet → delete old subnet → delete old range.

## 2. NSG rule with the wrong source port
First attempt at the RDP rule had source port `3389`. The client side of a connection uses a random high port, so the rule would never match.
**Fix:** source port is always `*`, only the destination port is specific.

## 3. My own policy blocked my own VM
VM creation failed with `RequestDisallowedByPolicy`. The "Allowed VM SKUs" policy I had assigned to the subscription didn't include the size I picked.
**Lesson:** a Deny policy stops the deployment before anything is created, so no cost. Updated the allowed list instead of disabling the policy.

## 4. Quota: 0 vCPUs for the B-series
New subscriptions have per-family vCPU limits. The B-series showed "Insufficient quota – family limit".
**Fix:** used a family with available quota (`Standard_D2als_v6`). Alternative: request a quota increase under *Quotas → Compute*.

## 5. Azure's own auto-created resource group was blocked
Network Watcher tries to create `NetworkWatcherRG` automatically. The "Require tag on resource groups" policy denied it because Azure creates it without tags.
**Fix:** created `NetworkWatcherRG` myself with the required tag. Policies apply to platform-created resources too.

## 6. Ping failed although the NSG allowed it
Rule 110 allows ICMP from the hub, but ping still timed out. Windows Server blocks inbound ICMP in its own firewall by default.
**Lesson:** traffic has to pass two layers, the NSG and the guest OS firewall. When troubleshooting, check both.

## 7. Deleting a VM leaves the NIC behind
VM, OS disk and NIC are separate resources. The portal deleted the disk but left the NICs.
**Fix:** in Bicep, `deleteOption: 'Delete'` on both the OS disk and the NIC. Orphaned disks and public IPs are a common hidden cost.
