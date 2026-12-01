[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$VdpDesk,

    [string]$RegistryStore,

    [switch]$Offline
)

$ErrorActionPreference = 'Stop'
$executable = (Get-Item -LiteralPath $VdpDesk).FullName
$project = Join-Path $PSScriptRoot 'Retail-Monthly-Executive-Review.vdp'
foreach ($requiredFile in @($project, 'Data\RetailScorecard.csv', 'Data\RetailRegionalRevenue.csv', 'Data\schema.ini')) {
    $path = $requiredFile
    if (-not [System.IO.Path]::IsPathRooted($path)) {
        $path = Join-Path $PSScriptRoot $path
    }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "The Retail sample requires $path"
    }
}

$arguments = @()
if ($Offline) {
    $arguments += '--offline'
    $arguments += '--no-agent-server'
}
$arguments += '"' + $project + '"'

$previousShim = $env:KEYMNT_REGSHIM
$previousStore = $env:KEYMNT_REGSHIM_STORE
try {
    if ($RegistryStore) {
        $env:KEYMNT_REGSHIM = '1'
        $env:KEYMNT_REGSHIM_STORE = (Get-Item -LiteralPath $RegistryStore).FullName
    }
    Start-Process -FilePath $executable -WorkingDirectory $PSScriptRoot -ArgumentList $arguments -PassThru
}
finally {
    $env:KEYMNT_REGSHIM = $previousShim
    $env:KEYMNT_REGSHIM_STORE = $previousStore
}
