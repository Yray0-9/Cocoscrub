@echo off
REM Run Flutter in web-server mode at fixed host/port
pushd %~dp0
where flutter >nul 2>&1
if errorlevel 1 (
  echo Flutter not found in PATH. Please add Flutter to PATH or run from VS Code.
  pause
  exit /b 1
)
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8080
popd
