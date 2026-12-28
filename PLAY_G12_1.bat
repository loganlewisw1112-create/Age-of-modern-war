@echo off
:: =====================================================================
:: RTS: Age of Modern War — G12 TUNNEL FLEET Practice Launcher
:: Runs the G12 dev source from Godot 4.7.2 (no compiled exe yet).
:: =====================================================================
setlocal enabledelayedexpansion

set "GODOT=C:\Users\logan\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
set "GAME_DIR=%~dp0game"

echo ================================================================
echo  RTS: Age of Modern War — G12 TUNNEL FLEET Practice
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
echo    Controls:
echo      B or BUNKER button = open the bunker command screen (B again / V / Esc = surface)
echo      PgUp / PgDn / mouse wheel = change floor; click a floor in the floor stack
echo      Click / drag = select bunker units (selection stays when you change floor)
echo      Right-click floor = move there, from any floor; A = attack-move, S = stop, H = hold
echo      Right-click lift or stairs = send the selection to the surface
echo      Command card = modules, rear stairway, Lockdown (K), Prioritize Lift, train, dig
echo      G = Dig Plans: pick Corridor, a wing or Stairway Down, then drag or click in the rock behind a back wall
echo      After a raid collapses the stairs: Reopen Stairs or Dig Bypass on the command card
echo      Space = jump to the floor of the latest bunker alert
echo.
echo    G12 Tunnel Fleet:
echo      You start at Stage 10 with resources for every borer.
echo      In the bunker, N = Borers: all twelve are built in the B1 workshop (one free bay; Leviathan needs two)
echo      B3 has a Delver and a Phantom parked. Dig a corridor there (G) to see the Delver at the rock face
echo      Bore Exit: Pick Site (B3) = click the ground near the bunker; watch the Phantom climb out on the surface
echo      East of the bunker: one of every Counter-Ghost building and unit, to look over the redrawn art
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-seed=42 --autostart-stages=8 --tunnel-fleet

goto :done

:done
endlocal
