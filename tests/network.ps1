# Start real, separate host and client processes on a temporary local port.
param([string]$Godot='godot')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$directory = Join-Path ([IO.Path]::GetTempPath()) ('bananawars-test-' + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $directory | Out-Null
Write-Host "Logs in $directory"
foreach ($suite in @('online','rejoin','rooms','eight_seats')) {
    $port = Get-Random -Minimum 28000 -Maximum 39500
    $roles = if ($suite -eq 'eight_seats') { 0..7 } else { 'host','client' }
    $processes = @()
    try {
        foreach ($role in $roles) {
            $arguments = @('--headless','--script',"res://tests/$suite.gd",'--',"$role","$port")
            $log = Join-Path $directory "$suite-$role"
            $processes += Start-Process -FilePath $Godot -WorkingDirectory $root -ArgumentList $arguments -RedirectStandardOutput "$log.out" -RedirectStandardError "$log.err" -WindowStyle Hidden -PassThru
            if ($processes.Count -eq 1) { Start-Sleep -Milliseconds 1300 }
        }
        foreach ($process in $processes) {
            if (!$process.WaitForExit(35000)) { throw "$suite timed out" }
            if ($process.ExitCode -ne 0) { throw "$suite exited with code $($process.ExitCode)" }
        }
        $checks = Get-Content "$directory/$suite-*.out"
        $issues = Get-Content "$directory/$suite-*.err"
        if (($issues -match 'ERROR|WARNING|FAIL') -or ($checks -match '^Failures 0').Count -ne $processes.Count) {
            throw "$suite has errors in $directory"
        }
        Write-Host "$suite passed $(($checks -match '^PASS ').Count) checks"
    } finally {
        foreach ($process in $processes) {
            if (!$process.HasExited) { Stop-Process -Id $process.Id }
        }
    }
}
