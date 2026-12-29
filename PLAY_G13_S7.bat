@echo off
:: =====================================================================
:: RTS: Age of Modern War - G13 slice 7 PRACTICE (your own designs, refits, blueprints, companies) Launcher
:: Runs the G13 dev source (the "game" folder beside this file) from Godot 4.7.2.
:: =====================================================================
setlocal enabledelayedexpansion

set "GODOT=C:\Users\logan\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
set "GAME_DIR=%~dp0game"

echo ================================================================
echo  RTS: Age of Modern War - G13 slice 7 PRACTICE (your own designs, refits, blueprints, companies)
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
    echo     Keep PLAY_G13_S7.bat in the same folder as the "game" folder.
    goto :done
)

echo [OK] Godot 4.7.2 found
echo [OK] G13 game folder found
echo.
echo [Launching...]
echo    G13 slice 7 practice: you are Human A at Stage 10 with three bunkers, a company and a crew, and a Machine opponent.
echo    Follow docs\g13\SLICE7_PLAY.md in the game folder. Keys:
echo      B = bunker screen, Shift+Q = Designs, Shift+I = Refits, Shift+B = Use Blueprint, Shift+V = Copy Blueprint
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-options=network13,practice13,rail13,design13,practice13_s7

goto :done

:done
endlocal
