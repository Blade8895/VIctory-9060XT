# The 7900 XTX settings of README.md, translated to an RX 9060 XT 16 GB
# (RDNA4, about 45 % of the XTX's shader rate, 16 GB instead of 24) on a
# Ryzen 7 9800X3D (8 cores / 16 threads, one cache complex) with 64 GB RAM.
#   scripts\play-9060xt.ps1 -Exe <path of your own copy's executable>
#
# What changes against scripts\play.ps1 on the XTX, and why:
# - Series S profile by default: the XTX's card already needs ~36 ms a frame
#   in it; the 9060 XT is card-bound well before that, so the smaller render
#   size (FidelityFX from 2/3 of 1080p) matters more here. -SeriesX for the
#   other one (much slower on this card).
# - Renderer ports 1, 2, 5, 6, 7 on (the 44.9 ms configuration of README.md).
#   They are CPU-side (title memory, locks, descriptor records), so they do
#   not depend on the card. -NoPorts or -Safe leaves them out.
# - The adapter is picked by name ('RX 9060'): this PC also has the Ryzen's iGPU.
# - VRAM: the runtime scales its card budgets by the budget it is given
#   (16 GB tier: card buffer copies 4 MB to 2 GB); the XTX used 10.5 GB, so
#   nothing is set by hand. -More @{VICTORY_TEXTURE_ROOM_PERCENT='85'} if
#   the log shows the card at its budget (textures refused, black ground).
# - Threads: the XTX PC's 8 list threads ran on the 12900K's 8 P-cores (16
#   threads); the 9800X3D has exactly 8 cores / 16 threads, so the same 8.
#   All its cores are of one class and one cache, so no core pinning is
#   needed (cores.rs does nothing there).
param(
    [Parameter(Mandatory)][string]$Exe,
    [switch]$Safe,
    [switch]$NoPorts,
    [switch]$SeriesX,
    [switch]$RayTracing,
    [ValidateSet('diag', 'release')][string]$Build = 'diag',
    [hashtable]$More = @{}
)
# (A name, not a number: a value that parses as a number is a DXGI index.)
$settings = @{ VICTORY_D3D12_ADAPTER = 'RX 9060' }
# Run 20261126-151333: one pipeline stayed "being made" for good on this
# driver, and every frame spent the whole default 500 ms budget waiting for
# it (recording: ~500 ms waiting for pipelines, 280 ms frames, card ~15 %
# busy). 30 ms a frame: new pipelines may still be waited for a little, a
# stuck one costs at most that; draws of it are dropped as before.
$settings.VICTORY_PIPELINE_WAIT_MS = '30'
if (-not ($Safe -or $NoPorts)) {
    $settings.VICTORY_PORT_CONSTANTS = '1'
    $settings.VICTORY_PORT_DESCRIPTORS = '1'
    $settings.VICTORY_PORT_CBV = '1'
    $settings.VICTORY_PORT_GUARD = '1'
    $settings.VICTORY_PORT_JOURNAL = '1'
}
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }
$console = if ($SeriesX) { 'series-x' } else { 'series-s' }
# Every run's output also goes to %LOCALAPPDATA%\victory\logs\run-<time>.log.
$logs = Join-Path $env:LOCALAPPDATA 'victory\logs'
New-Item -ItemType Directory -Force $logs | Out-Null
$log = Join-Path $logs ("run-{0:yyyyMMdd-HHmmss}.log" -f (Get-Date))
$env:NO_COLOR = '1'
Write-Host "Log: $log"
& (Join-Path $PSScriptRoot 'play.ps1') -Exe $Exe -Safe:$Safe -RayTracing:$RayTracing -Build $Build -Console $console -More $settings 2>&1 |
    ForEach-Object { "$_" } | Tee-Object -FilePath $log
