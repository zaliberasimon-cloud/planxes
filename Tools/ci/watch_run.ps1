# Wartet auf den CI-Lauf zum aktuellen Commit und gibt Ergebnis + Fehlerzeilen kompakt aus.
param([string]$Commit = (git rev-parse HEAD))
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
$id = $null
for ($i = 0; $i -lt 30 -and -not $id; $i++) {
    $id = (gh run list --commit $Commit --limit 1 --json databaseId | ConvertFrom-Json | Select-Object -First 1).databaseId
    if (-not $id) { Start-Sleep 5 }
}
"RUN $id"
do {
    Start-Sleep 30
    $run = gh run view $id --json status,conclusion | ConvertFrom-Json
} while ($run.status -ne 'completed')
"RESULT $($run.conclusion)"
if ($run.conclusion -ne 'success') {
    (gh run view $id --json jobs | ConvertFrom-Json).jobs[0].steps |
        Where-Object { $_.conclusion -eq 'failure' } | ForEach-Object { "FAILED STEP: $($_.name)" }
    gh run view $id --log-failed 2>&1 |
        Select-String -Pattern 'error:|: error|Failing tests|failed \(|Expectation failed|spec failed|issue recorded' |
        Select-Object -First 80 |
        ForEach-Object { ($_.Line -replace '^.*?Z ', '') }
}
