@echo off
:: =====================================================================
:: RTS: Age of Modern War - G13 slice 9 PRACTICE (maglev trains, shared power) Launcher
:: Runs the G13 dev source (the "game" folder beside this file) from Godot 4.7.2.
:: =====================================================================
setlocal enabledelayedexpansion

set "GODOT=C:\Users\logan\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
set "GAME_DIR=%~dp0game"

echo ================================================================
echo  RTS: Age of Modern War - G13 slice 9 PRACTICE (maglev trains, shared power)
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
    echo     Keep PLAY_G13_S9.bat in the same folder as the "game" folder.
    goto :done
)

echo [OK] Godot 4.7.2 found
echo [OK] G13 game folder found
echo.
echo [Launching...]
echo    G13 slice 9 practice: you are Human A at Stage 10 with ten bunkers, nine maglev terminals and a Machine opponent that holds its base.
echo    Follow docs\g13\SLICE9_PLAY.md in the game folder. Keys:
echo      B = bunker screen, Shift+V = Maglev page of the bunker you look at
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-map=proc_desert_m --autostart-victory=endless --autostart-options=network13,practice13,civil13,rail13,airwing13,strike13,practice13_s8,maglev13,grid13,practice13_s9

goto :done

:done
endlocal
