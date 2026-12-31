@echo off
setlocal
set "APPDATA=%TEMP%\MindStoreInvitationPreview"
if not exist "%APPDATA%" mkdir "%APPDATA%"
cd /d "%~dp0"
set "engine=D:\Godot\Godot_v4.6.2-stable_win64.exe"
if not exist "%engine%" set "engine=godot"
start "" "%engine%" --path . --maximized --script res://assessment/tests/invitation.gd -- --town-demo --preview
