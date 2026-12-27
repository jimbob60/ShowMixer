#!/bin/bash
# ShowMixer v1.0.0 Installation Script
# Automatically installs ShowMixer to the correct MPV directory

set -e

# Run from this script's own folder, so the copies work from anywhere
cd "$(dirname "$0")"

echo "🎬 ShowMixer v1.0.0 Installation Script"
echo "========================================"

# Detect operating system
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    MPV_DIR="$HOME/.config/mpv"
    OS="Linux"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    MPV_DIR="$HOME/.config/mpv"
    OS="macOS"
elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
    MPV_DIR="$APPDATA/mpv"
    OS="Windows"
else
    echo "❌ Unsupported operating system: $OSTYPE"
    exit 1
fi

echo "🖥️  Detected OS: $OS"
echo "📁 MPV Directory: $MPV_DIR"

# Create directories
echo "📂 Creating MPV directories..."
mkdir -p "$MPV_DIR/scripts"
mkdir -p "$MPV_DIR/script-opts"

# Copy main script
echo "📄 Installing ShowMixer_v2.lua..."
cp ShowMixer_v2.lua "$MPV_DIR/scripts/"

# Ask user about configuration
echo ""
read -p "📝 Install default configuration? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "⚙️  Installing default configuration..."
    cp script-opts/showmixer.conf "$MPV_DIR/script-opts/"
    echo "✅ Configuration installed to: $MPV_DIR/script-opts/showmixer.conf"
fi

# Ask about example configurations
echo ""
read -p "📋 Copy example configurations? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "📝 Copying example configurations..."
    mkdir -p "$MPV_DIR/ShowMixer_examples"
    cp examples/*.conf "$MPV_DIR/ShowMixer_examples/"
    echo "✅ Examples copied to: $MPV_DIR/ShowMixer_examples/"
fi

echo ""
echo "🎉 ShowMixer v1.0.0 Installation Complete!"
echo ""
echo "📖 Next Steps:"
echo "   1. Start MPV with any video file"
echo "   2. Press 'm' to open ShowMixer menu"
echo "   3. Use arrow keys to navigate, Enter to select"
echo ""
echo "🔧 Configuration:"
echo "   • Default config: $MPV_DIR/script-opts/showmixer.conf"
echo "   • Examples: $MPV_DIR/ShowMixer_examples/"
echo ""
echo "📚 Documentation:"
echo "   • README.md - Complete feature guide"
echo "   • docs/INSTALL.md - Detailed installation"
echo "   • docs/TROUBLESHOOTING.md - Common issues"
echo ""
echo "🎯 Key Bindings:"
echo "   • m = Main menu"
echo "   • Alt+s = Quick shuffle"
echo "   • r = Rate episode"
echo "   • i = Episode info"
echo ""
echo "✨ Transform your MPV experience with ShowMixer!"