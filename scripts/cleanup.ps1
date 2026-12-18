<#
.SYNOPSIS
  Removes the test VMs only. VNets, peering and NSG stay (they cost nothing).
  Disks and NICs are deleted with the VM because of deleteOption = Delete in vm.bicep.
.PARAMETER All
  Deletes the whole resource group.
#>
param(
    [string] $ResourceGroup = 'rg-p1-network',
    [switch] $All
)

if ($All) {
    az group delete --name $ResourceGroup --yes --no-wait
    Write-Host "Resource group $ResourceGroup is being deleted." -ForegroundColor Yellow
    return
}

foreach ($vm in 'vm-hub', 'vm-spoke') {
    az vm delete --resource-group $ResourceGroup --name $vm --yes
}

# Leftovers check: should list nothing but VNets and the NSG
az resource list --resource-group $ResourceGroup --query "[].{name:name, type:type}" -o table
