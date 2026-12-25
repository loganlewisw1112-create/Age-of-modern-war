@echo off
:: =====================================================================
:: RTS: Age of Modern War - G13 slice 3 PRACTICE (the civilian bunker) Launcher
:: Runs the G13 dev source (the "game" folder beside this file) from Godot 4.7.2.
:: =====================================================================
setlocal enabledelayedexpansion

set "GODOT=C:\Users\logan\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
set "GAME_DIR=%~dp0game"

echo ================================================================
echo  RTS: Age of Modern War - G13 slice 3 PRACTICE (the civilian bunker)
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
    echo     Keep PLAY_G13_S3.bat in the same folder as the "game" folder.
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
set "SPEED="
if /i "%~1"=="fast" set "SPEED=--speed=8"
echo [Launching...]
echo    G13 slice 3 practice: you are Human A with a military bunker and a civilian bunker cut off for 30 days.
echo    Follow docs\g13\SLICE3_PLAY.md in the game folder. Keys:
echo      B = bunker screen, I = Residents page, O = civil floors, J = Network page, a floor card has Switch Off
echo    Start "PLAY_G13_S3.bat fast" to run at 8x speed (the 30 days take about 40 minutes at 3x).
echo.
cd /d "%GAME_DIR%"
start "" "%GODOT%" --path . -- --autostart --autostart-factions=human_a,machine --autostart-stages=10,10 --autostart-victory=endless --autostart-options=land,network13,practice13,practice13_s3,practice13_s3_cut,civil13 %SPEED%

goto :done

:done
endlocal
