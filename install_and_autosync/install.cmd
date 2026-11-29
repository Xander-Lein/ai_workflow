@echo off
setlocal
title AI Workflow - install

echo Starting AI Workflow installation...
echo.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"

echo.
if "%EXIT_CODE%"=="0" (
    echo Installation completed successfully.
) else (
    echo Installation failed with exit code %EXIT_CODE%.
)
echo.
pause
exit /b %EXIT_CODE%
