@echo off
setlocal EnableExtensions

set "TARGET_LOCAL=%LOCALAPPDATA%\laicaiIM"
set "TARGET_ROAMING=%APPDATA%\laicaiIM"

if exist "%TARGET_LOCAL%" rd /s /q "%TARGET_LOCAL%" 2>nul
if exist "%TARGET_ROAMING%" rd /s /q "%TARGET_ROAMING%" 2>nul

endlocal
