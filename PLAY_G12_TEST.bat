@echo off
:: =====================================================================
:: RTS: Age of Modern War — G12 FULL TEST (unlimited resources) Launcher
:: Runs the G12 dev source from Godot 4.7.2 (no compiled exe yet).
:: =====================================================================
setlocal enabledelayedexpansion

set "GODOT=C:\Users\logan\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
set "GAME_DIR=%~dp0game"

echo ================================================================
echo  RTS: Age of Modern War — G12 FULL TEST (unlimited resources)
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
:: A fresh download has no .godot folder, and without its class list no script compiles. The two small files the engine
:: needs are kept in game\tools\first_run: copy them in once. A full editor import is not needed, the art is read raw.
if not exist "%GAME_DIR%\.godot\global_script_class_cache.cfg" (
    if not exist "%GAME_DIR%\.godot" mkdir "%GAME_DIR%\.godot"
    copy /y "%GAME_DIR%\tools\first_run\*.cfg" "%GAME_DIR%\.godot" >nul
)
echo [Launching...]
echo    G12 full test: you are Human A at Stage 10 with unlimited resources.
echo    Every G12 option is on: depth, land use (timber, farms, food, hunting), tactical AI,
echo    languages, ecology. Beside the base: every G12 Human A unit and building only (Counter-Ghost corps, catalog units, timber, farms).
echo      B = bunker screen, N = Borers (in the bunker), G = Dig Plans
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-seed=42 --autostart-stages=10,10 --tunnel-fleet --show-own --autostart-unlimited --autostart-options=depth,land,tactical_ai,languages,ecology

goto :done

:done
endlocal
