param(
    [Parameter(Mandatory = $true)]
    [string] $DumpPath,
    [string] $InstallDir = "$env:LOCALAPPDATA\Ben10-VilgaxAttacks",
    [ValidateSet("vulkan", "d3d12", "both")]
    [string] $Backend = "both",
    [string] $GameDataPath
)

$ErrorActionPreference = "Stop"

function Copy-Tree([string] $Source, [string] $Destination) {
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    Copy-Item -Force -Recurse -Path (Join-Path $Source '*') -Destination $Destination
}

$source = (Resolve-Path -LiteralPath $DumpPath).Path
$install = [IO.Path]::GetFullPath($InstallDir)
$private = Join-Path $install "private"
$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$packageRoot = Split-Path -Parent $scriptRoot

New-Item -ItemType Directory -Force -Path $install, $private | Out-Null

if (Test-Path -LiteralPath $source -PathType Container) {
    $xex = Get-ChildItem -LiteralPath $source -Filter '*.xex' -File | Select-Object -First 1
    if (-not $xex) {
        throw "A pasta do dump não contém um arquivo .xex: $source"
    }
    Copy-Tree $source $private
} elseif ([IO.Path]::GetExtension($source).ToLowerInvariant() -eq '.xex') {
    Copy-Item -Force -LiteralPath $source -Destination (Join-Path $private 'default.xex')
    if ($GameDataPath) {
        $data = (Resolve-Path -LiteralPath $GameDataPath).Path
        if (-not (Test-Path -LiteralPath $data -PathType Container)) {
            throw "GameDataPath não é uma pasta: $data"
        }
        Copy-Tree $data $private
    }
} else {
    throw "DumpPath deve ser um arquivo .xex ou uma pasta de dump extraída."
}

$payload = Join-Path $packageRoot 'dist'
if (Test-Path -LiteralPath (Join-Path $payload 'windows')) {
    Copy-Tree (Join-Path $payload 'windows') $install
}

Copy-Item -Force (Join-Path $scriptRoot 'Play-Ben10.ps1') $install
Copy-Item -Force (Join-Path $scriptRoot 'Play-Ben10.cmd') $install

$required = Join-Path $private 'default.xex'
if (-not (Test-Path -LiteralPath $required)) {
    throw "O dump não instalou private\default.xex."
}

Write-Host "Ben 10 instalado em: $install" -ForegroundColor Green
Write-Host "Dump: $required"
if (-not (Test-Path (Join-Path $private 'l_titl'))) {
    Write-Warning "Você forneceu apenas o .xex. Os arquivos de dados extraídos também são necessários para iniciar o jogo."
}
if ($Backend -eq 'vulkan' -or $Backend -eq 'both') {
    if (-not (Test-Path (Join-Path $install 'bin\vulkan\ben10_vilgax_attacks.exe'))) {
        Write-Warning "Build Vulkan não encontrada em bin\vulkan. Instale o payload Vulkan antes de usar essa opção."
    }
}
if ($Backend -eq 'd3d12' -or $Backend -eq 'both') {
    if (-not (Test-Path (Join-Path $install 'bin\d3d12\ben10_vilgax_attacks.exe'))) {
        Write-Warning "Build D3D12 não encontrada em bin\d3d12. Instale o payload Glue2GPU antes de usar essa opção."
    }
}

Write-Host "Execute Play-Ben10.cmd para escolher Vulkan ou D3D12."
