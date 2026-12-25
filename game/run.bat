@echo off
rem Launch RTS: Age of Modern War (G0+G1 slice). A fresh download gets its class list once.
cd /d "%~dp0"
if "%GODOT%"=="" set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
if not exist ".godot\global_script_class_cache.cfg" (
  if not exist ".godot" mkdir ".godot"
  copy /y "tools\first_run\*.cfg" ".godot" >nul
)
start "" "%GODOT%" --path . -- %*
