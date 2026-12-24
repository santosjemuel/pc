@echo off
setlocal
title Initialize Dedicated Scratch Disk (E:)

echo ================================================================================
echo                     DEDICATED SCRATCH DISK SETUP (E:)
echo ================================================================================
echo.
echo Target Drive  : E:\ (Samsung SSD 850 EVO 500GB SATA III)
echo Purpose       : Reformat legacy boot clone into high-speed Scratch/Cache drive.
echo New Label     : SCRATCH (E:)
echo.
echo ================================================================================

REM Check for Administrative privileges and auto-elevate if needed
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator privileges to format drive...
    powershell -NoProfile -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo.
REM Checks the drive's model and size, then asks for confirmation before formatting
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\setup_scratch_disk.ps1"
set "RESULT=%errorlevel%"

echo.
pause
exit /b %RESULT%
