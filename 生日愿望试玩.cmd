@echo off
cd /d "%~dp0"
set "engine=D:\Godot\Godot_v4.6.2-stable_win64.exe"
if not exist "%engine%" set "engine=godot"
start "" "%engine%" --path . --maximized res://assessment/scenes/Town.tscn -- --town-demo --birthday-direct

