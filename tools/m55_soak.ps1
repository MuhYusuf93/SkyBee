param(
  [Parameter(Mandatory)][ValidateSet('Baseline','Install','Schedule','Status','Pause','Collect')][string]$Action,
  [Parameter(Mandatory)][ValidatePattern('^[0-9]{12,20}$')][string]$RunId,
  [string]$DeviceId,
  [switch]$Smoke
)
$ErrorActionPreference='Stop'
$taskSdk=$env:ANDROID_HOME
if (!$taskSdk) { $taskSdk=Join-Path $env:LOCALAPPDATA 'Android/sdk' }
$taskAdb=Join-Path $taskSdk 'platform-tools/adb.exe'
$taskHostDevice=$env:SKYBEE_SOAK_HOST_DEVICE
$taskClientDevice=$env:SKYBEE_SOAK_CLIENT_DEVICE
$taskHostAddress=$env:SKYBEE_SOAK_HOST_ADDRESS
if ($taskHostDevice -notmatch '^[a-zA-Z0-9._:-]+$' -or
    $taskClientDevice -notmatch '^[a-zA-Z0-9._:-]+$' -or $taskHostDevice -eq $taskClientDevice) {
  throw 'Set distinct SKYBEE_SOAK_HOST_DEVICE and SKYBEE_SOAK_CLIENT_DEVICE serials.'
}
$taskRoot=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$taskEvidence=Join-Path $taskRoot "build/m55-soak-20261129/$RunId"
$taskPackage='com.example.kasir_app.integration'
$taskDevices=@($taskHostDevice,$taskClientDevice)
New-Item -ItemType Directory -Path $taskEvidence -Force | Out-Null
function Verify-Device([string]$serial) {
  $model=@{$taskHostDevice='24069PC21G';$taskClientDevice='RMX3231'}[$serial]
  if (!$model) { throw 'Device is outside the configured host/client pair' }
  if (((& $taskAdb -s $serial shell getprop ro.product.model) -join '').Trim() -ne $model -or $LASTEXITCODE -ne 0) { throw 'Device identity mismatch' }
}
function Read-Status([string]$serial) {
  $raw=(& $taskAdb -s $serial shell run-as $taskPackage cat files/m55_soak/status.json) -join ''
  if ($LASTEXITCODE -ne 0) { throw 'Fixture status unavailable' }
  return $raw | ConvertFrom-Json -AsHashtable
}
function Snapshot([string]$serial) {
  $hashes=[ordered]@{}
  foreach ($package in @('com.example.kasir_app','com.example.kasir_app.skybee',$taskPackage)) {
    $installed=@(& $taskAdb -s $serial shell pm list packages $package)
    if ($LASTEXITCODE -ne 0) { throw 'Cannot enumerate packages' }
    if ("package:$package" -notin $installed) { $hashes[$package]='ABSENT'; continue }
    $files=@(& $taskAdb -s $serial shell run-as $package find databases no_backup -type f -exec sha256sum '{}' '\;')
    if ($LASTEXITCODE -ne 0) { throw 'Cannot fingerprint sandbox' }
    foreach ($line in $files) {
      if ($line -notmatch '^([0-9a-f]{64})\s+(.+)$') { throw 'Invalid fingerprint' }
      $digest=$Matches[1]; $file=$Matches[2]
      if ($file -match '^(?:databases|no_backup)/androidx\.work\.workdb(?:-wal|-shm|-journal)?$' -or $file -match '^no_backup/(?:database|backup-work|printer-output)\.gate$') { continue }
      # Only this already-authorized synthetic campaign and its Warehouse
      # workspace may change. All other retained business files stay protected.
      if ($package -eq $taskPackage -and ($file -match '^databases/m5_acceptance_202611290155\.db(?:-wal|-shm|-journal)?$' -or $file -eq 'no_backup/secret-test-m51-202611290155-lan-warehouse-v1')) { continue }
      $hashes["$package/$file"]=$digest
    }
  }
  return $hashes
}
if ($Action -eq 'Baseline') {
  if (!$DeviceId) { throw 'Explicit device required' }
  Verify-Device $DeviceId
  if (Test-Path "$taskEvidence/$DeviceId-before.json") { throw 'Do not overwrite a baseline' }
  Snapshot $DeviceId | ConvertTo-Json | Set-Content "$taskEvidence/$DeviceId-before.json"
  Write-Output "Baseline recorded for $DeviceId"
  exit
}
if ($Action -eq 'Install') {
  $apk=Join-Path $taskRoot 'build/m55-soak-20261129/driver-v18.apk'
  $aapt=Join-Path $taskSdk 'build-tools/36.0.0/aapt2.exe'
  $identity=@(& $aapt dump badging $apk)
  if ($LASTEXITCODE -ne 0 -or $identity[0] -notmatch "^package: name='com.example.kasir_app.integration' versionCode='18'") { throw 'Isolated driver APK required' }
  Get-FileHash -LiteralPath $apk -Algorithm SHA256 | Select-Object Hash | ConvertTo-Json | Set-Content "$taskEvidence/apk.json"
  foreach ($serial in $taskDevices) {
    Verify-Device $serial
    if (!(Test-Path "$taskEvidence/$serial-before.json")) { throw 'Baseline required before install' }
    & $taskAdb -s $serial install -r --no-incremental $apk
    if ($LASTEXITCODE -ne 0) { throw 'In-place fixture install failed; no uninstall fallback' }
  }
  exit
}
if ($Action -eq 'Schedule') {
  if (!$taskHostAddress) { throw 'Set SKYBEE_SOAK_HOST_ADDRESS to the fixture host LAN address.' }
  foreach ($serial in $taskDevices) {
    Verify-Device $serial
    if (!(Test-Path "$taskEvidence/$serial-before.json")) { throw 'Protected baseline required before scheduling' }
    & $taskAdb -s $serial shell run-as $taskPackage test -f files/m55_soak/status.json
    if ($LASTEXITCODE -eq 0) {
      $previous=Read-Status $serial
      if ($previous.state -in @('running','ready') -or $previous.pendingOperation -or $previous.draftLines -gt 0) {
        throw 'Pause and reconcile the existing driver before scheduling another segment'
      }
    }
  }
  $start=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()+90000
  foreach ($serial in $taskDevices) {
    Verify-Device $serial
    $config=[ordered]@{runId=$RunId;role=$(if($serial -eq $taskHostDevice){'host'}else{'client'});address=$taskHostAddress;startMs=$start;durationSeconds=$(if($Smoke){90}else{28800});readSeconds=$(if($Smoke){5}else{15});receiptSeconds=$(if($Smoke){30}else{300});saleSeconds=$(if($Smoke){30}else{600});saleOffsetSeconds=$(if($Smoke){15}else{120})}
    $config | ConvertTo-Json | Set-Content "$taskEvidence/$serial-control.json"
    & $taskAdb -s $serial push "$taskEvidence/$serial-control.json" /data/local/tmp/m55-soak-control.json | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Cannot stage fixture control' }
    & $taskAdb -s $serial shell run-as $taskPackage mkdir -p files/m55_soak
    & $taskAdb -s $serial shell run-as $taskPackage cp /data/local/tmp/m55-soak-control.json files/m55_soak/control.json
    if ($LASTEXITCODE -ne 0) { throw 'Cannot install fixture control' }
    & $taskAdb -s $serial shell rm /data/local/tmp/m55-soak-control.json
    & $taskAdb -s $serial shell run-as $taskPackage rm -f files/m55_soak/pause.request
    & $taskAdb -s $serial shell am force-stop $taskPackage
    & $taskAdb -s $serial shell am start -n com.example.kasir_app.integration/com.example.kasir_app.IntegrationActivity | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Cannot launch isolated fixture' }
    Start-Sleep -Seconds 5
  }
  Write-Output "Scheduled start UTC $([DateTimeOffset]::FromUnixTimeMilliseconds($start).ToString('o'))"
  exit
}
if ($Action -eq 'Pause') {
  # Stop new client operations first; keep the host available for an in-flight
  # response before closing it. Unknown operations remain durable for review.
  foreach ($serial in @($taskClientDevice,$taskHostDevice)) {
    Verify-Device $serial
    & $taskAdb -s $serial shell run-as $taskPackage touch files/m55_soak/pause.request
    if ($LASTEXITCODE -ne 0) { throw 'Cannot request safe fixture pause' }
    for ($attempt=0;$attempt -lt 40;$attempt++) {
      $status=Read-Status $serial
      if ($status.runId -eq $RunId -and $status.state -in @('paused','completed','completed_with_transport_errors','failed','failed_pending','failed_audit')) { break }
      if ($attempt -eq 8) {
        & $taskAdb -s $serial shell am start -n com.example.kasir_app.integration/com.example.kasir_app.IntegrationActivity | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Cannot foreground existing driver for safe pause' }
      }
      Start-Sleep -Seconds 1
    }
    if ($status.runId -ne $RunId -or $status.state -notin @('paused','completed','completed_with_transport_errors','failed','failed_pending','failed_audit')) { throw 'Pause not acknowledged; do not claim stopped' }
    $status | ConvertTo-Json -Depth 8 | Set-Content "$taskEvidence/$serial-paused.json"
    Write-Output "$serial $($status.state), pending=$($status.pendingOperation)"
  }
  exit
}
foreach ($serial in $taskDevices) {
  Verify-Device $serial
  $status=Read-Status $serial
  $status | ConvertTo-Json -Depth 8 | Set-Content "$taskEvidence/$serial-status.json"
  if ($Action -eq 'Collect') {
    & $taskAdb -s $serial shell run-as $taskPackage cat files/m55_soak/events.jsonl | Set-Content "$taskEvidence/$serial-events.jsonl"
    $after=Snapshot $serial
    $after | ConvertTo-Json | Set-Content "$taskEvidence/$serial-after.json"
    $before=Get-Content "$taskEvidence/$serial-before.json" -Raw | ConvertFrom-Json -AsHashtable
    if (@($before.Keys | Where-Object {$before[$_] -ne $after[$_]}).Count -ne 0) { throw 'Protected files differ' }
    Write-Output "Protected MATCH $serial ($($before.Count) entries)"
  }
  Write-Output ($status | ConvertTo-Json -Depth 8 -Compress)
}
