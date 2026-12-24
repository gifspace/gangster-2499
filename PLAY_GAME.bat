@echo off
title 2499 Gangster - Game Launcher
cd /d "%~dp0"

echo ==================================================
echo   2499 Gangster (Godot 4.8) - Launcher
echo ==================================================
echo   [1] Play now in Godot window (540x960 portrait)
echo   [2] Export Web PWA + open in browser (localhost:8080)
echo   [3] Open existing Web build in browser (localhost:8080)
echo   [4] Run Day 7 Headless QA Test
echo ==================================================
set /p CHOICE="Choose option (1-4) [default 1]: "
if "%CHOICE%"=="" set CHOICE=1

if "%CHOICE%"=="1" goto PLAY_GODOT
if "%CHOICE%"=="2" goto EXPORT_AND_WEB
if "%CHOICE%"=="3" goto PLAY_WEB
if "%CHOICE%"=="4" goto RUN_QA
exit /b 0

:PLAY_GODOT
echo Launching 2499 Gangster...
start "" godot --path "%~dp0."
exit /b 0

:EXPORT_AND_WEB
if not exist "build\web" mkdir "build\web"
echo Exporting Single-Threaded Web PWA...
godot_console --headless --path "%~dp0." --export-release "Web" build/web/index.html
if errorlevel 1 (
    echo.
    echo [ERROR] Export failed! Install "Web Single-Threaded" template 4.8.stable in Godot Editor.
    pause
    exit /b 1
)
goto PLAY_WEB

:PLAY_WEB
python "%~dp0tools\serve_web.py"
pause
exit /b 0

:RUN_QA
godot_console --headless --path "%~dp0." --script res://tools/test_day7_headless.gd
pause
exit /b 0
