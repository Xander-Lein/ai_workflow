#Requires -Version 5.1
<#
  Pull (or clone) ai_workflow and merge .cursor into the user profile .cursor folder.
  Does not overwrite an existing hooks.json unless -OverwriteHooksJson.
#>
param(
    [switch]$OverwriteHooksJson
)

$ErrorActionPreference = "Stop"
 $stage = "initialization"
try {
 $Here = Split-Path -Parent $MyInvocation.MyCommand.Path
 $ConfigPath = Join-Path $Here "config.ps1"
 $stage = "loading configuration"
 if (-not (Test-Path $ConfigPath)) {
     throw "Missing $ConfigPath - copy from config.example and set AI_WORKFLOW_*."
 }
 . $ConfigPath

 if (-not $AI_WORKFLOW_CLONE_DIR) {
     $AI_WORKFLOW_CLONE_DIR = Join-Path $Here "repo"
 }

 $stage = "preparing .cursor directories"
 $UserCursor = Join-Path $env:USERPROFILE ".cursor"
 New-Item -ItemType Directory -Force -Path $UserCursor | Out-Null
 New-Item -ItemType Directory -Force -Path $AI_WORKFLOW_CLONE_DIR | Out-Null

 $stage = "updating workflow repository"
 if (Test-Path (Join-Path $AI_WORKFLOW_CLONE_DIR ".git")) {
     git -C $AI_WORKFLOW_CLONE_DIR fetch origin --prune
     git -C $AI_WORKFLOW_CLONE_DIR checkout $AI_WORKFLOW_BRANCH
     git -C $AI_WORKFLOW_CLONE_DIR pull --ff-only origin $AI_WORKFLOW_BRANCH
 } else {
     git clone --branch $AI_WORKFLOW_BRANCH $AI_WORKFLOW_REPO_URL $AI_WORKFLOW_CLONE_DIR
 }

 $SrcCursor = Join-Path $AI_WORKFLOW_CLONE_DIR ".cursor"
 if (-not (Test-Path $SrcCursor)) {
     throw "No .cursor in cloned repo: $SrcCursor"
 }

 $stage = "synchronizing .cursor"
 $robocopyArgs = @(
     $SrcCursor,
     $UserCursor,
     "/E",
     "/NFL", "/NDL", "/NJH", "/NJS", "/nc", "/ns", "/np"
 )
 if (-not $OverwriteHooksJson) {
     $robocopyArgs += "/XF", "hooks.json"
 }
 $null = & robocopy @robocopyArgs
 # robocopy exit 0-7 = success
 if ($LASTEXITCODE -ge 8) {
     throw "robocopy failed with exit $LASTEXITCODE"
 }

 $ExampleHooks = Join-Path $SrcCursor "hooks\hooks.json.example"
 $DestHooks = Join-Path $UserCursor "hooks.json"
 if (-not (Test-Path $DestHooks) -and (Test-Path $ExampleHooks)) {
     Copy-Item $ExampleHooks $DestHooks
 }
 if (Test-Path $DestHooks) {
     (Get-Content -Raw $DestHooks).Replace("%USERPROFILE%", $env:USERPROFILE) |
         Set-Content -Path $DestHooks -Encoding UTF8
 }

 # Command stubs duplicated skills in the slash menu. Drop leftovers from older syncs.
$retiredCommands = @(
    "do-analytics.md", "do-ask-questions.md", "do-branch-to-dev.md", "do-dev-to-prod.md",
    "do-development.md", "do-new-feature.md", "do-review.md", "do-system_design.md", "do-ux_ui.md"
)
$commandsDir = Join-Path $UserCursor "commands"
foreach ($name in $retiredCommands) {
    $path = Join-Path $commandsDir $name
    if (Test-Path $path) { Remove-Item $path -Force }
}

$retiredSkills = @(
    "do-tdd-loop", "do-documentation", "do-plan-and-specs", "do-roadmap", "do-branch-to-master",
    "do-security-review", "implement-spec", "interrogate", "orchestrate", "spec-plan", "tdd-loop",
    "do-ux_ui", "do-analytics", "do-system_design", "do-development"
)
$skillsDir = Join-Path $UserCursor "skills"
foreach ($name in $retiredSkills) {
    $path = Join-Path $skillsDir $name
    if (Test-Path $path) { Remove-Item $path -Recurse -Force }
}

 Write-Host "Synchronization successful: .cursor -> $UserCursor from $AI_WORKFLOW_CLONE_DIR"
 exit 0
}
catch {
    Write-Error "Synchronization failed during stage '$stage': $($_.Exception.Message)"
    exit 1
}