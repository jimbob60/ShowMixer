@echo off
chcp 65001 >nul
REM Run from this script's own folder, so the copies work from anywhere
cd /d "%~dp0"
REM ShowMixer v1.0.0 Windows Installation Script
REM Automatically installs ShowMixer to the correct MPV directory

echo 🎬 ShowMixer v1.0.0 Windows Installation
echo ========================================

REM Check if APPDATA exists
if not defined APPDATA (
    echo ❌ APPDATA environment variable not found
    pause
    exit /b 1
)

set "MPV_DIR=%APPDATA%\mpv"
echo 🖥️  Detected OS: Windows
echo 📁 MPV Directory: %MPV_DIR%

REM Create directories
echo 📂 Creating MPV directories...
if not exist "%MPV_DIR%\scripts" mkdir "%MPV_DIR%\scripts"
if not exist "%MPV_DIR%\script-opts" mkdir "%MPV_DIR%\script-opts"

REM Copy main script
echo 📄 Installing ShowMixer_v2.lua...
copy /Y "ShowMixer_v2.lua" "%MPV_DIR%\scripts\" >nul
if errorlevel 1 (
    echo ❌ Failed to copy main script
    pause
    exit /b 1
)

REM Ask about configuration
echo.
choice /C YN /M "📝 Install default configuration"
if errorlevel 2 goto skip_config
echo ⚙️  Installing default configuration...
copy /Y "script-opts\showmixer.conf" "%MPV_DIR%\script-opts\" >nul
echo ✅ Configuration installed to: %MPV_DIR%\script-opts\showmixer.conf

:skip_config
REM Ask about examples
echo.
choice /C YN /M "📋 Copy example configurations"
if errorlevel 2 goto skip_examples
echo 📝 Copying example configurations...
if not exist "%MPV_DIR%\ShowMixer_examples" mkdir "%MPV_DIR%\ShowMixer_examples"
copy /Y "examples\*.conf" "%MPV_DIR%\ShowMixer_examples\" >nul
echo ✅ Examples copied to: %MPV_DIR%\ShowMixer_examples\

:skip_examples
echo.
echo 🎉 ShowMixer v1.0.0 Installation Complete!
echo.
echo 📖 Next Steps:
echo    1. Start MPV with any video file
echo    2. Press 'm' to open ShowMixer menu
echo    3. Use arrow keys to navigate, Enter to select
echo.
echo 🔧 Configuration:
echo    • Default config: %MPV_DIR%\script-opts\showmixer.conf
echo    • Examples: %MPV_DIR%\ShowMixer_examples\
echo.
echo 📚 Documentation:
echo    • README.md - Complete feature guide
echo    • docs\INSTALL.md - Detailed installation
echo    • docs\TROUBLESHOOTING.md - Common issues
echo.
echo 🎯 Key Bindings:
echo    • m = Main menu
echo    • Alt+s = Quick shuffle
echo    • r = Rate episode
echo    • i = Episode info
echo.
echo ✨ Transform your MPV experience with ShowMixer!
echo.
pause