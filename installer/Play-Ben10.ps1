param(
    [ValidateSet("vulkan", "d3d12")]
    [string] $Backend
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$private = Join-Path $root 'private'

if (-not (Test-Path (Join-Path $private 'default.xex'))) {
    throw "Dump não instalado. Execute Install-Ben10.ps1 primeiro."
}

if (-not $Backend) {
    Write-Host "1) ReXGlue Vulkan"
    Write-Host "2) Glue2GPU D3D12"
    $choice = Read-Host "Escolha o renderer"
    $Backend = if ($choice -eq '2') { 'd3d12' } else { 'vulkan' }
}

$exe = if ($Backend -eq 'vulkan') {
    Join-Path $root 'bin\vulkan\ben10_vilgax_attacks.exe'
} else {
    Join-Path $root 'bin\d3d12\ben10_vilgax_attacks.exe'
}

if (-not (Test-Path -LiteralPath $exe)) {
    throw "Build $Backend não encontrada: $exe"
}

$args = @("--game_data_root=$private", "--fullscreen=false")
if ($Backend -eq 'vulkan') {
    $args += '--gpu_backend=vulkan'
} else {
    $args += '--gpu_backend=d3d12'
    $args += '--gpu_plugin=regpu'
}

Start-Process -FilePath $exe -ArgumentList $args -WorkingDirectory (Split-Path $exe)
