param([Parameter(Mandatory)][ValidatePattern('^[0-9]{12,20}$')][string]$RunId)
$ErrorActionPreference='Stop'
$taskRepo=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$taskRun=Join-Path $taskRepo "build/m55-soak-20261129/$RunId"
$taskIteration=0
$taskUnavailable=0
while ($true) {
  try {
    $lines=@(& "$taskRepo/tools/m55_soak.ps1" -Action Status -RunId $RunId)
    $rows=@($lines | Where-Object {$_ -match '^\{'} | ForEach-Object {$_ | ConvertFrom-Json -AsHashtable})
    if ($rows.Count -ne 2 -or @($rows | Where-Object {$_.runId -ne $RunId}).Count -gt 0) { throw 'Current driver checkpoint not ready' }
    $taskUnavailable=0
    $now=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    @{atMs=$now;devices=$rows} | ConvertTo-Json -Depth 8 -Compress | Add-Content "$taskRun/observations.jsonl"
    $summary=@{atMs=$now;host=$rows[0].state;sales=$rows[0].sales;client=$rows[1].state;reads=$rows[1].reads;receipts=$rows[1].receipts;errors=$rows[1].transportErrors;maxReadGapMs=$rows[1].maxReadGapMs}
    $summary | ConvertTo-Json -Compress | Set-Content "$taskRun/observation-latest.json"
    $failed=@($rows | Where-Object {$_.state -match '^failed' -or ($_.state -eq 'running' -and $now-$_.updatedAtMs -gt 90000)})
    if ($failed.Count -gt 0 -or @($rows | Where-Object {$_.state -eq 'paused'}).Count -gt 0) {
      & "$taskRepo/tools/m55_soak.ps1" -Action Pause -RunId $RunId
      Write-Output ('STOPPED '+($summary | ConvertTo-Json -Compress))
      break
    }
    if (@($rows | Where-Object {$_.state -notlike 'completed*'}).Count -eq 0) {
      Write-Output ('FINISHED '+($summary | ConvertTo-Json -Compress))
      break
    }
    if ($taskIteration % 4 -eq 0) { Write-Output ($summary | ConvertTo-Json -Compress) }
    $taskIteration++
  } catch {
    @{atMs=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds();observer='unavailable'} | ConvertTo-Json -Compress | Add-Content "$taskRun/observer-errors.jsonl"
    $taskUnavailable++
    Write-Output 'Observer unavailable; no device state or test success assumed.'
    if ($taskUnavailable -ge 3) {
      & "$taskRepo/tools/m55_soak.ps1" -Action Pause -RunId $RunId
      throw 'Observation unavailable repeatedly; safe pause requested, inspect terminal states'
    }
  }
  Start-Sleep -Seconds 15
}
