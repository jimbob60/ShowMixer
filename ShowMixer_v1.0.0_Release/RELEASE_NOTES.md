# ShowMixer v1.0.0 - Release Package

## 📦 **Release Contents**

This package contains the complete ShowMixer v1.0.0 release with all files needed for installation and configuration.

### 📄 **Core Files**
- `ShowMixer_v2.lua` - Main script file (copy to MPV scripts directory)
- `README.md` - Complete user guide and feature overview
- `LICENSE` - MIT License terms
- `CHANGELOG.md` - Version history and changes

### ⚙️ **Configuration**
- `script-opts/showmixer.conf` - Default configuration file
- `examples/basic-setup.conf` - Simple configuration for casual users
- `examples/advanced-setup.conf` - Power user configuration

### 📚 **Documentation**
- `docs/INSTALL.md` - Detailed installation guide
- `docs/TROUBLESHOOTING.md` - Common issues and solutions
- `Plan.md` - Original development plan (reference)

## 🚀 **Quick Installation**

1. **Copy main script:**
   ```bash
   # Copy ShowMixer_v2.lua to your MPV scripts directory:
   # Windows: %APPDATA%\mpv\scripts\
   # Linux: ~/.config/mpv/scripts/
   # macOS: ~/.config/mpv/scripts/
   ```

2. **Optional configuration:**
   ```bash
   # Copy showmixer.conf to script-opts directory:
   # Windows: %APPDATA%\mpv\script-opts\
   # Linux: ~/.config/mpv/script-opts/
   # macOS: ~/.config/mpv/script-opts/
   ```

3. **Restart MPV** and press `m` to open the menu

## ✨ **Features Included**

### 🎲 **Smart Shuffling**
- 9 different show detection patterns
- Weighted shuffling based on ratings
- Season distribution algorithms
- Auto-skip with cooldown management

### 📊 **Episode Management**
- 5-star rating system
- Custom tagging with predefined categories
- Comprehensive play tracking
- Watch status monitoring

### 📺 **Multi-Show Support**
- Automatic show detection
- Equal distribution algorithms
- Show-specific settings
- Consecutive episode limiting

### ⏰ **Time Management**
- Session time limits
- Episode duration tracking
- Smart episode fitting
- Viewing analytics

### 🔧 **Advanced Features**
- Complete menu system (6 submenus)
- Export/import with validation
- Automatic backup system
- Performance optimization
- Error handling with recovery

## 🎯 **Key Bindings**

| Key | Function |
|-----|----------|
| `m` | Toggle main menu |
| `Alt+s` | Quick shuffle |
| `r` | Rate current episode |
| `i` | Show episode information |
| `n` | Add note marker |
| `↑/↓` | Navigate menu |
| `Enter` | Select menu item |
| `Esc` | Back/Close menu |

## 🛠️ **System Requirements**

- **MPV Media Player** 0.33.0 or later
- **Lua support** enabled (default in MPV)
- **50MB RAM** for large libraries (typical: 5-20MB)
- **Minimal disk space** for settings and history

## 📖 **Getting Started**

1. **Read** `README.md` for complete feature overview
2. **Follow** `docs/INSTALL.md` for detailed installation
3. **Check** `docs/TROUBLESHOOTING.md` if you encounter issues
4. **Customize** using example configurations in `examples/`

## 🎯 **Quick Test**

After installation:
1. Start MPV with any video file
2. Press `m` - ShowMixer menu should appear
3. Use arrow keys to navigate, Enter to select
4. Try "Quick Shuffle" if you have a playlist loaded

## 📝 **Configuration**

### Basic Setup
Use `examples/basic-setup.conf` for simple configuration:
- Standard shuffling with season spread
- 12-hour cooldown for auto-skip
- Basic UI with OSD messages

### Advanced Setup  
Use `examples/advanced-setup.conf` for power users:
- Multi-show mode with time management
- Rating-based shuffle prioritization
- Performance optimization for large libraries
- Enhanced backup system

## 🆘 **Support**

If you encounter issues:
1. **Check** `docs/TROUBLESHOOTING.md` for common solutions
2. **Enable debug mode** in configuration: `debug=true`
3. **Check MPV console** for error messages
4. **Review** filename formats for show detection

## 📄 **License**

ShowMixer is released under the MIT License. See `LICENSE` file for full terms.

---

## 🎉 **Thank You!**

ShowMixer v1.0.0 represents a complete implementation of all planned features with:
- **100% Plan.md completion**
- **105 functions** optimized under Lua limits
- **Comprehensive documentation**
- **Cross-platform compatibility**
- **Performance optimization**

**Transform your MPV experience with intelligent TV show management!**

Press `m` to begin exploring ShowMixer's features.