@echo off
rem Mimic: Night Shift - updater helper (Windows / Proton).
rem Copied next to the game by the in-game updater, then run detached.
rem It waits for the game process to exit (a running .exe is locked),
rem swaps in the staged files, and puts the old files back on failure.
setlocal
set "DIR=%~dp0"
set "STAGE=%DIR%.mns-update-staging\"
set "BACKUP=%DIR%.mns-update-backup\"
set "LOG=%DIR%.mns-update.log"
set "PID=%~1"

echo update start pid=%PID% dir=%DIR%>>"%LOG%"

rem Wait for the old game to fully exit (max ~30 minutes).
set /a TRIES=0
:waitloop
tasklist /FI "PID eq %PID%" 2>nul | find " %PID%" >nul
if errorlevel 1 goto waited
set /a TRIES+=1
if %TRIES% GTR 1800 goto timeout
ping -n 2 127.0.0.1 >nul
goto waitloop
:timeout
echo timed out waiting for pid %PID%; aborting, old version kept>>"%LOG%"
exit /b 1
:waited

if not exist "%BACKUP%" mkdir "%BACKUP%" >>"%LOG%" 2>&1

set FAIL=0
for %%F in ("%STAGE%*") do (
  if exist "%DIR%%%~nxF" move /Y "%DIR%%%~nxF" "%BACKUP%%%~nxF" >>"%LOG%" 2>&1 || set FAIL=1
  move /Y "%%F" "%DIR%%%~nxF" >>"%LOG%" 2>&1 || set FAIL=1
)

if "%FAIL%"=="1" goto rollback
rmdir /S /Q "%STAGE%" >>"%LOG%" 2>&1
rmdir /S /Q "%BACKUP%" >>"%LOG%" 2>&1
echo update ok>>"%LOG%"
del "%~f0" >>"%LOG%" 2>&1
exit /b 0

:rollback
echo swap failed, rolling back>>"%LOG%"
for %%F in ("%BACKUP%*") do move /Y "%%F" "%DIR%%%~nxF" >>"%LOG%" 2>&1
echo rollback done, old version restored>>"%LOG%"
exit /b 1
