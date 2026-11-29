#Requires -Version 5.1
<#
  One-time setup: install this folder to the user's workflow_autoupdate folder,
  create config, run first sync, register daily Task Scheduler job.
#>
param(
    [string]$RepoUrl = "https://github.com/Xander-Lein/ai_workflow.git",
    [string]$Branch = "main"
)

$ErrorActionPreference = "Stop"
$stage = "initialization"
try {
    $Here = Split-Path -Parent $MyInvocation.MyCommand.Path
    $UserHome = $env:USERPROFILE
    $Target = Join-Path $UserHome "workflow_autoupdate"
    Write-Host "[1/4] Installing workflow_autoupdate to $Target"

    $stage = "copying installer files"
    if ([IO.Path]::GetFullPath($Here).TrimEnd('\') -ne [IO.Path]::GetFullPath($Target).TrimEnd('\')) {
        New-Item -ItemType Directory -Force -Path $Target | Out-Null
        Copy-Item -Path (Join-Path $Here "*") -Destination $Target -Recurse -Force
    }

    $stage = "creating configuration"
    $ConfigPath = Join-Path $Target "config.ps1"
    if (-not (Test-Path $ConfigPath)) {
        @"
`$AI_WORKFLOW_REPO_URL = '$RepoUrl'
`$AI_WORKFLOW_BRANCH = '$Branch'
`$AI_WORKFLOW_CLONE_DIR = Join-Path `$PSScriptRoot 'repo'
"@ | Set-Content -Path $ConfigPath -Encoding UTF8
    }
    Write-Host "      Configuration: $ConfigPath"

    $stage = "running initial synchronization"
    Write-Host "[2/4] Synchronizing .cursor"
    & (Join-Path $Target "sync.ps1")
    if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) { throw "sync.ps1 exited with code $LASTEXITCODE" }

    $stage = "registering Task Scheduler task"
    $TaskName = "AIWorkflowCursorSync"
    $SyncScript = Join-Path $Target "sync.ps1"
    $Action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$SyncScript`""
    $Trigger = New-ScheduledTaskTrigger -Daily -At 6:00AM
    Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Force | Out-Null
    Write-Host "[3/4] Task Scheduler: '$TaskName' (daily 06:00)"
    Write-Host "[4/4] Installation successful. Manual sync: $SyncScript"
}
catch {
    Write-Error "Installation failed during stage '$stage': $($_.Exception.Message)"
    exit 1
}