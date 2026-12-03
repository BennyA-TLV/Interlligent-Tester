@echo off
setlocal
rem Preview only: no settings are changed in this version.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0InterlligentTester_Restore.ps1" %*
exit /b %errorlevel%
