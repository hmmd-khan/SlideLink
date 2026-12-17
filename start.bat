@echo off
setlocal
title SlideLink Helper

rem Always work from the folder this file is in, so it runs from any location or drive.
cd /d "%~dp0"

if not exist "helper\slidelink_helper.py" (
  echo.
  echo Cannot find helper\slidelink_helper.py
  echo Unzip the WHOLE SlideLink folder first, then run start.bat from inside it.
  goto :fail
)

rem ---- 1. Find Python -------------------------------------------------------
set "PY="
where py >nul 2>nul
if not errorlevel 1 (
  py -3 --version >nul 2>nul
  if not errorlevel 1 set "PY=py -3"
)
if not defined PY (
  where python >nul 2>nul
  if not errorlevel 1 (
    python --version >nul 2>nul
    if not errorlevel 1 set "PY=python"
  )
)
if not defined PY (
  echo.
  echo Python 3 is not installed.
  echo Install it from https://www.python.org/downloads/
  echo During setup, tick "Add python.exe to PATH". Then run start.bat again.
  goto :fail
)

rem ---- 2. Install the requirements if they are missing ----------------------
%PY% -c "import pyautogui" >nul 2>nul
if errorlevel 1 (
  echo Installing required packages, this happens only once...
  %PY% -m pip install --disable-pip-version-check -r "helper\requirements.txt"
  if errorlevel 1 (
    echo.
    echo Could not install the required packages. Check your internet connection.
    goto :fail
  )
  %PY% -c "import pyautogui" >nul 2>nul
  if errorlevel 1 (
    echo.
    echo The packages were installed but cannot be loaded. Try closing this window and running start.bat again.
    goto :fail
  )
)

rem ---- 3. Run the helper (server address is read from slidelink.config.json) -
echo.
%PY% "helper\slidelink_helper.py"
echo.
echo The helper has stopped.
pause
exit /b 0

:fail
echo.
pause
exit /b 1
