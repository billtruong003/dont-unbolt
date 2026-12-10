param(
    [ValidateSet("parse", "test", "smoke")]
    [string]$Mode = "parse",
    [string]$TestScript = "",
    [switch]$Live,
    [int]$TimeoutSec = 60
)

$ErrorActionPreference = "Stop"
$ProjectDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$GrRun = "D:\Project\godot-remaster\remaster\tools\gr-run.ps1"
$LogDir = Join-Path $env:TEMP ("toadoam_" + $Mode + "_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Force $LogDir | Out-Null

$gdArgs = @("--path", $ProjectDir)
if ($Mode -eq "parse") {
    $gdArgs += @("--headless", "--editor", "--quit")
} elseif ($Mode -eq "test") {
    if (-not $TestScript) { throw "btd_check: -TestScript required for test mode" }
    if (-not $Live) { $gdArgs += "--headless" }
    $gdArgs += @("--script", $TestScript)
} elseif ($Mode -eq "smoke") {
    $gdArgs += @("--quit-after", "90")
}

$runArgs = @("-NoProfile", "-File", $GrRun, "-Slot", "toadoam-check", "-LogDir", $LogDir, "-TimeoutSeconds", $TimeoutSec, "--") + $gdArgs
& powershell @runArgs
$exitCode = $LASTEXITCODE

$outLog = Join-Path $LogDir "run.out.log"
$errLog = Join-Path $LogDir "run.err.log"
$outText = if (Test-Path $outLog) { Get-Content $outLog -Raw -ErrorAction SilentlyContinue } else { "" }
$errText = if (Test-Path $errLog) { Get-Content $errLog -Raw -ErrorAction SilentlyContinue } else { "" }

if ($outText) { Write-Host $outText }
if ($errText) { Write-Host $errText }

$combined = "$outText`n$errText"
$hasError = $combined -match "(?m)(^|\s)(ERROR:|SCRIPT ERROR:|Parse Error|Shader compilation failed|ObjectDB instances leaked|RID allocations.*leaked)"

Remove-Item -Recurse -Force $LogDir -ErrorAction SilentlyContinue

if ($exitCode -ne 0) {
    Write-Error "btd_check ($Mode) failed with exit code $exitCode"
    exit $exitCode
}
if ($hasError) {
    Write-Error "btd_check ($Mode) detected engine/script/shader errors in output!"
    exit 1
}

if ($Mode -eq "smoke") {
    Write-Host "SMOKE_PASS"
}
exit 0
