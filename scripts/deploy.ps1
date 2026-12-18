<#
.SYNOPSIS
  Deploys the hub-spoke lab with Azure CLI.
.EXAMPLE
  ./deploy.ps1 -SubscriptionName "my-sandbox"
  ./deploy.ps1 -SubscriptionName "my-sandbox" -WithTestVms
#>
param(
    [Parameter(Mandatory)] [string] $SubscriptionName,
    [string] $Location = 'germanywestcentral',
    [switch] $WithTestVms
)

$ErrorActionPreference = 'Stop'

# Always make sure we deploy into the sandbox and not into production
az account set --subscription $SubscriptionName
$current = az account show --query name -o tsv
Write-Host "Deploying into subscription: $current" -ForegroundColor Cyan

$template = Join-Path $PSScriptRoot '..\bicep\main.bicep'
$params   = Join-Path $PSScriptRoot '..\bicep\main.bicepparam'

# Preview first, then deploy
az deployment sub what-if --location $Location --template-file $template --parameters $params

$extra = @()
if ($WithTestVms) {
    $pw = Read-Host -AsSecureString 'Admin password for test VMs'
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($pw))
    $extra = @('deployTestVms=true', "adminPassword=$plain")
}

az deployment sub create `
    --name "p1-$(Get-Date -Format yyyyMMdd-HHmm)" `
    --location $Location `
    --template-file $template `
    --parameters $params @extra
