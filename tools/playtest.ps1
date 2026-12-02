param(
    [string]$Godot = "godot",
    [switch]$Pull,
    [switch]$Import,
    [switch]$Check,
    [switch]$Web
)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)
$watch = [Diagnostics.Stopwatch]::StartNew()
function Invoke-Checked([string]$Executable, [string[]]$Arguments) {
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Executable failed (exit $LASTEXITCODE)."
    }
}
$null = Get-Command $Godot -ErrorAction Stop
if ($Pull) {
    $dirty = git status --porcelain
    if ($LASTEXITCODE -ne 0) { throw "Unable to inspect repository status." }
    if ($dirty) { throw "Local changes exist. Commit or stash them yourself before pulling." }
    Invoke-Checked git @("pull", "--ff-only")
}
if ($Import -or -not (Test-Path ".godot/imported")) {
    Invoke-Checked $Godot @("--headless", "--path", ".", "--import")
}
if ($Check) {
    Invoke-Checked $Godot @("--headless", "--path", ".", "--script", "res://tests/authored_music.gd")
}
if ($Web) {
    # Local export only. The public release still uses GitHub Actions.
    $output = Join-Path (Get-Location) "build/local-preview"
    New-Item -ItemType Directory -Force $output | Out-Null
    Invoke-Checked $Godot @("--headless", "--path", ".", "--export-release", "Web", (Join-Path $output "index.html"))
    Copy-Item "web/music.js" $output -Force
    foreach ($file in @("soundtrack.ogg","soundtrack_intensity.ogg")) {
        if (Test-Path "audio/generated/$file") { Copy-Item "audio/generated/$file" $output -Force }
    }
    Write-Host ("Local web export ready in {0:N1}s. Serve build/local-preview via HTTP." -f $watch.Elapsed.TotalSeconds)
    return
}
# Native playtest: no export, installer, or public deployment needed.
Start-Process -FilePath (Get-Command $Godot).Source -ArgumentList @("--path", ".") -WorkingDirectory (Get-Location).Path
Write-Host ("Playtest process launched in {0:N1}s (game initialization is additional)." -f $watch.Elapsed.TotalSeconds)
