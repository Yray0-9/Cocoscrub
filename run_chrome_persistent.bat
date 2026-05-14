@echo off
REM Run Flutter in Chrome with a persistent user data directory
pushd %~dp0
set PROFILE_DIR=%~dp0.chrome-profile
if not exist "%PROFILE_DIR%" mkdir "%PROFILE_DIR%"
where flutter >nul 2>&1
if errorlevel 1 (
  echo Flutter not found in PATH. Please add Flutter to PATH or run from VS Code.
  pause
  exit /b 1
)
flutter run -d chrome --web-hostname 127.0.0.1 --web-port 8080 --web-browser-flag=--user-data-dir="%PROFILE_DIR%"
popd
