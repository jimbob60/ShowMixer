# ShowMixer v1.0.0 - File Manifest

## 📦 Release Package Contents

### 🎯 **Core Files**
- `ShowMixer_v2.lua` (2,200+ lines) - Main script file
- `README.md` - Complete user guide and feature overview  
- `LICENSE` - MIT License
- `CHANGELOG.md` - Version history and release notes
- `RELEASE_NOTES.md` - This release package information

### ⚙️ **Configuration**
- `script-opts/showmixer.conf` - Default configuration with all options
- `examples/basic-setup.conf` - Simple configuration for casual users
- `examples/advanced-setup.conf` - Power user configuration with all features

### 📚 **Documentation**
- `docs/INSTALL.md` - Detailed installation guide for all platforms
- `docs/TROUBLESHOOTING.md` - Common issues and solutions
- `Plan.md` - Original development plan (reference document)

### 🛠️ **Installation Scripts**
- `install.sh` - Automated installation script for Linux/macOS
- `install.bat` - Automated installation script for Windows
- `FILE_MANIFEST.md` - This file listing (you are here)

## 📊 **File Statistics**

### Main Script Analysis
- **Total Lines:** 2,200+
- **Functions:** 105 (optimized under Lua 200 limit)
- **Modules:** 10+ functional modules
- **Features:** 100% Plan.md implementation

### Documentation Coverage
- **Installation Guide:** Complete for all platforms
- **User Manual:** Embedded in README.md
- **Troubleshooting:** Common issues covered
- **Configuration:** Full reference with examples

## 🚀 **Installation Options**

### Automatic Installation
```bash
# Linux/macOS
./install.sh

# Windows
install.bat
```

### Manual Installation
1. Copy `ShowMixer_v2.lua` to MPV scripts directory
2. Copy `script-opts/showmixer.conf` to script-opts directory (optional)
3. Restart MPV and press `m` to open menu

## ✅ **Verification Checklist**

After installation, verify:
- [ ] MPV loads without errors
- [ ] Press `m` - ShowMixer menu appears
- [ ] Arrow keys navigate menu
- [ ] Enter key selects menu items
- [ ] Quick shuffle works with `Alt+s`
- [ ] Episode rating works with `r`

## 🎯 **Quick Start**

1. **Install** using automatic scripts or manual copy
2. **Load** a playlist of TV show episodes in MPV
3. **Press `m`** to open ShowMixer menu
4. **Try Quick Shuffle** to see intelligent episode randomization
5. **Rate episodes** with `r` to influence future shuffles
6. **Explore menus** to discover all features

## 📝 **Support Resources**

- **Installation Issues:** See `docs/INSTALL.md`
- **Menu Problems:** See `docs/TROUBLESHOOTING.md`
- **Configuration:** Use examples in `examples/` folder
- **Debug Mode:** Set `debug=true` in configuration

## 🎉 **Release Summary**

ShowMixer v1.0.0 is a complete, production-ready release featuring:
- **Smart TV show detection and shuffling**
- **Episode management with ratings and tags**
- **Multi-show playlist distribution**
- **Time-based viewing sessions**
- **Complete menu system with 6 submenus**
- **Export/import with automatic backups**
- **Performance optimization for large libraries**
- **Cross-platform compatibility**

**Transform your MPV experience with intelligent TV show management!**