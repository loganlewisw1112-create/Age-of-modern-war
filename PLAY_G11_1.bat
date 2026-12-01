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
    echo      B   = View Bunker (hover Human A bunker entrance on surface)
    echo      V   = Return to surface
    echo      Q/E = Rotate view 90 deg
    echo      G/C = Open angled / side cross-section
    echo      1/2 = Lift vehicle up/down
    echo      A/S/H = Attack-move / Stop / Hold
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-seed=42 --autostart-stages=8

goto :done

:done
endlocal
