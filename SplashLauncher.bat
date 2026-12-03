@echo off
setlocal
title Splash Launcher
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0SplashLauncher.ps1"
if errorlevel 1 (
    echo.
    echo Splash Launcher could not start. Check the error above.
    pause
)
endlocal
