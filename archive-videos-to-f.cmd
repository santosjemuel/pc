@echo off
setlocal
title Archive Inactive Videos from J: to 18TB F: Drive

echo ================================================================================
echo               ARCHIVE INACTIVE VIDEOS UTILITY (J:\ -^> F:\)
echo ================================================================================
echo.
echo Source Drive      : J:\Videos (Samsung 870 EVO 4TB SSD)
echo Destination Drive : F:\Videos\Archive (WD My Book 18TB External HDD)
echo.
echo Purpose:
echo   Transfers completed footage to F:
echo   using multi-threaded Robocopy with file-by-file verification.
echo   Originals are deleted only if you confirm and every file's SHA-256 matches.
echo.
echo Preserved on J: (Untouched):
echo   - (folder name removed)
echo   - (folder name removed)
echo   - (folder name removed)
echo.
echo ================================================================================
echo.
pause

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\archive_videos.ps1"
set "RESULT=%errorlevel%"

echo.
pause
exit /b %RESULT%
