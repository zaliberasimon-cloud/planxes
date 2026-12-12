# Wartet auf den neuesten CI-Lauf und gibt Ergebnis + Fehlerzeilen kompakt aus.
param([string]$Commit = (git rev-parse HEAD))
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
$id = $null
for ($i = 0; $i -lt 30 -and -not $id; $i++) {
    $id = gh run list --commit $Commit --limit 1 --json databaseId --jq '.[0].databaseId'
    if (-not $id) { Start-Sleep 5 }
}
"RUN $id"
gh run watch $id --interval 30 *> $null
$conclusion = gh run view $id --json conclusion --jq .conclusion
"RESULT $conclusion"
if ($conclusion -ne 'success') {
    gh run view $id --log-failed 2>&1 |
        Select-String -Pattern 'error:|: error|failed|Failing tests|Test Case .* failed|XCTAssert|Expectation failed|spec failed|warning: .*Sendable' |
        Select-Object -First 80 |
        ForEach-Object { ($_.Line -replace '^.*?Z ', '') }
}
