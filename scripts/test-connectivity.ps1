<#
.SYNOPSIS
  Runs the segmentation test from vm-hub against vm-spoke via Run Command (no RDP or public IP needed).
  Expected: 3389 = True (rule 100), 445 = False (rule 4000).
#>
param(
    [string] $ResourceGroup = 'rg-p1-network',
    [string] $SourceVm = 'vm-hub',
    [string] $TargetIp = '10.30.1.4'
)

$script = @"
Test-NetConnection $TargetIp -Port 3389 | Select-Object RemotePort, TcpTestSucceeded
Test-NetConnection $TargetIp -Port 445  | Select-Object RemotePort, TcpTestSucceeded
"@

az vm run-command invoke `
    --resource-group $ResourceGroup `
    --name $SourceVm `
    --command-id RunPowerShellScript `
    --scripts $script `
    --query "value[0].message" -o tsv
