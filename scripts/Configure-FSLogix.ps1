<#
.SYNOPSIS
    Configures FSLogix profile containers on an Azure Virtual Desktop session host.

.DESCRIPTION
    Run this script as an administrator on EACH session host in the pooled host pool.
    It enables Cloud Kerberos ticket retrieval for Azure Files, configures the Entra
    credential-key profile setting, and sets the FSLogix profile-container registry
    values used by this lab.

    The source lab's first script block incorrectly used "fslogix" as the storage
    account name. The appendix identifies the actual lab account as "marwanavd33".
    This script keeps the storage-account and share names separate and configurable.

.PARAMETER StorageAccountName
    Azure Storage account name (not the file share name).

.PARAMETER FileShareName
    Azure Files share that stores FSLogix VHDX containers.

.PARAMETER ProfileSizeMB
    Maximum dynamic profile-container size in MB.

.EXAMPLE
    .\Configure-FSLogix.ps1

.EXAMPLE
    .\Configure-FSLogix.ps1 -StorageAccountName 'contosoprofiles' -FileShareName 'profiles'
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter()]
    [ValidatePattern('^[a-z0-9]{3,24}$')]
    [string]$StorageAccountName = 'marwanavd33',

    [Parameter()]
    [ValidatePattern('^[a-z0-9](?:[a-z0-9-]{1,61}[a-z0-9])?$')]
    [string]$FileShareName = 'fslogix',

    [Parameter()]
    [ValidateRange(1024, 102400)]
    [int]$ProfileSizeMB = 30000
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Set-RegistryDword {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [int]$Value
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }

    New-ItemProperty -LiteralPath $Path -Name $Name -PropertyType DWord -Value $Value -Force | Out-Null
}

function Set-RegistryString {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [string]$Value
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }

    New-ItemProperty -LiteralPath $Path -Name $Name -PropertyType String -Value $Value -Force | Out-Null
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script in an elevated PowerShell session or through Azure VM Run Command.'
}

$profileSharePath = "\\$StorageAccountName.file.core.windows.net\$FileShareName"
$kerberosPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa\Kerberos\Parameters'
$azureAdPath = 'HKLM:\SOFTWARE\Policies\Microsoft\AzureADAccount'
$fslogixPath = 'HKLM:\SOFTWARE\FSLogix\Profiles'

Write-Host "Configuring FSLogix profile storage: $profileSharePath" -ForegroundColor Cyan

$applyChanges = $PSCmdlet.ShouldProcess($env:COMPUTERNAME, 'Configure Azure Files Kerberos and FSLogix registry settings')
if (-not $applyChanges) {
    Write-Host "WhatIf: would configure FSLogix to use $profileSharePath" -ForegroundColor Yellow
    return
}

# Allow Windows to retrieve cloud Kerberos tickets for the Azure Files endpoint.
Set-RegistryDword -Path $kerberosPath -Name 'CloudKerberosTicketRetrievalEnabled' -Value 1

# Required by the Entra-joined host configuration documented in this lab.
Set-RegistryDword -Path $azureAdPath -Name 'LoadCredKeyFromProfile' -Value 1

# Enable dynamic FSLogix profile containers stored as VHDX files on Azure Files.
Set-RegistryDword -Path $fslogixPath -Name 'Enabled' -Value 1
Set-RegistryDword -Path $fslogixPath -Name 'DeleteLocalProfileWhenVHDShouldApply' -Value 1
Set-RegistryDword -Path $fslogixPath -Name 'FlipFlopProfileDirectoryName' -Value 1
Set-RegistryDword -Path $fslogixPath -Name 'IsDynamic' -Value 1
Set-RegistryDword -Path $fslogixPath -Name 'SizeInMBs' -Value $ProfileSizeMB
Set-RegistryString -Path $fslogixPath -Name 'VolumeType' -Value 'VHDX'
Set-RegistryString -Path $fslogixPath -Name 'VHDLocations' -Value $profileSharePath

Write-Host ''
Write-Host 'Current FSLogix profile settings:' -ForegroundColor Green
Get-ItemProperty -LiteralPath $fslogixPath |
    Select-Object Enabled, DeleteLocalProfileWhenVHDShouldApply, FlipFlopProfileDirectoryName,
                  IsDynamic, SizeInMBs, VolumeType, VHDLocations |
    Format-List

Write-Host 'Cloud Kerberos ticket retrieval:' -ForegroundColor Green
Get-ItemProperty -LiteralPath $kerberosPath |
    Select-Object CloudKerberosTicketRetrievalEnabled |
    Format-List

Write-Warning 'Restart the session host during a maintenance window, then test a real user sign-in and verify the FSLogix VHDX is created and reattached.'
Write-Warning 'This script does not enable Microsoft Entra Kerberos on the storage account, grant tenant admin consent, create Azure Files RBAC assignments, or configure directory ACLs. Complete those steps separately.'
