param(
    [string]$AsepritePath = 'D:\Program Files\Aseprite\aseprite.exe'
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$source = Join-Path $project 'sprites\地图.aseprite'
$output = Join-Path $project 'sprites\city_map'
if (-not (Test-Path -LiteralPath $AsepritePath -PathType Leaf)) {
    throw 'Set -AsepritePath to your installed Aseprite executable.'
}
# Refuses stale calibration before touching exported textures. Does not edit the master.
& node (Join-Path $PSScriptRoot 'prepare_city_manifest.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Calibration check failed.' }
$manifest = Get-Content -LiteralPath (Join-Path $output 'manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($asset in $manifest.assets) {
    if ($asset.name -eq 'REF_perspective') { continue }
    if ($asset.name -notmatch '^[a-z_]+$') { throw "Unexpected export name: $($asset.name)" }
    $destination = Join-Path $output ($asset.name + '.png')
    # Explicit named layers, one frame, full canvas: no trim, no scale, no merged player group.
    & $AsepritePath --batch --layer $asset.name $source --save-as $destination
    if ($LASTEXITCODE -ne 0) { throw "Export failed: $($asset.name)" }
}
& node (Join-Path $PSScriptRoot 'verify_city_exports.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Pixel verification failed.' }
Write-Output 'Exported and verified 29 layers. Godot will reimport the changed PNGs.'
