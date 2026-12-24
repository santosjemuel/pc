@echo off
setlocal

REM Use JAVA_HOME when it points to a JDK; otherwise look in common install folders
if defined JAVA_HOME if not exist "%JAVA_HOME%\bin\javac.exe" set "JAVA_HOME="
if not defined JAVA_HOME for /d %%D in ("%ProgramFiles%\Java\jdk-*" "%ProgramFiles%\Eclipse Adoptium\jdk-*" "%ProgramFiles%\Microsoft\jdk-*") do if exist "%%~D\bin\javac.exe" set "JAVA_HOME=%%~D"
if not defined JAVA_HOME for /d %%D in ("%ProgramFiles%\Java\jdk1.*") do if exist "%%~D\bin\javac.exe" set "JAVA_HOME=%%~D"
if defined JAVA_HOME set "PATH=%JAVA_HOME%\bin;%PATH%"

where javac >nul 2>&1
if errorlevel 1 (
    echo No JDK found. Install JDK 8 or newer, or set JAVA_HOME to its folder.
    exit /b 1
)

REM Download Maven on first use; fall back to a system-wide Maven if that fails
set "MVN=%~dp0tools\apache-maven-3.9.9\bin\mvn.cmd"
if not exist "%MVN%" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\get_maven.ps1"
if exist "%MVN%" (
    call "%MVN%" %*
) else (
    call mvn %*
)
exit /b %errorlevel%
