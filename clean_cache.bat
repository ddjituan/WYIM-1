@echo off
setlocal

set "TARGET1=%LOCALAPPDATA%\laicaiIM"
set "TARGET2=%APPDATA%\com.qiyepinpaizuxun.chat"

if exist "%TARGET1%" (
    rd /s /q "%TARGET1%"
)

if exist "%TARGET2%" (
    rd /s /q "%TARGET2%"
)

endlocal
