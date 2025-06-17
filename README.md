# ShowMixer - Ultimate TV Show Management System for MPV

**Version:** 1.0.0  
**Author:** ShowMixer Development Team  
**License:** MIT  

## Overview

ShowMixer is a comprehensive Lua script for MPV that transforms your media player into an intelligent TV show management system. It combines advanced shuffling algorithms, episode tracking, rating systems, and multi-show support to create the ultimate viewing experience.

## 🌟 Key Features

### 🎲 **Smart Shuffling**
- **9 different show detection patterns** for maximum compatibility
- **Weighted shuffling** based on ratings and play history
- **Season distribution** to avoid clustering episodes
- **Auto-skip recently played** episodes with configurable cooldown
- **Time-based episode fitting** for session limits

### 📊 **Episode Management**
- **Comprehensive tracking** of play counts, ratings, and completion
- **5-star rating system** with shuffle influence
- **Custom tagging** with predefined categories
- **Episode notes** and metadata
- **Watch status tracking** (unwatched, in-progress, completed)

### 📺 **Multi-Show Support**
- **Automatic show detection** and database management
- **Equal distribution algorithms** across multiple shows
- **Consecutive episode limiting** to maintain variety
- **Show-specific settings** and preferences

### ⏰ **Time Management**
- **Session time limits** with automatic warnings
- **Episode duration tracking** and estimation
- **Smart episode fitting** for available time slots
- **Viewing analytics** and habit tracking

### 🔧 **Advanced Features**
- **Complete menu system** with 6 interactive submenus
- **Export/import functionality** with data validation
- **Automatic backup system** with cleanup
- **Subtitle management** with auto-loading
- **Performance optimization** for large libraries
- **Error handling** with data recovery

## 🚀 Installation

### Prerequisites
- **MPV Media Player** (version 0.33.0 or later)
- **Lua support** enabled in MPV (default in most builds)

### Quick Install

1. **Download** `ShowMixer_v2.lua` from the release
2. **Copy** to your MPV scripts directory:
   - **Windows:** `%APPDATA%/mpv/scripts/`
   - **Linux:** `~/.config/mpv/scripts/`
   - **macOS:** `~/.config/mpv/scripts/`
3. **Restart MPV** - ShowMixer will load automatically

### Manual Configuration (Optional)

Copy the configuration file for custom settings:
- **Copy** `showmixer.conf` to `script-opts/` directory
- **Edit** settings as needed

## 📋 Usage

### Basic Operation

1. **Load a playlist** of TV show episodes in MPV
2. **Press `m`** to open the ShowMixer menu
3. **Navigate** with arrow keys, select with Enter
4. **Use Quick Shuffle** to intelligently randomize your playlist

### Key Bindings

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

### Menu System

- **🎲 Main Menu:** Quick shuffle, episode info, rating, tags
- **⚙️ Shuffle Options:** Smart shuffle, season distribution, auto-skip toggles
- **📁 Playlist Manager:** Directory scanning, save/load playlists
- **🔧 Settings:** Cooldown periods, time management, multi-show mode
- **📊 Statistics:** Session data, shuffle counts, database info
- **🏷️ Tag Management:** Add/remove tags, predefined tag access
- **🚀 Advanced Options:** Export/import, backups, diagnostics

## 🔧 Configuration

### Basic Settings

Create `script-opts/showmixer.conf` with your preferences:

```ini
# Core Settings
debug=false
auto_save=true

# Shuffle Behavior
season_spread=true
cooldown_episodes=20
skip_threshold=20
auto_skip_recent=true

# Multi-Show Support
multi_show_mode=false
max_consecutive_same_show=2

# Time Management
time_management=false
available_time=60
session_time_limit=0

# UI Settings
show_osd_messages=true
osd_duration=3
```

## 📁 Data Management

ShowMixer stores data in your MPV config directory:
- **Settings:** `ShowMixer_data/showmixer_settings.json`
- **Show Database:** Contains detected shows and metadata
- **Backups:** `ShowMixer_data/backups/` - Automatic backup system
- **Exports:** Manual exports and data portability

## 🛠️ Troubleshooting

### Common Issues

**Menu not responding:**
- Check key binding conflicts in `input.conf`
- Verify MPV version compatibility (0.33.0+)
- Enable debug mode for detailed logging

**Show detection failing:**
- Check filename patterns match supported formats
- Verify file paths don't contain special characters
- Use manual show database editing if needed

**Performance issues:**
- Enable performance mode in settings
- Reduce cache timeout for large libraries
- Use time management for session limits

### Debug Mode

Enable debug logging in configuration:
```ini
debug=true
```

Check MPV console for detailed operation logs.

## 📊 Performance

### Optimized for Large Libraries

- **Support for 10,000+ episodes** across 100+ shows
- **Sub-second shuffle operations** for reasonable library sizes
- **Minimal memory footprint** (<50MB for large libraries)
- **Background caching** and lazy loading
- **Automatic memory cleanup**

## 🤝 Contributing

ShowMixer welcomes contributions:

1. **Report Issues:** Use the issue tracker for bugs
2. **Feature Requests:** Suggest new functionality
3. **Code Contributions:** Submit pull requests
4. **Documentation:** Help improve user guides

## 📄 License

MIT License - see LICENSE file for full terms.

---

**Transform your MPV experience with intelligent TV show management!**

Press `m` to start exploring ShowMixer's features.