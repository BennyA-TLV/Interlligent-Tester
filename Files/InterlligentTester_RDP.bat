@echo off
setlocal
if not exist "C:\Windows\Temp\nircmd.exe" exit /b 10
if not exist "D:\Users\InterlligentTester\InterlligentTester_RDP.bat" exit /b 11
whoami
 echo RDP PREPARATION SUCCESS
exit /b 0
