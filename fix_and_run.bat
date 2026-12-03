@echo off
REM Cleans stale caches and runs the app. Use "fix_and_run.bat android" for a phone.
call flutter clean
if exist .dart_tool rmdir /s /q .dart_tool
if exist build rmdir /s /q build
if exist android\.gradle rmdir /s /q android\.gradle
call flutter pub get
if "%1"=="android" (call flutter run) else (call flutter run -d windows)
