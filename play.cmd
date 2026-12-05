@echo off
rem Launch Heritage & Havoc. Set GODOT_DIR to override the Godot install folder.
if "%GODOT_DIR%"=="" set "GODOT_DIR=D:\ai_code\godot\4.7.2"
set "GAME=%~dp0game"
echo Importing assets (first start can take a minute)...
"%GODOT_DIR%\Godot_v4.7.2-stable_win64_console.exe" --headless --path "%GAME%" --import >nul 2>&1
start "" "%GODOT_DIR%\Godot_v4.7.2-stable_win64.exe" --path "%GAME%"
