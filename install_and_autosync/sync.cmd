@echo off
setlocal
title AI Workflow - sync

echo Starting AI Workflow synchronization...
echo.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0sync.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"

echo.
if "%EXIT_CODE%"=="0" (
    echo Synchronization completed successfully.
) else (
    echo Synchronization failed with exit code %EXIT_CODE%.
)
echo.
pause
exit /b %EXIT_CODE%
