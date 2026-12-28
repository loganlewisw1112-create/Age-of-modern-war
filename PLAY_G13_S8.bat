@echo off
:: =====================================================================
:: RTS: Age of Modern War - G13 slice 8 PRACTICE (surface strike group) Launcher
:: Runs the G13 dev source (the "game" folder beside this file) from Godot 4.7.2.
:: =====================================================================
setlocal enabledelayedexpansion

set "GODOT=C:\Users\logan\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
set "GAME_DIR=%~dp0game"

echo ================================================================
echo  RTS: Age of Modern War - G13 slice 8 PRACTICE (surface strike group)
echo ================================================================
echo.

:: Check Godot exists
if not exist "%GODOT%" (
    echo [!] Godot 4.7.2 was not found, so the game cannot start.
    echo     It should be at:
    echo     %GODOT%
    echo     To install it, open a Command Prompt and run:
    echo     winget install GodotEngine.GodotEngine --version 4.7.2
    goto :done
)

:: Check project exists
if not exist "%GAME_DIR%\project.godot" (
    echo [!] The G13 game folder was not found, so the game cannot start.
    echo     This file looks for a folder called "game" next to it:
    echo     %GAME_DIR%
    echo     Keep PLAY_G13_S8.bat in the same folder as the "game" folder.
    goto :done
)

echo [OK] Godot 4.7.2 found
echo [OK] G13 game folder found
echo.
:: A fresh download has no .godot folder, and without its class list no script compiles. The two small files the engine
:: needs are kept in game\tools\first_run: copy them in once. A full editor import is not needed, the art is read raw.
if not exist "%GAME_DIR%\.godot\global_script_class_cache.cfg" (
    if not exist "%GAME_DIR%\.godot" mkdir "%GAME_DIR%\.godot"
    copy /y "%GAME_DIR%\tools\first_run\*.cfg" "%GAME_DIR%\.godot" >nul
)
echo [Launching...]
echo    G13 slice 8 practice: you are Modern Human at Stage 10 with two Anvil dropships, a Juggernaut on the line and a drone fleet, against the Machine.
echo    Follow docs\g13\SLICE8_PLAY.md in the game folder. Keys:
echo      The key of every button stands on the button. Q and E on the map turn the camera.
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-map=proc_plains_m --autostart-options=strike13,practice13_s8,practice13_s8_base

goto :done

:done
endlocal
