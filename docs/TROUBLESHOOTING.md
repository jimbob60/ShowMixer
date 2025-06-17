# ShowMixer Troubleshooting Guide

## Common Issues

### Menu Not Responding

**Symptoms:** Arrow keys work but Enter doesn't respond

**Solutions:**
1. **Check key conflicts:**
   ```bash
   grep -i "enter\|m\|esc" ~/.config/mpv/input.conf
   ```

2. **Disable conflicting bindings:**
   ```conf
   # Comment out conflicting lines in input.conf
   # ENTER script-binding other-script
   ```

3. **Reset to defaults:**
   ```bash
   mv ~/.config/mpv/input.conf ~/.config/mpv/input.conf.backup
   ```

4. **Enable debug mode:**
   ```ini
   debug=true
   ```

### Show Detection Failing

**Symptoms:** Episodes not recognized as TV shows

**Solutions:**
1. **Check filename format:**
   - ✅ `Show.Name.S01E01.mkv`
   - ✅ `Show Name - S01E01.mp4`
   - ❌ `random_filename.avi`

2. **Supported patterns:**
   - `(.+)[Ss](\d+)[Ee](\d+)(.*)$`
   - `(.+)\s+-\s+[Ss](\d+)[Ee](\d+)(.*)$`
   - `(.+)\.(\d+)x(\d+)(.*)$`
   - And 6 more patterns

3. **Debug detection:**
   ```ini
   debug=true
   ```
   Check console for detection messages.

### Performance Issues

**Symptoms:** Slow shuffling, menu lag, high memory usage

**Solutions:**
1. **Enable performance mode:**
   ```ini
   performance_mode=true
   cache_timeout=300
   max_cache_size=500
   ```

2. **Reduce library size:**
   ```ini
   max_search_depth=3
   lazy_loading=true
   ```

3. **Memory optimization:**
   ```ini
   memory_cleanup_interval=120
   batch_operations=true
   ```

### Data Corruption

**Symptoms:** Settings lost, script errors, crashes

**Solutions:**
1. **Automatic recovery:**
   ShowMixer automatically attempts backup restoration

2. **Manual restoration:**
   ```bash
   # Find latest backup
   ls ~/.config/mpv/ShowMixer_data/backups/
   
   # Restore manually (replace with actual backup filename)
   cp backup_20231215_120000.json showmixer_settings.json
   ```

3. **Reset to defaults:**
   Use Advanced > Reset All Data in menu

### Installation Issues

**Windows specific:**
```cmd
# Verify directory exists
dir %APPDATA%\mpv\scripts

# Create if missing
mkdir %APPDATA%\mpv\scripts
```

**Linux specific:**
```bash
# Fix permissions
chmod 755 ~/.config/mpv/scripts/ShowMixer_v2.lua

# Check MPV version
mpv --version
```

**macOS specific:**
```bash
# Install via Homebrew
brew install mpv

# Check Lua support
mpv --version | grep -i lua
```

## Error Messages

### "More than 200 local variables"

**Cause:** Lua limitation exceeded
**Solution:** Already fixed in v1.0.0 with modular architecture

### "Invalid escape sequence"

**Cause:** Regex pattern errors
**Solution:** Fixed in latest version

### "Function not found"

**Cause:** Missing function definitions
**Solution:** Update to latest ShowMixer_v2.lua

## Debug Mode

Enable comprehensive logging:

```ini
# In showmixer.conf
debug=true
```

**Console output will show:**
- Show detection attempts
- Menu navigation events
- Shuffle operations
- File system operations
- Error details

## Performance Monitoring

Check memory usage:
1. Open Advanced > System Diagnostics
2. Monitor memory usage over time
3. Adjust cache settings if needed

## Recovery Procedures

### Complete Reset

1. **Backup current data:**
   ```bash
   cp ~/.config/mpv/ShowMixer_data/showmixer_settings.json ~/showmixer_backup.json
   ```

2. **Reset via menu:**
   Advanced > Reset All Data

3. **Or manual reset:**
   ```bash
   rm -rf ~/.config/mpv/ShowMixer_data
   ```

### Selective Recovery

1. **Episode history only:**
   ```bash
   # Keep settings, reset only history
   jq 'del(.episode_history)' showmixer_settings.json > temp.json
   mv temp.json showmixer_settings.json
   ```

2. **Show database only:**
   ```bash
   # Reset show detection database
   jq 'del(.shows_database)' showmixer_settings.json > temp.json
   mv temp.json showmixer_settings.json
   ```

## Getting Help

### Information to Provide

When reporting issues, include:

1. **MPV version:** `mpv --version`
2. **Operating system:** Version and architecture
3. **ShowMixer version:** Check script header
4. **Configuration:** Relevant settings from showmixer.conf
5. **Console output:** With debug=true enabled
6. **Steps to reproduce:** Detailed description

### Diagnostic Information

Run System Diagnostics (Advanced menu) and provide:
- Episode count
- Show count
- Memory usage
- Configuration status

### Logs

**Enable debug logging:**
```ini
debug=true
error_reporting=true
```

**Capture console output:**
```bash
# Linux/macOS
mpv --msg-level=all=debug video.mkv 2>&1 | tee mpv_debug.log

# Windows
mpv --msg-level=all=debug video.mkv > mpv_debug.log 2>&1
```

## Known Limitations

1. **File system performance:** Very large directories (>10,000 files) may cause delays
2. **Unicode support:** Some special characters in filenames may cause issues
3. **Network paths:** Limited support for network-mounted directories
4. **Memory usage:** Scales with library size (typical: 5-50MB)

## Workarounds

### Large Libraries
- Use performance mode
- Limit search depth
- Enable lazy loading
- Regular cache cleanup

### Network Storage
- Cache files locally when possible
- Use shorter timeouts
- Disable recursive scanning

### Special Characters
- Rename files to use standard ASCII
- Avoid paths with special Unicode
- Use simple naming conventions

---

**Still having issues?** Check the console output with debug mode enabled for detailed error information.