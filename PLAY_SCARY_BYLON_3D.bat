@echo off
title SCARY BYLON 3D - Godot 4.7.2
cd /d "%~dp0"
set "GODOT_EXE=C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if not exist "%GODOT_EXE%" (
    echo [ERROR] Godot Engine not found at: %GODOT_EXE%
    pause
    exit /b 1
)
"%GODOT_EXE%" --path .
