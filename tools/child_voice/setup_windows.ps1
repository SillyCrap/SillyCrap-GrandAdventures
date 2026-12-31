# Optional private, device-local speech pack for Stiffles & Larry.
# Run only if you choose to install these dependencies on your own machine.
[CmdletBinding()]
param(
    [string]$Destination = (Join-Path $env:APPDATA 'Godot\app_userdata\The Grand Adventures of Stiffles & Larry\child_voice'),
    [string]$ModelDirectory = '',
    [switch]$DownloadModels,
    [string]$PrivatePythonExe = '',
    [switch]$ConfigureOfflineFirewall,
    [string]$FfmpegPath = '',
    [switch]$SkipSmoke
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$VoiceHashes = @{
    'kokoro-v1.0.onnx' = '7d5df8ecf7d4b1878015a32686053fd0eebe2bc377234608764cc0ef3636a6c5';
    'voices-v1.0.bin' = 'bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d'
}
$OfficialBase = 'https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/'
if ([string]::IsNullOrWhiteSpace($Destination)) { throw 'Specify a nonempty local Destination.' }
$Destination = [IO.Path]::GetFullPath($Destination)
if ($Destination.StartsWith('\\')) { throw 'Use a local folder, not a network share.' }
if ($env:OS -ne 'Windows_NT') { throw 'This setup is for Windows.' }
foreach ($worker in @('worker.py','narrator_worker.py','local_voice_guard.py')) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $worker) -PathType Leaf)) { throw "Missing repository worker: $worker. Keep both workers beside this script." }
}
New-Item -ItemType Directory -Path $Destination -Force | Out-Null
foreach ($name in $VoiceHashes.Keys) {
    $target = Join-Path $Destination $name
    $verified = (Test-Path -LiteralPath $target -PathType Leaf) -and ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant() -eq $VoiceHashes[$name])
    if ($verified) { Write-Host "Already verified: $name"; continue }
    $part = $target + '.part'
    try {
        if ($ModelDirectory) {
            $source = Join-Path $ModelDirectory $name
            if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing local source model $source" }
            Copy-Item -LiteralPath $source -Destination $part -Force
        } elseif ($DownloadModels) {
            Write-Host "Downloading official Kokoro model asset $name"
            Invoke-WebRequest -UseBasicParsing -Uri ($OfficialBase + $name) -OutFile $part
        } else { throw "Required $name missing or incorrect. Supply -ModelDirectory or explicitly choose -DownloadModels." }
        $hash = (Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($hash -ne $VoiceHashes[$name]) { throw "SHA256 mismatch for $name. No unverified file will be installed." }
        Move-Item -LiteralPath $part -Destination $target -Force
    } finally { if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force } }
}
$privateRoot = [IO.Path]::GetFullPath((Join-Path $Destination 'private-python'))
if (-not $PrivatePythonExe) { $PrivatePythonExe = Join-Path $privateRoot 'python.exe' }
$PrivatePythonExe = [IO.Path]::GetFullPath($PrivatePythonExe)
$privatePrefix = $privateRoot.TrimEnd('\') + '\'
if (-not $PrivatePythonExe.StartsWith($privatePrefix,[StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $PrivatePythonExe -PathType Leaf)) {
    throw "Install a separate official Python 3.12 x64 runtime into $privateRoot (custom install path, no need to alter PATH). Only this dedicated private interpreter is eligible; normal/global Python will never be blocked."
}
& $PrivatePythonExe -c 'import sys,struct; assert sys.version_info[:2] == (3,12) and struct.calcsize("P") == 8, "Python 3.12 x64 required"'
if ($LASTEXITCODE -ne 0) { throw 'Private interpreter is not Python 3.12 x64.' }
$venv = Join-Path $Destination 'venv'
$python = Join-Path $venv 'Scripts\python.exe'
if (-not (Test-Path -LiteralPath $python -PathType Leaf)) {
    & $PrivatePythonExe -m venv $venv
    if ($LASTEXITCODE -ne 0) { throw 'Private Python venv setup failed.' }
}
$basePython = (& $python -c 'import sys; print(sys._base_executable)').Trim()
if ($LASTEXITCODE -ne 0 -or -not ([IO.Path]::GetFullPath($basePython)).StartsWith($privatePrefix,[StringComparison]::OrdinalIgnoreCase)) {
    throw 'Existing venv redirects to a shared Python. Use a new dedicated Destination, or manually replace only your old optional voice venv before trying again.'
}
# These are the pinned versions from the repository's validated local voice runtime.
# On an already configured offline pack, no pip connection is necessary.
& $python -c 'from importlib.metadata import version; assert all(version(n)==v for n,v in [("kokoro-onnx","0.6.1"),("onnxruntime","1.32.0"),("phonemizer","3.6.0"),("espeakng-loader","0.2.4"),("numpy","2.6.0"),("soundfile","0.14.0")])' 2>$null
if ($LASTEXITCODE -ne 0) {
    & $python -m pip install --disable-pip-version-check 'kokoro-onnx==0.6.1' 'onnxruntime==1.32.0' 'phonemizer==3.6.0' 'espeakng-loader==0.2.4' 'numpy==2.6.0' 'soundfile==0.14.0'
    if ($LASTEXITCODE -ne 0) { throw 'Voice runtime dependencies could not be installed. No game setting was changed. On an existing offline pack, create a new private setup folder for upgrades rather than removing its network block.' }
}
foreach ($worker in @('worker.py','narrator_worker.py','local_voice_guard.py')) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $worker) -Destination (Join-Path $Destination $worker) -Force }
if ($FfmpegPath) {
    if (-not (Test-Path -LiteralPath $FfmpegPath -PathType Leaf)) { throw 'FFmpeg executable not found.' }
    $ffmpeg = [IO.Path]::GetFullPath($FfmpegPath)
    if ($ffmpeg -ne (Join-Path $Destination 'ffmpeg.exe')) { Copy-Item -LiteralPath $ffmpeg -Destination (Join-Path $Destination 'ffmpeg.exe') -Force }
}
$bundledFfmpeg = Join-Path $Destination 'ffmpeg.exe'
if (Test-Path -LiteralPath $bundledFfmpeg -PathType Leaf) { $ffmpeg = $bundledFfmpeg }
else { $ffmpeg = (Get-Command 'ffmpeg.exe' -ErrorAction Stop).Source }
& $ffmpeg -version | Select-Object -First 1
if ($LASTEXITCODE -ne 0) { throw 'FFmpeg not operational. Supply an official standalone FFmpeg executable or install it in PATH and restart the game.' }
# The only firewall changes are explicit user-run rules for BOTH actual
# binaries of the dedicated private interpreter, never global Python.
$rulePrograms = @([IO.Path]::GetFullPath($python); [IO.Path]::GetFullPath($basePython)) | Select-Object -Unique
if ($ConfigureOfflineFirewall) {
    foreach ($program in $rulePrograms) {
        if (-not ($program.StartsWith($privatePrefix,[StringComparison]::OrdinalIgnoreCase) -or $program.StartsWith(([IO.Path]::GetFullPath($venv).TrimEnd('\')+'\'),[StringComparison]::OrdinalIgnoreCase))) { throw 'A firewall rule would affect non-private Python; refused.' }
        $display = 'SillyCrap local speech offline - ' + $program
        $existing = @(Get-NetFirewallRule -DisplayName $display -ErrorAction SilentlyContinue)
        if ($existing.Count -eq 0) {
            New-NetFirewallRule -DisplayName $display -Direction Outbound -Action Block -Program $program -Profile Any -Enabled True | Out-Null
        }
        Write-Host "Private voice process outbound block: $program"
    }
}
# Verify via the same runtime guard, before importing any speech dependency.
& $python -c 'import sys; sys.path.insert(0, sys.argv[1]); import local_voice_guard; local_voice_guard.enforce()' $Destination
if ($LASTEXITCODE -ne 0) { throw 'Offline firewall verification failed. For the dedicated private Python only, rerun as Administrator with explicit -ConfigureOfflineFirewall. Without verified isolation the game uses prerecorded/text fallback.' }
if (-not $SkipSmoke) {
    $model = Join-Path $Destination 'kokoro-v1.0.onnx'
    $voices = Join-Path $Destination 'voices-v1.0.bin'
    foreach ($form in @('daughter','son','narrator')) {
        $workerName = if ($form -eq 'narrator') { 'narrator_worker.py' } else { 'worker.py' }
        $worker = Join-Path $Destination $workerName
        $request = @{serial=1;form=$form;text='Well, this is a local voice test.'} | ConvertTo-Json -Compress
        $lines = $request | & $python $worker $model $voices
        if ($LASTEXITCODE -ne 0) { throw "Local $form worker failed to start." }
        $messages = @($lines | ForEach-Object { $_ | ConvertFrom-Json })
        $hello = @($messages | Where-Object { $_.PSObject.Properties['status'] -and $_.status -eq 'ready' })
        $reply = @($messages | Where-Object { $_.PSObject.Properties['serial'] -and $_.serial -eq 1 })
        if ($hello.Count -ne 1 -or $reply.Count -ne 1 -or $reply[0].problem -ne '') { throw "Local $form smoke test failed." }
        $bytes = [Convert]::FromBase64String($reply[0].wav)
        if ($bytes.Length -lt 44 -or [Text.Encoding]::ASCII.GetString($bytes,0,4) -ne 'RIFF') { throw "Local $form returned invalid WAV." }
        Write-Host "PASS local $form speech (in-memory WAV, no audio or transcript file)."
    }
}
Write-Host "Voice pack ready at $Destination"
Write-Host 'Restart the game. Configure local conversation AI separately with your trusted existing device-local model. This script does not install or start an AI chat server.'
