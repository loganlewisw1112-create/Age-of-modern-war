@echo off
:: =====================================================================
:: RTS: Age of Modern War — G11.1 UNDERSTRIKE Full-Screen RTS Launcher
:: Runs the G11.1 dev source from Godot 4.7.2 (no compiled exe yet).
:: =====================================================================
setlocal enabledelayedexpansion

set "GODOT=C:\Users\logan\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
set "GAME_DIR=C:\Users\logan\Downloads\Age of Modern War\G11.1_Dev\g11_baseline\game"

echo ================================================================
echo  RTS: Age of Modern War — G11.1 UNDERSTRIKE Dev Build
echo ================================================================
echo.

:: Check Godot exists
if not exist "%GODOT%" (
    echo [!] Godot 4.7.2 not found at:
    echo    %GODOT%
    echo    Install: winget install GodotEngine.GodotEngine --version 4.7.2
    goto :done
)

:: Check project exists
if not exist "%GAME_DIR%\project.godot" (
    echo [!] G11.1 project not found at:
    echo    %GAME_DIR%
    goto :done
)

echo [OK] Godot 4.7.2 found
echo [OK] G11.1 project found
echo.
echo [Launching...]
echo    Controls:
echo      B or BUNKER button = open the bunker command screen (B again / V / Esc = surface)
echo      PgUp / PgDn / mouse wheel = change floor; click a floor in the floor stack
echo      Click / drag = select bunker units; right-click lift or stairs = send them up
echo      Command card = build modules, lift, deploy, train, survey, dig
echo      Space = jump to the floor of the latest bunker alert
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-seed=42 --autostart-stages=8 --understrike-practice

goto :done

:done
endlocal
