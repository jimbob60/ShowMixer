-- ShowMixer.lua
-- Ultimate TV Show Management System for MPV
-- Version: 1.0.0-dev (Optimized)
-- Refactored to fix "more than 200 local variables" error

--[[
ShowMixer - Advanced TV Show Shuffler and Manager for MPV

Features:
- Intelligent show detection and organization
- Smart shuffling algorithms with history awareness
- Episode tracking and analytics
- Multi-show support with distribution algorithms
- Rating and tagging system
- Time-based viewing management
- Advanced filtering and search
- Export/import functionality

Author: ShowMixer Development Team
License: MIT
--]]

-- ============================================================================
-- CORE MODULE IMPORTS AND CONFIGURATION
-- ============================================================================

local utils = require 'mp.utils'
local msg = require 'mp.msg'
local options = require 'mp.options'

-- Script information
local SCRIPT_NAME = "ShowMixer"
local SCRIPT_VERSION = "1.0.0-dev"

-- ============================================================================
-- MODULAR ORGANIZATION
-- ============================================================================

-- Organize functionality into modules to avoid local variable limits
local ShowMixer = {
    config = {},
    data = {},
    core = {},
    menu = {},
    shuffle = {},
    rating = {},
    multishow = {},
    time = {},
    advanced = {},
    diagnostic = {}
}

-- ============================================================================
-- CONFIGURATION
-- ============================================================================

-- Default configuration options (reduced to essential settings)
ShowMixer.config.defaults = {
    -- Core settings
    debug = false,
    auto_save = true,
    config_version = "1.0",
    
    -- Show detection
    auto_detect_shows = true,
    show_detection_threshold = 0.25,
    recursive_scan = true,
    max_search_depth = 5,
    video_extensions = "mkv,mp4,avi,mov,mpg,mpeg,m4v,webm,flv,vob,ts,m2ts,wmv,divx,xvid,3gp,ogv",
    
    -- Shuffle behavior
    season_spread = true,
    smart_shuffle = true,
    cooldown_episodes = 20,
    skip_threshold = 20,
    max_skip_percentage = 40,
    auto_skip_recent = true,
    auto_reshuffle = true,
    reshuffle_threshold = 5,
    end_of_playlist_action = "reshuffle",
    
    -- Multi-show settings
    multi_show_mode = false,
    show_distribution = "equal",
    max_consecutive_same_show = 2,
    
    -- UI settings
    menu_key = "m",
    quick_shuffle_key = "Alt+s",
    info_key = "i",
    rating_key = "r",
    notes_key = "n",
    show_osd_messages = true,
    osd_duration = 3,
    menu_timeout = 30,
    
    -- Rating system
    use_ratings = true,
    prioritize_ratings = true,
    rating_influence = 50,
    protect_finales = true,
    
    -- Subtitle settings
    auto_subtitle = true,
    subtitle_lang = "eng",
    enhanced_subtitle_search = true,
    
    -- Performance settings
    cache_timeout = 600,
    lazy_loading = true,
    batch_operations = true,
    max_cache_size = 1000,
    performance_mode = false,
    memory_cleanup_interval = 300,
    
    -- Time management
    time_management = false,
    available_time = 60,
    pad_time = 5,
    session_time_limit = 0,
    auto_end_session = false,
    show_time_remaining = true,
    time_warning_threshold = 10,
    
    -- File management
    auto_save_playlists = true,
    playlist_format = "m3u",
    backup_on_changes = true,
    max_backups = 5,
    auto_backup_interval = 1440,
    validate_imports = true,
    export_compression = false,
    
    -- Advanced features
    error_reporting = true
}

-- Load configuration
local opts = ShowMixer.config.defaults
options.read_options(opts, SCRIPT_NAME)

ShowMixer.config.validate = function()
    if opts.cooldown_episodes < 1 then opts.cooldown_episodes = 1 end
    if opts.skip_threshold < 1 then opts.skip_threshold = 1 end
    if opts.max_skip_percentage < 0 then opts.max_skip_percentage = 0 end
    if opts.max_skip_percentage > 100 then opts.max_skip_percentage = 100 end
    if opts.rating_influence < 0 then opts.rating_influence = 0 end
    if opts.rating_influence > 100 then opts.rating_influence = 100 end
    if opts.max_consecutive_same_show < 1 then opts.max_consecutive_same_show = 1 end
    if opts.osd_duration < 1 then opts.osd_duration = 1 end
    if opts.menu_timeout < 5 then opts.menu_timeout = 5 end
end

ShowMixer.config.update_setting = function(key, value)
    if opts[key] ~= nil then
        opts[key] = value
        ShowMixer.config.validate()
        ShowMixer.data.save_all()
        return true
    end
    return false
end

-- ============================================================================
-- GLOBAL STATE DATA
-- ============================================================================

-- Centralize all global state to reduce local variables
ShowMixer.data.state = {
    -- Core episode data
    current_episode = nil,
    current_show = {name = "Unknown Show", id = "unknown"},
    episode_history = {},
    shows_database = {},
    episode_durations = {},
    custom_tags = {},
    error_history = {},
    
    -- UI state
    menu_state = {
        active = false,
        level = "main",
        title = "",
        current_index = 1,
        items = {},
        last_activity = 0,
        timeout_timer = nil
    },
    
    -- Input state
    note_editing_active = false,
    rating_mode_active = false,
    current_rating = 0,
    note_text = "",
    note_cursor_pos = 0,
    
    -- Operation tracking
    script_start_time = os.time(),
    shuffle_count = 0,
    rating_count = 0,
    export_count = 0,
    
    -- Performance caches
    file_cache = {},
    directory_cache = {},
    episode_metadata_cache = {}
}

-- Create convenient aliases
local state = ShowMixer.data.state
local menu_state = state.menu_state

-- ============================================================================
-- FILE SYSTEM AND PATHS
-- ============================================================================

ShowMixer.core.get_config_path = function()
    local config_dir
    if os.getenv("XDG_CONFIG_HOME") then
        config_dir = utils.join_path(os.getenv("XDG_CONFIG_HOME"), "mpv")
    elseif os.getenv("APPDATA") then
        config_dir = utils.join_path(os.getenv("APPDATA"), "mpv")
    elseif os.getenv("HOME") then
        -- mpv's join_path takes two paths; a third is ignored.
        config_dir = utils.join_path(utils.join_path(os.getenv("HOME"), ".config"), "mpv")
        -- Older versions saved to ~/.config/ShowMixer_data by mistake: keep using it if that's where the data is.
        local legacy = utils.join_path(utils.join_path(os.getenv("HOME"), ".config"), "ShowMixer_data")
        local function has(dir) local f = io.open(utils.join_path(dir, "showmixer_settings.json"), "r"); if f then f:close() end; return f ~= nil end
        if not has(utils.join_path(config_dir, "ShowMixer_data")) and has(legacy) then return legacy end
    else
        config_dir = "."
    end
    return utils.join_path(config_dir, "ShowMixer_data")
end

local config_path = ShowMixer.core.get_config_path()

ShowMixer.data.paths = {
    config = config_path,
    settings = utils.join_path(config_path, 'showmixer_settings.json'),
    shows = utils.join_path(config_path, 'showmixer_shows.json'),
    history = nil -- Set dynamically
}

-- ============================================================================
-- CORE UTILITY FUNCTIONS
-- ============================================================================

-- Logging system
ShowMixer.core.log = function(level, message, category)
    if not opts.debug and level == "debug" then return end
    
    local timestamp = os.date("%H:%M:%S")
    local formatted_msg = string.format("[%s] [%s] [%s] %s", 
        timestamp, SCRIPT_NAME, category or "Core", message)
    
    if level == "debug" then
        msg.debug(formatted_msg)
    elseif level == "info" then
        msg.info(formatted_msg)
    elseif level == "warn" then
        msg.warn(formatted_msg)
    elseif level == "error" then
        msg.error(formatted_msg)
    end
end

-- File existence check
ShowMixer.core.file_exists = function(path)
    if not path then return false end
    
    local file = io.open(path, "r")
    local exists = file ~= nil
    if file then file:close() end
    return exists
end

-- Folder check: io.open can't open a folder on Windows, so file_exists is always false there for one.
ShowMixer.core.dir_exists = function(path)
    if not path then return false end
    if utils.file_info then
        local info = utils.file_info(path)
        return info ~= nil and info.is_dir == true
    end
    return ShowMixer.core.file_exists(path)
end

-- Create directory
ShowMixer.core.create_directory = function(path)
    -- (On Windows this used to run cmd's mkdir on every save, and failed once the folder existed.)
    if ShowMixer.core.dir_exists(path) then return true end
    
    -- No shell: the path goes to mkdir as one argument, so odd names can't run commands.
    local is_windows = package.config:sub(1, 1) == "\\"
    local args = is_windows and { "cmd", "/d", "/c", "mkdir", path } or { "mkdir", "-p", path }
    local res = mp.command_native({ name = "subprocess", args = args, playback_only = false, capture_stderr = true })
    return ShowMixer.core.dir_exists(path) or (res ~= nil and res.status == 0)
end

-- Lists a folder without a shell (works on Windows too). filter: "files", "dirs" or nil for all.
ShowMixer.core.list_dir = function(dir, filter)
    return utils.readdir(dir, filter) or {}
end

-- Backup files in the backups folder, newest first (names carry the date, so a reverse sort works).
ShowMixer.core.list_backups = function(backup_dir)
    local list = {}
    for _, f in ipairs(ShowMixer.core.list_dir(backup_dir, "files")) do
        if f:match("^backup_.*%.json$") then table.insert(list, f) end
    end
    table.sort(list, function(a, b) return a > b end)
    return list
end

-- ============================================================================
-- SHOW DETECTION MODULE
-- ============================================================================

ShowMixer.core.detect_show = function(filepath)
    if not filepath then return nil end
    
    local filename = filepath:match("([^/\\\\]+)$") or filepath
    
    -- Enhanced show detection patterns
    -- The bare-number patterns (1x02, _1_02) take the first match and a small season and episode,
    -- so a resolution (1920x1080) or a date (IMG_2020_0101) isn't read as an episode.
    local patterns = {
        {"(.+)[Ss](%d+)[Ee](%d+)(.*)$", 0.95},
        {"(.+)%s+-%s+[Ss](%d+)[Ee](%d+)(.*)$", 0.9}, 
        {"(..-)%.(%d+)x(%d+)(.*)$", 0.85, true},
        {"(..-)%s+(%d+)x(%d+)(.*)$", 0.8, true},
        {"(.+)%s+Season%s+(%d+)%s+Episode%s+(%d+)(.*)$", 0.9},
        {"(.+)%s+s(%d+)e(%d+)(.*)$", 0.85},
        {"(..-)%-(%d+)x(%d+)(.*)$", 0.8, true},
        {"(..-)%[(%d+)x(%d+)%](.*)$", 0.75, true},
        {"(..-)_(%d+)_(%d+)(.*)$", 0.7, true}
    }
    
    for _, pattern_data in ipairs(patterns) do
        local pattern, confidence = pattern_data[1], pattern_data[2]
        local show_name, season, episode, title = filename:match(pattern)
        if show_name and pattern_data[3] and (#season > 2 or #episode > 3) then show_name = nil end
        if show_name and season and episode then
            show_name = ShowMixer.core.normalize_show_name(show_name)
            
            return {
                show_name = show_name,
                season = tonumber(season),
                episode = tonumber(episode),
                title = title and ShowMixer.core.normalize_show_name(title) or "",
                confidence = confidence,
                -- Shows are keyed by their normalized name: different shows can share an abbreviation.
                id = show_name:lower(),
                abbreviation = ShowMixer.core.generate_abbreviation(show_name)
            }
        end
    end
    
    return nil
end

ShowMixer.core.normalize_show_name = function(name)
    if not name then return "" end
    return name:gsub("[%._%-]", " "):gsub("%s+", " "):gsub("^%s*(.-)%s*$", "%1")
end

ShowMixer.core.generate_abbreviation = function(show_name)
    if not show_name then return "unknown" end
    
    local words = {}
    for word in show_name:gmatch("%S+") do
        if #word > 2 and not word:match("^[Tt]he$") and not word:match("^[Aa]nd$") then
            table.insert(words, word:sub(1, 1):upper())
        end
    end
    
    local abbr = table.concat(words, "")
    return #abbr > 0 and abbr or show_name:lower():gsub("%s+", "_")
end

-- ============================================================================
-- PLAYLIST OPERATIONS MODULE
-- ============================================================================

ShowMixer.playlist = {}

ShowMixer.playlist.scan_directory = function(directory, recursive)
    if not directory or not ShowMixer.core.dir_exists(directory) then
        return {}
    end
    
    local episodes = {}
    local extensions = {}
    for ext in opts.video_extensions:gmatch("([^,]+)") do
        extensions[ext:lower()] = true
    end
    
    local function scan_dir(dir, depth)
        if depth > opts.max_search_depth then return end
        
        for _, file in ipairs(ShowMixer.core.list_dir(dir, "files")) do
            local ext = file:match("%.([^%.]+)$")
            if ext and extensions[ext:lower()] then
                table.insert(episodes, utils.join_path(dir, file))
            end
        end
        if recursive then
            for _, sub in ipairs(ShowMixer.core.list_dir(dir, "dirs")) do
                scan_dir(utils.join_path(dir, sub), depth + 1)
            end
        end
    end
    
    scan_dir(directory, 0)
    return episodes
end

ShowMixer.playlist.save_m3u = function(episodes, filename)
    if not episodes or #episodes == 0 then return false end
    
    local filepath = utils.join_path(config_path, filename .. ".m3u")
    local file = io.open(filepath, "w")
    if not file then return false end
    
    file:write("#EXTM3U\n")
    for _, episode in ipairs(episodes) do
        file:write(episode .. "\n")
    end
    file:close()
    
    ShowMixer.core.log("info", "Playlist saved: " .. filepath, "Playlist")
    return true
end

ShowMixer.playlist.load_m3u = function(filename)
    local filepath = utils.join_path(config_path, filename .. ".m3u")
    if not ShowMixer.core.file_exists(filepath) then return nil end
    
    local file = io.open(filepath, "r")
    if not file then return nil end
    
    local episodes = {}
    for line in file:lines() do
        line = line:gsub("^%s*(.-)%s*$", "%1")
        if line ~= "" and not line:match("^#") then
            table.insert(episodes, line)
        end
    end
    file:close()
    
    ShowMixer.core.log("info", "Playlist loaded: " .. filepath, "Playlist")
    return episodes
end

-- ============================================================================
-- AUTO-SKIP MODULE
-- ============================================================================

ShowMixer.skip = {}

state.skip_stats = {
    consecutive_skips = 0,
    total_skips = 0,
    last_skip_time = 0
}

ShowMixer.skip.should_skip = function(episode, last_played, watched)
    if not episode or not opts.auto_skip_recent then return false end
    
    local history = state.episode_history[episode]
    if not history then return false end
    
    local current_time = os.time()
    local time_since = current_time - (last_played or history.last_played or 0)
    
    if time_since < (opts.cooldown_episodes * 3600) then
        -- watched: the watch time and duration from before this load (the 10 s watch timer may already
        -- have written this load's position, near 0, into the history).
        watched = watched or history
        local watch_percentage = (watched.watch_time or 0) / (watched.duration or 1) * 100
        return watch_percentage >= opts.skip_threshold
    end
    
    return false
end

ShowMixer.skip.check_and_skip = function(prev_played, watched)
    local current_file = mp.get_property("path")
    if not current_file then return end
    
    -- The last (or only) file with no playlist loop: playlist-next would do nothing and it plays on,
    -- so it isn't skipped (and keeps its play count and its place as the current episode).
    local count = mp.get_property_number("playlist-count", 0)
    local pos = mp.get_property_number("playlist-pos", -1)
    local has_next = pos + 1 < count or mp.get_property("loop-playlist", "no") ~= "no"
    if has_next and ShowMixer.skip.should_skip(current_file, prev_played, watched) then
        -- A skipped file wasn't watched: undo this load's play count, time and watch position,
        -- and stop the watch timer recording it while it unloads.
        local history = state.episode_history[current_file]
        if history and prev_played then
            history.last_played = prev_played
            history.play_count = math.max(0, (history.play_count or 1) - 1)
        end
        if history and watched then
            history.watch_time, history.duration, history.completion_percentage = watched.watch_time, watched.duration, watched.completion_percentage
        end
        if state.current_episode == current_file then state.current_episode = nil end
        state.skip_stats.consecutive_skips = state.skip_stats.consecutive_skips + 1
        state.skip_stats.total_skips = state.skip_stats.total_skips + 1
        state.skip_stats.last_skip_time = os.time()
        
        ShowMixer.core.log("info", "Skipping recently played episode", "AutoSkip")
        mp.osd_message("Skipping recently played episode...", opts.osd_duration)
        
        if state.skip_stats.consecutive_skips >= opts.reshuffle_threshold and opts.auto_reshuffle then
            ShowMixer.core.log("info", "Auto-reshuffling due to consecutive skips", "AutoSkip")
            ShowMixer.core.quick_shuffle()
            state.skip_stats.consecutive_skips = 0
            -- The reshuffle keeps the playing file first, so still move off the one being skipped.
            mp.command("playlist-next")
        else
            mp.command("playlist-next")
        end
    else
        state.skip_stats.consecutive_skips = 0
    end
end

-- playback-restart also fires after every seek, so only the first one after a file loads counts.
ShowMixer.skip.on_playback_restart = function()
    local pending = state.skip_pending
    state.skip_pending = nil
    if pending and opts.auto_skip_recent and mp.get_property("path") == pending.path then
        ShowMixer.skip.check_and_skip(pending.prev_played, pending.watched)
    end
end

-- ============================================================================
-- SHUFFLE MODULE
-- ============================================================================

ShowMixer.shuffle.array = function(arr)
    if not arr or #arr <= 1 then return arr end
    
    local shuffled = {}
    for i, v in ipairs(arr) do
        shuffled[i] = v
    end
    
    -- Fisher-Yates shuffle
    for i = #shuffled, 2, -1 do
        local j = math.random(i)
        shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
    end
    
    state.shuffle_count = state.shuffle_count + 1
    return shuffled
end

ShowMixer.shuffle.smart = function(episodes)
    if not episodes or #episodes == 0 then return {} end
    
    local filtered = {}
    local current_time = os.time()
    
    for _, episode in ipairs(episodes) do
        local history = state.episode_history[episode]
        local skip = false
        
        if history and opts.auto_skip_recent then
            local time_since = current_time - (history.last_played or 0)
            if time_since < (opts.cooldown_episodes * 3600) then
                skip = true
            end
        end
        
        if not skip then
            table.insert(filtered, episode)
        end
    end
    
    return ShowMixer.shuffle.weighted(filtered)
end

ShowMixer.shuffle.weighted = function(episodes)
    if not episodes or #episodes <= 1 then return episodes end
    
    local weighted = {}
    for _, episode in ipairs(episodes) do
        local weight = 1.0
        local history = state.episode_history[episode]
        
        if history then
            if history.rating and opts.prioritize_ratings then
                weight = weight * (1 + (history.rating - 3) * opts.rating_influence / 100)
            end
            
            local play_count = history.play_count or 0
            if play_count > 0 then
                weight = weight * (1 / (1 + play_count * 0.1))
            end
        end
        
        table.insert(weighted, {episode = episode, weight = weight})
    end
    
    -- Weighted random order: each item draws random^(1/weight), so heavier items tend to come first
    -- but every order stays possible (a plain shuffle afterwards would throw the weights away).
    for _, item in ipairs(weighted) do
        item.key = math.random() ^ (1 / math.max(item.weight, 0.01))
    end
    table.sort(weighted, function(a, b) return a.key > b.key end)
    
    local result = {}
    for _, item in ipairs(weighted) do
        table.insert(result, item.episode)
    end
    
    state.shuffle_count = state.shuffle_count + 1
    return result
end

ShowMixer.shuffle.season_distribute = function(episodes, force)
    if not episodes or #episodes <= 1 or not (opts.season_spread or force) then
        return ShowMixer.shuffle.array(episodes)
    end
    
    local seasons = {}
    for _, episode in ipairs(episodes) do
        local show_info = ShowMixer.core.detect_show(episode)
        if show_info and show_info.season then
            local season_key = "S" .. show_info.season
            if not seasons[season_key] then
                seasons[season_key] = {}
            end
            table.insert(seasons[season_key], episode)
        else
            if not seasons["unknown"] then
                seasons["unknown"] = {}
            end
            table.insert(seasons["unknown"], episode)
        end
    end
    
    local distributed = {}
    local season_indices = {}
    
    for season, ep_list in pairs(seasons) do
        seasons[season] = ShowMixer.shuffle.array(ep_list)
        season_indices[season] = 1
    end
    
    local total_episodes = #episodes
    local added = 0
    
    while added < total_episodes do
        for season, ep_list in pairs(seasons) do
            local idx = season_indices[season]
            if idx <= #ep_list then
                table.insert(distributed, ep_list[idx])
                season_indices[season] = idx + 1
                added = added + 1
                if added >= total_episodes then break end
            end
        end
    end
    
    return distributed
end

-- ============================================================================
-- MENU MODULE
-- ============================================================================

ShowMixer.menu.create_item = function(text, action, data, submenu, enabled)
    return {
        text = text or "",
        action = action,
        data = data,
        submenu = submenu,
        enabled = (enabled ~= false) and (text ~= "")
    }
end

ShowMixer.menu.display = function()
    if not menu_state.active then return end
    -- A menu that opens on a line that can't be picked (Statistics) starts on the first one that can.
    local cur = menu_state.items[menu_state.current_index]
    if not (cur and cur.enabled) then ShowMixer.menu.step(1) end
    
    local menu_text = {}
    table.insert(menu_text, string.format("== %s ==", menu_state.title))
    table.insert(menu_text, "")
    
    for i, item in ipairs(menu_state.items) do
        local prefix = (i == menu_state.current_index) and "→ " or "   "
        local text = item.enabled and item.text or ("(" .. item.text .. ")")
        
        if item.text == "" then
            table.insert(menu_text, "")
        else
            table.insert(menu_text, prefix .. text)
        end
    end
    
    table.insert(menu_text, "")
    table.insert(menu_text, "↑/↓: Navigate  Enter: Select  Esc: Back")
    
    local display_text = table.concat(menu_text, "\n")
    mp.osd_message(display_text, opts.menu_timeout)
    
    -- Close the menu when its message times out, so it doesn't keep the arrow keys while hidden.
    if menu_state.timeout_timer then menu_state.timeout_timer:kill() end
    menu_state.timeout_timer = mp.add_timeout(opts.menu_timeout, function()
        menu_state.timeout_timer = nil
        ShowMixer.menu.close()
    end)
end

ShowMixer.menu.show_main = function()
    menu_state.level = "main"
    menu_state.title = "ShowMixer - " .. state.current_show.name
    menu_state.current_index = 1
    menu_state.items = {}
    
    table.insert(menu_state.items, ShowMixer.menu.create_item("🎲 Quick Shuffle", "quick_shuffle"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⚙️ Shuffle Options", nil, nil, "shuffle"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("📁 Playlist Manager", nil, nil, "playlist"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("ℹ️ Episode Info", "episode_info"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⭐ Rate Episode", "rate_episode"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("🏷️ Manage Tags", nil, nil, "tags"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("🔧 Settings", nil, nil, "settings"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("📊 Statistics", nil, nil, "stats"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("🚀 Advanced", nil, nil, "advanced"))
    
    ShowMixer.menu.display()
end

ShowMixer.menu.show_shuffle = function()
    menu_state.level = "shuffle"
    menu_state.title = "Shuffle Options"
    menu_state.current_index = 1
    menu_state.items = {}
    
    table.insert(menu_state.items, ShowMixer.menu.create_item("🎲 Smart Shuffle", "smart_shuffle"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("📺 Season Distribute", "season_shuffle"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⚡ Weighted Shuffle", "weighted_shuffle"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⚙️ " .. (opts.auto_skip_recent and "Disable" or "Enable") .. " Auto-Skip", "toggle_auto_skip"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("📈 " .. (opts.season_spread and "Disable" or "Enable") .. " Season Spread", "toggle_season_spread"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("← Back to Main", nil, nil, "main"))
    
    ShowMixer.menu.display()
end

ShowMixer.menu.show_playlist = function()
    menu_state.level = "playlist"
    menu_state.title = "Playlist Manager"
    menu_state.current_index = 1
    menu_state.items = {}
    
    table.insert(menu_state.items, ShowMixer.menu.create_item("📂 Scan Directory", "scan_directory"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("💾 Save Current Playlist", "save_playlist"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("📄 Load Playlist", "load_playlist"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("🔄 Auto-Save: " .. (opts.auto_save_playlists and "ON" or "OFF"), "toggle_auto_save"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("← Back to Main", nil, nil, "main"))
    
    ShowMixer.menu.display()
end

ShowMixer.menu.show_settings = function()
    menu_state.level = "settings"
    menu_state.title = "Settings"
    menu_state.current_index = 1
    menu_state.items = {}
    
    table.insert(menu_state.items, ShowMixer.menu.create_item("🕐 Cooldown: " .. opts.cooldown_episodes .. "h", "adjust_cooldown"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⏭️ Skip Threshold: " .. opts.skip_threshold .. "%", "adjust_skip_threshold"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⭐ Rating Influence: " .. opts.rating_influence .. "%", "adjust_rating_influence"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⏰ Time Management: " .. (opts.time_management and "ON" or "OFF"), "toggle_time_management"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("📺 Multi-Show Mode: " .. (opts.multi_show_mode and "ON" or "OFF"), "toggle_multi_show"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("🔊 OSD Messages: " .. (opts.show_osd_messages and "ON" or "OFF"), "toggle_osd"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("🐛 Debug Mode: " .. (opts.debug and "ON" or "OFF"), "toggle_debug"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("← Back to Main", nil, nil, "main"))
    
    ShowMixer.menu.display()
end

ShowMixer.menu.show_stats = function()
    menu_state.level = "stats"
    menu_state.title = "Statistics"
    menu_state.current_index = 1
    menu_state.items = {}
    
    local uptime = os.time() - state.script_start_time
    local hours = math.floor(uptime / 3600)
    local mins = math.floor((uptime % 3600) / 60)
    
    table.insert(menu_state.items, ShowMixer.menu.create_item("📊 Session Uptime: " .. hours .. "h " .. mins .. "m", nil, nil, nil, false))
    table.insert(menu_state.items, ShowMixer.menu.create_item("🎲 Total Shuffles: " .. state.shuffle_count, nil, nil, nil, false))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⭐ Episodes Rated: " .. state.rating_count, nil, nil, nil, false))
    table.insert(menu_state.items, ShowMixer.menu.create_item("⏭️ Episodes Skipped: " .. state.skip_stats.total_skips, nil, nil, nil, false))
    table.insert(menu_state.items, ShowMixer.menu.create_item("📁 Shows in Database: " .. ShowMixer.core.count_shows(), nil, nil, nil, false))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("← Back to Main", nil, nil, "main"))
    
    ShowMixer.menu.display()
end

ShowMixer.menu.show_tags = function()
    menu_state.level = "tags"
    menu_state.title = "Tag Management"
    menu_state.current_index = 1
    menu_state.items = {}
    
    table.insert(menu_state.items, ShowMixer.menu.create_item("Add Tag", "add_tag"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Remove Tag", "remove_tag"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Predefined Tags", "show_predefined_tags"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    
    local predefined = ShowMixer.tags.get_predefined()
    for i = 1, math.min(#predefined, 5) do
        table.insert(menu_state.items, ShowMixer.menu.create_item(predefined[i], "quick_tag", predefined[i]))
    end
    
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Back to Main", nil, nil, "main"))
    
    ShowMixer.menu.display()
end

ShowMixer.menu.show_advanced = function()
    menu_state.level = "advanced"
    menu_state.title = "Advanced Options"
    menu_state.current_index = 1
    menu_state.items = {}
    
    table.insert(menu_state.items, ShowMixer.menu.create_item("Export All Data", "export_data"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Import Data", "import_data"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Create Backup", "create_backup"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Clear Cache", "clear_cache"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("System Diagnostics", "diagnostics"))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Reset All Data", "reset_data"))
    table.insert(menu_state.items, ShowMixer.menu.create_item(""))
    table.insert(menu_state.items, ShowMixer.menu.create_item("Back to Main", nil, nil, "main"))
    
    ShowMixer.menu.display()
end

-- ============================================================================
-- RATING MODULE
-- ============================================================================

ShowMixer.rating.set = function(episode, rating)
    if not episode or not rating then return false end
    
    if not state.episode_history[episode] then
        state.episode_history[episode] = {play_count = 0, last_played = 0}
    end
    
    state.episode_history[episode].rating = math.max(1, math.min(5, rating))
    state.episode_history[episode].last_rated = os.time()
    state.rating_count = state.rating_count + 1
    
    ShowMixer.core.log("info", string.format("Episode rated: %d stars", rating), "Rating")
    return true
end

-- ============================================================================
-- DATA PERSISTENCE MODULE
-- ============================================================================

ShowMixer.data.save_json = function(filepath, data)
    if not filepath or not data then return false end
    
    ShowMixer.core.create_directory(config_path)
    
    -- Format first: opening with "w" empties the file, and format_json returns nil on error.
    local json_str, err = utils.format_json(data)
    if not json_str then
        ShowMixer.core.log("error", "Cannot save " .. filepath .. ": " .. tostring(err), "DataManager")
        return false
    end
    
    local file = io.open(filepath, "w")
    if not file then
        ShowMixer.core.log("error", "Cannot write to: " .. filepath, "DataManager")
        return false
    end
    
    file:write(json_str)
    file:close()
    
    return true
end

ShowMixer.data.load_json = function(filepath)
    if not ShowMixer.core.file_exists(filepath) then return nil end
    
    local file = io.open(filepath, "r")
    if not file then return nil end
    
    local content = file:read("*all")
    file:close()
    
    local success, data = pcall(utils.parse_json, content)
    return success and data or nil
end

-- Settings the menu can toggle; they are saved with the data so a toggle lasts past a restart.
ShowMixer.data.saved_settings = {"auto_skip_recent", "season_spread", "auto_save_playlists", "show_osd_messages", "debug", "time_management", "multi_show_mode"}
-- What the conf file and command line said at startup: a saved toggle only wins while they still say the same.
ShowMixer.data.conf_settings = {}
for _, key in ipairs(ShowMixer.data.saved_settings) do ShowMixer.data.conf_settings[key] = opts[key] end

ShowMixer.data.save_all = function()
    if not opts.auto_save then return end
    
    local save_data = {
        episode_history = state.episode_history,
        shows_database = state.shows_database,
        custom_tags = state.custom_tags,
        script_stats = {
            shuffle_count = state.shuffle_count,
            rating_count = state.rating_count,
            export_count = state.export_count,
            script_start_time = state.script_start_time
        },
        settings = {},
        conf_settings = ShowMixer.data.conf_settings,
        version = SCRIPT_VERSION,
        last_save = os.time()
    }
    for _, key in ipairs(ShowMixer.data.saved_settings) do
        save_data.settings[key] = opts[key]
    end
    
    ShowMixer.data.save_json(ShowMixer.data.paths.settings, save_data)
    ShowMixer.core.log("info", "Data saved successfully", "DataManager")
end

-- Keeps only what the script can use from saved or imported data: a hand edit, or a file from another
-- version, with the wrong kind of value (text for a number, a number for a list) broke every file load.
ShowMixer.data.clean = function(data)
    local function numbers(t, keys)
        for _, k in ipairs(keys) do if t[k] ~= nil and type(t[k]) ~= "number" then t[k] = nil end end
        return t
    end
    local function entries(t, fix)
        if type(t) ~= "table" then return nil end
        local out = {}
        for k, v in pairs(t) do
            if type(k) == "string" and type(v) == "table" then out[k] = fix(v) end
        end
        return out
    end
    return {
        episode_history = entries(data.episode_history, function(h)
            numbers(h, {"play_count", "last_played", "rating", "last_rated", "watch_time", "duration", "completion_percentage"})
            if h.tags ~= nil then
                local tags = {}
                for _, tag in ipairs(type(h.tags) == "table" and h.tags or {}) do
                    if type(tag) == "string" then table.insert(tags, tag) end
                end
                h.tags = tags
            end
            return h
        end),
        shows_database = entries(data.shows_database, function(show)
            if type(show.subtitle_lang) ~= "string" then show.subtitle_lang = nil end
            return numbers(show, {"subtitle_delay"})
        end),
        custom_tags = entries(data.custom_tags, function(tag) numbers(tag, {"count", "created"}); tag.count = tag.count or 0; return tag end),
        script_stats = type(data.script_stats) == "table" and numbers(data.script_stats, {"shuffle_count", "rating_count", "export_count"}) or nil,
        settings = type(data.settings) == "table" and data.settings or nil,
    }
end

ShowMixer.data.load_all = function()
    local path = ShowMixer.data.paths.settings
    local data = ShowMixer.data.load_json(path)
    if type(data) ~= "table" and ShowMixer.core.file_exists(path) then
        -- Unreadable (cut short by a crash mid-save, or a bad hand edit): the next save would write an empty
        -- history over it. Keep it aside and start from the newest backup instead.
        local aside = path .. ".unreadable_" .. os.date("%Y%m%d_%H%M%S")
        os.rename(path, aside)
        ShowMixer.core.log("warn", "Data file unreadable, kept as " .. aside, "DataManager")
        local backup_dir = utils.join_path(config_path, "backups")
        local latest = ShowMixer.core.list_backups(backup_dir)[1]
        data = latest and ShowMixer.data.load_json(utils.join_path(backup_dir, latest)) or nil
        if type(data) ~= "table" then data = nil end
        -- Shown by init in place of the "loaded" message, which would cover it straight away.
        state.load_warning = latest and data and ("ShowMixer: data file unreadable, restored backup " .. latest)
            or "ShowMixer: data file unreadable, starting fresh (old file kept)"
    end
    if data then
        local saved = data
        data = ShowMixer.data.clean(saved)
        data.conf_settings = saved.conf_settings
        if data.episode_history then
            state.episode_history = data.episode_history
        end
        if data.shows_database then
            state.shows_database = data.shows_database
        end
        if data.custom_tags then
            state.custom_tags = data.custom_tags
        end
        if type(data.settings) == "table" then
            -- A menu toggle lasts past a restart, but a value changed since in the conf file or on the
            -- command line wins (otherwise those edits were ignored for good once the data was saved).
            local base = type(data.conf_settings) == "table" and data.conf_settings or nil
            for _, key in ipairs(ShowMixer.data.saved_settings) do
                local unchanged = not base or base[key] == nil or base[key] == ShowMixer.data.conf_settings[key]
                if unchanged and type(data.settings[key]) == type(opts[key]) then opts[key] = data.settings[key] end
            end
        end
        if data.script_stats then
            state.shuffle_count = data.script_stats.shuffle_count or 0
            state.rating_count = data.script_stats.rating_count or 0
            state.export_count = data.script_stats.export_count or 0
        end
    end
    
    ShowMixer.core.log("info", "Data loaded successfully", "DataManager")
end

-- ============================================================================
-- TAGGING MODULE
-- ============================================================================

ShowMixer.tags = {}

ShowMixer.tags.add = function(episode, tag)
    if not episode or not tag then return false end
    
    if not state.episode_history[episode] then
        state.episode_history[episode] = {play_count = 0, last_played = 0}
    end
    
    if not state.episode_history[episode].tags then
        state.episode_history[episode].tags = {}
    end
    
    local tags = state.episode_history[episode].tags
    for _, existing_tag in ipairs(tags) do
        if existing_tag == tag then return false end
    end
    
    table.insert(tags, tag)
    
    if not state.custom_tags[tag] then
        state.custom_tags[tag] = {count = 0, created = os.time()}
    end
    state.custom_tags[tag].count = state.custom_tags[tag].count + 1
    
    return true
end

ShowMixer.tags.remove = function(episode, tag)
    if not episode or not tag then return false end
    
    local history = state.episode_history[episode]
    if not history or not history.tags then return false end
    
    for i, existing_tag in ipairs(history.tags) do
        if existing_tag == tag then
            table.remove(history.tags, i)
            if state.custom_tags[tag] then
                state.custom_tags[tag].count = math.max(0, state.custom_tags[tag].count - 1)
            end
            return true
        end
    end
    
    return false
end

ShowMixer.tags.get_predefined = function()
    return {"Action", "Comedy", "Drama", "Horror", "Thriller", "Romance", "Sci-Fi", "Fantasy", "Documentary", "Anime", "Classic", "Favorite", "Binge-worthy", "Relaxing", "Finale"}
end

ShowMixer.tags.filter_episodes = function(episodes, required_tags, excluded_tags)
    if not episodes then return {} end
    
    local filtered = {}
    for _, episode in ipairs(episodes) do
        local history = state.episode_history[episode]
        local episode_tags = (history and history.tags) or {}
        
        local include = true
        
        if required_tags and #required_tags > 0 then
            local has_required = false
            for _, req_tag in ipairs(required_tags) do
                for _, ep_tag in ipairs(episode_tags) do
                    if ep_tag == req_tag then
                        has_required = true
                        break
                    end
                end
                if has_required then break end
            end
            if not has_required then include = false end
        end
        
        if excluded_tags and #excluded_tags > 0 and include then
            for _, exc_tag in ipairs(excluded_tags) do
                for _, ep_tag in ipairs(episode_tags) do
                    if ep_tag == exc_tag then
                        include = false
                        break
                    end
                end
                if not include then break end
            end
        end
        
        if include then
            table.insert(filtered, episode)
        end
    end
    
    return filtered
end

-- ============================================================================
-- MULTI-SHOW MODULE
-- ============================================================================

ShowMixer.multishow = {
    consecutive_count = {},
    last_show = nil
}

ShowMixer.multishow.detect_all_shows = function(episodes)
    local shows = {}
    for _, episode in ipairs(episodes) do
        local show_info = ShowMixer.core.detect_show(episode)
        if show_info then
            local show_id = show_info.id
            if not shows[show_id] then
                shows[show_id] = {
                    name = show_info.show_name,
                    episodes = {},
                    count = 0
                }
                -- Don't overwrite a saved entry (and its subtitle preferences) with this scan's episode list.
                if not state.shows_database[show_id] then
                    state.shows_database[show_id] = {name = show_info.show_name, episodes = {}, count = 0, first_seen = os.time()}
                end
            end
            table.insert(shows[show_id].episodes, episode)
            shows[show_id].count = shows[show_id].count + 1
        end
    end
    return shows
end

ShowMixer.multishow.distribute_equal = function(episodes)
    if not opts.multi_show_mode then
        return ShowMixer.shuffle.smart(episodes)
    end
    
    local shows = ShowMixer.multishow.detect_all_shows(episodes)
    -- Files with no detected show still go in the mix, as a group of their own.
    local unknown = {}
    for _, episode in ipairs(episodes) do
        if not ShowMixer.core.detect_show(episode) then table.insert(unknown, episode) end
    end
    if #unknown > 0 then
        shows["\0unknown"] = {name = "Other", episodes = unknown, count = #unknown}
    end
    local show_keys = {}
    for show_id in pairs(shows) do
        table.insert(show_keys, show_id)
    end
    
    if #show_keys <= 1 then
        -- One show: shuffle it as with multi-show off (season spread when that's on), so recently
        -- played files aren't dropped from the playlist here when they wouldn't be there.
        return opts.season_spread and ShowMixer.shuffle.season_distribute(episodes) or ShowMixer.shuffle.smart(episodes)
    end
    
    local distributed = {}
    local show_indices = {}
    
    for _, show_id in ipairs(show_keys) do
        shows[show_id].episodes = ShowMixer.shuffle.array(shows[show_id].episodes)
        show_indices[show_id] = 1
    end
    
    -- Round-robin over the shows. The consecutive limit only passes a show's turn to the next show
    -- (no episode is dropped), and it is counted here, apart from what is playing now.
    local limit = opts.max_consecutive_same_show or 2
    local last_show, run = nil, 0
    local cycle = 1
    local function take(show_id)
        table.insert(distributed, shows[show_id].episodes[show_indices[show_id]])
        show_indices[show_id] = show_indices[show_id] + 1
        run = (show_id == last_show) and run + 1 or 1
        last_show = show_id
    end
    
    while true do
        local placed = false
        for step = 0, #show_keys - 1 do
            local i = (cycle + step - 1) % #show_keys + 1
            local show_id = show_keys[i]
            if show_indices[show_id] <= #shows[show_id].episodes and (show_id ~= last_show or run < limit) then
                take(show_id)
                cycle = i % #show_keys + 1
                placed = true
                break
            end
        end
        if not placed then
            -- Only the show at its limit has episodes left: they still go on the end.
            for _, show_id in ipairs(show_keys) do
                if show_indices[show_id] <= #shows[show_id].episodes then
                    take(show_id)
                    placed = true
                    break
                end
            end
        end
        if not placed then break end
    end
    
    return distributed
end

ShowMixer.multishow.can_add_episode = function(episode, show_id)
    if not opts.multi_show_mode then return true end
    
    local consecutive_limit = opts.max_consecutive_same_show or 2
    local current_count = ShowMixer.multishow.consecutive_count[show_id] or 0
    
    return current_count < consecutive_limit
end

ShowMixer.multishow.track_consecutive = function(show_id)
    if ShowMixer.multishow.last_show ~= show_id then
        for id in pairs(ShowMixer.multishow.consecutive_count) do
            ShowMixer.multishow.consecutive_count[id] = 0
        end
    end
    
    ShowMixer.multishow.consecutive_count[show_id] = (ShowMixer.multishow.consecutive_count[show_id] or 0) + 1
    ShowMixer.multishow.last_show = show_id
end

-- ============================================================================
-- TIME MANAGEMENT MODULE
-- ============================================================================

ShowMixer.time = {}

state.session_data = {
    start_time = 0,
    total_watched = 0,
    episodes_watched = 0,
    current_episode_start = 0,
    time_limit = 0,
    warning_shown = false
}

ShowMixer.time.start_session = function(time_limit_minutes)
    if not time_limit_minutes or time_limit_minutes <= 0 then
        time_limit_minutes = opts.available_time or 60
    end
    
    state.session_data.start_time = os.time()
    state.session_data.time_limit = time_limit_minutes * 60
    state.session_data.total_watched = 0
    state.session_data.episodes_watched = 0
    state.session_data.warning_shown = false
    
    if opts.show_osd_messages then
        mp.osd_message(string.format("Session started: %d minutes available", time_limit_minutes), opts.osd_duration)
    end
    
    ShowMixer.core.log("info", string.format("Time session started: %d minutes", time_limit_minutes), "TimeManager")
end

ShowMixer.time.get_session_remaining = function()
    if state.session_data.time_limit == 0 then return nil end
    
    local elapsed = os.time() - state.session_data.start_time
    local remaining = state.session_data.time_limit - elapsed
    return math.max(0, remaining)
end

ShowMixer.time.get_episode_duration = function(filepath)
    if not filepath then return nil end
    
    if state.episode_durations[filepath] then
        return state.episode_durations[filepath]
    end
    
    -- mpv's duration is the playing file's, so it only answers for that path.
    local duration = mp.get_property("path") == filepath and mp.get_property_number("duration")
    if duration and duration > 0 then
        state.episode_durations[filepath] = duration
        return duration
    end
    
    return nil
end

ShowMixer.time.estimate_episode_duration = function(filepath)
    local duration = ShowMixer.time.get_episode_duration(filepath)
    if duration then return duration end
    
    local history = state.episode_history[filepath]
    if history and history.duration then
        return history.duration
    end
    
    return 45 * 60
end

ShowMixer.time.fit_episodes_to_time = function(episodes, available_minutes)
    if not episodes or #episodes == 0 then return {} end
    
    local available_seconds = available_minutes * 60
    local fitted = {}
    local total_duration = 0
    local padding_per_episode = opts.pad_time * 60
    
    for _, episode in ipairs(episodes) do
        local duration = ShowMixer.time.estimate_episode_duration(episode)
        local episode_time = duration + padding_per_episode
        
        if total_duration + episode_time <= available_seconds then
            table.insert(fitted, episode)
            total_duration = total_duration + episode_time
        else
            break
        end
    end
    
    return fitted
end

ShowMixer.time.check_session_limit = function()
    if not opts.time_management or state.session_data.time_limit == 0 then return end
    
    local remaining = ShowMixer.time.get_session_remaining()
    if not remaining then return end
    
    local warning_threshold = opts.time_warning_threshold * 60
    
    if remaining <= warning_threshold and not state.session_data.warning_shown then
        state.session_data.warning_shown = true
        local mins = math.ceil(remaining / 60)
        mp.osd_message(string.format("Session ending in %d minutes", mins), opts.osd_duration * 2)
        ShowMixer.core.log("info", string.format("Session warning: %d minutes remaining", mins), "TimeManager")
    end
    
    if remaining <= 0 and opts.auto_end_session then
        ShowMixer.time.end_session()
    end
end

ShowMixer.time.end_session = function()
    if state.session_data.time_limit == 0 then return end
    
    local session_duration = os.time() - state.session_data.start_time
    local session_minutes = math.floor(session_duration / 60)
    
    mp.osd_message(string.format("Session ended after %d minutes\n%d episodes watched", session_minutes, state.session_data.episodes_watched), opts.osd_duration * 2)
    
    ShowMixer.core.log("info", string.format("Session ended: %d minutes, %d episodes", session_minutes, state.session_data.episodes_watched), "TimeManager")
    
    if opts.auto_end_session then
        mp.command("quit")
    end
    
    state.session_data = {
        start_time = 0,
        total_watched = 0,
        episodes_watched = 0,
        current_episode_start = 0,
        time_limit = 0,
        warning_shown = false
    }
end

ShowMixer.time.update_watch_time = function()
    local current_time = mp.get_property_number("time-pos", 0)
    local duration = mp.get_property_number("duration", 0)
    
    if state.current_episode and duration > 0 then
        if not state.episode_history[state.current_episode] then
            state.episode_history[state.current_episode] = {play_count = 0, last_played = 0}
        end
        
        state.episode_history[state.current_episode].duration = duration
        state.episode_history[state.current_episode].watch_time = current_time
        state.episode_history[state.current_episode].completion_percentage = (current_time / duration) * 100
        
        state.episode_durations[state.current_episode] = duration
    end
end

-- ============================================================================
-- EVENT HANDLERS
-- ============================================================================

ShowMixer.core.on_file_loaded = function()
    -- A file that isn't a detected episode must not keep the last one's ratings, tags and watch time.
    state.current_episode = nil
    state.skip_pending = nil
    local filepath = mp.get_property("path")
    if not filepath then return end
    
    local show_info = ShowMixer.core.detect_show(filepath)
    if show_info then
        state.current_episode = filepath
        state.current_show.name = show_info.show_name
        state.current_show.id = show_info.id
        
        if not state.episode_history[filepath] then
            state.episode_history[filepath] = {play_count = 0, last_played = 0}
        end
        
        -- The skip check needs when it was played before this load, and how much was watched then.
        local prev_played = state.episode_history[filepath].last_played or 0
        local h = state.episode_history[filepath]
        local watched = {watch_time = h.watch_time, duration = h.duration, completion_percentage = h.completion_percentage}
        state.episode_history[filepath].play_count = 
            (state.episode_history[filepath].play_count or 0) + 1
        state.episode_history[filepath].last_played = os.time()
        
        if not state.shows_database[show_info.id] then
            state.shows_database[show_info.id] = {
                name = show_info.show_name,
                episodes = {},
                count = 0,
                first_seen = os.time()
            }
        end
        
        ShowMixer.multishow.track_consecutive(show_info.id)
        
        if opts.time_management then
            state.session_data.current_episode_start = os.time()
            state.session_data.episodes_watched = state.session_data.episodes_watched + 1
            
            if state.session_data.time_limit == 0 and opts.session_time_limit > 0 then
                ShowMixer.time.start_session(opts.session_time_limit)
            end
        end
        
        if opts.auto_skip_recent then
            -- Checked once, when this file starts playing (the handler is registered once, below).
            state.skip_pending = {path = filepath, prev_played = prev_played, watched = watched}
        end
        
        if opts.auto_subtitle then
            ShowMixer.subtitle.auto_load(filepath)
            ShowMixer.subtitle.set_preferences(show_info.id)
        end
        
        ShowMixer.core.log("info", "Show detected: " .. show_info.show_name, "ShowDetection")
    end
end

ShowMixer.core.on_shutdown = function()
    ShowMixer.data.save_all()
    ShowMixer.core.log("info", "ShowMixer shutting down", "Core")
end

-- ============================================================================
-- MENU NAVIGATION
-- ============================================================================

-- Moves to the next enabled line in a direction, wrapping round; stays put when no line is enabled.
ShowMixer.menu.step = function(dir)
    local n = #menu_state.items
    local i = menu_state.current_index
    for _ = 1, n do
        i = (i - 1 + dir) % n + 1
        if menu_state.items[i].enabled then
            menu_state.current_index = i
            return
        end
    end
end

ShowMixer.menu.up = function()
    if not menu_state.active then return end
    ShowMixer.menu.step(-1)
    ShowMixer.menu.display()
end

ShowMixer.menu.down = function()
    if not menu_state.active then return end
    ShowMixer.menu.step(1)
    ShowMixer.menu.display()
end

ShowMixer.menu.select = function()
    if not menu_state.active or #menu_state.items == 0 then 
        ShowMixer.core.log("debug", "Menu select: menu not active or no items", "Menu")
        return 
    end
    
    local item = menu_state.items[menu_state.current_index]
    if not item or not item.enabled then 
        ShowMixer.core.log("debug", "Menu select: item not found or disabled", "Menu")
        return 
    end
    
    ShowMixer.core.log("debug", "Menu select: " .. (item.text or "unknown"), "Menu")
    
    -- Handle submenu navigation
    if item.submenu then
        if item.submenu == "main" then
            ShowMixer.menu.show_main()
        elseif item.submenu == "shuffle" then
            ShowMixer.menu.show_shuffle()
        elseif item.submenu == "playlist" then
            ShowMixer.menu.show_playlist()
        elseif item.submenu == "settings" then
            ShowMixer.menu.show_settings()
        elseif item.submenu == "stats" then
            ShowMixer.menu.show_stats()
        elseif item.submenu == "tags" then
            ShowMixer.menu.show_tags()
        elseif item.submenu == "advanced" then
            ShowMixer.menu.show_advanced()
        end
        return
    end
    
    -- Handle actions
    if item.action then
        if item.action == "quick_shuffle" then
            ShowMixer.menu.close()
            ShowMixer.core.quick_shuffle()
        elseif item.action == "smart_shuffle" then
            ShowMixer.menu.close()
            ShowMixer.core.quick_shuffle("smart")
        elseif item.action == "season_shuffle" then
            ShowMixer.menu.close()
            ShowMixer.core.quick_shuffle("season")
        elseif item.action == "weighted_shuffle" then
            ShowMixer.menu.close()
            ShowMixer.core.quick_shuffle("weighted")
        elseif item.action == "toggle_auto_skip" then
            opts.auto_skip_recent = not opts.auto_skip_recent
            ShowMixer.menu.show_shuffle()
        elseif item.action == "toggle_season_spread" then
            opts.season_spread = not opts.season_spread
            ShowMixer.menu.show_shuffle()
        elseif item.action == "toggle_auto_save" then
            opts.auto_save_playlists = not opts.auto_save_playlists
            ShowMixer.menu.show_playlist()
        elseif item.action == "save_playlist" then
            ShowMixer.menu.close()
            ShowMixer.core.save_current_playlist()
        elseif item.action == "toggle_osd" then
            opts.show_osd_messages = not opts.show_osd_messages
            ShowMixer.menu.show_settings()
        elseif item.action == "toggle_debug" then
            opts.debug = not opts.debug
            ShowMixer.menu.show_settings()
        elseif item.action == "toggle_time_management" then
            opts.time_management = not opts.time_management
            if opts.time_management and opts.session_time_limit > 0 then
                ShowMixer.time.start_session(opts.session_time_limit)
            end
            ShowMixer.core.sync_timers()
            ShowMixer.menu.show_settings()
        elseif item.action == "toggle_multi_show" then
            opts.multi_show_mode = not opts.multi_show_mode
            ShowMixer.menu.show_settings()
        elseif item.action == "episode_info" then
            ShowMixer.menu.close()
            ShowMixer.core.show_episode_info()
        elseif item.action == "rate_episode" then
            ShowMixer.menu.close()
            ShowMixer.rating.start_interface()
        elseif item.action == "quick_tag" and item.data then
            if state.current_episode then
                ShowMixer.tags.add(state.current_episode, item.data)
                mp.osd_message("Tag added: " .. item.data, opts.osd_duration)
                ShowMixer.data.save_all()
            end
            ShowMixer.menu.show_tags()
        elseif item.action == "export_data" then
            ShowMixer.menu.close()
            local filepath = ShowMixer.export.full_data()
            if filepath then
                mp.osd_message("Data exported successfully", opts.osd_duration)
            else
                mp.osd_message("Export failed", opts.osd_duration)
            end
        elseif item.action == "create_backup" then
            ShowMixer.menu.close()
            if ShowMixer.export.create_backup() then
                mp.osd_message("Backup created successfully", opts.osd_duration)
            else
                mp.osd_message("Backup failed", opts.osd_duration)
            end
        elseif item.action == "clear_cache" then
            ShowMixer.performance.cleanup_cache()
            mp.osd_message("Cache cleared", opts.osd_duration)
            ShowMixer.menu.show_advanced()
        elseif item.action == "diagnostics" then
            ShowMixer.menu.close()
            local diag = ShowMixer.error.diagnose_system()
            local diag_text = string.format("System Diagnostics:\n\nEpisodes: %d\nShows: %d\nMemory: %.1f KB\nConfig exists: %s\n\nPress ESC to close", 
                diag.episode_count, diag.show_count, diag.memory_usage, diag.config_exists and "Yes" or "No")
            mp.osd_message(diag_text, opts.osd_duration * 3)
        elseif item.action == "scan_directory" then
            ShowMixer.menu.close()
            mp.osd_message("Directory scan requires manual setup", opts.osd_duration)
        elseif item.action == "load_playlist" then
            ShowMixer.menu.close()
            mp.osd_message("Playlist loading requires manual file selection", opts.osd_duration)
        end
    end
end

ShowMixer.menu.close = function()
    if menu_state.timeout_timer then
        menu_state.timeout_timer:kill()
        menu_state.timeout_timer = nil
    end
    menu_state.active = false
    mp.osd_message("", 0.1)
    ShowMixer.input.sync()
end

ShowMixer.menu.toggle = function()
    if menu_state.active then
        ShowMixer.menu.close()
    else
        menu_state.active = true
        ShowMixer.input.sync()
        ShowMixer.menu.show_main()
    end
end

-- ============================================================================
-- CORE FUNCTIONALITY
-- ============================================================================

-- mode: nil uses the settings (multi-show, season spread, smart); "smart", "season" or "weighted" picks one.
ShowMixer.core.quick_shuffle = function(mode)
    if type(mode) ~= "string" then mode = nil end
    local playlist_count = mp.get_property_number("playlist-count", 0)
    if playlist_count <= 1 then
        mp.osd_message("Need more episodes to shuffle", opts.osd_duration)
        return
    end
    
    local episodes = {}
    for i = 0, playlist_count - 1 do
        local path = mp.get_property(string.format("playlist/%d/filename", i))
        if path then
            table.insert(episodes, path)
        end
    end
    
    local shuffled
    if mode == "smart" then
        shuffled = ShowMixer.shuffle.smart(episodes)
    elseif mode == "season" then
        shuffled = ShowMixer.shuffle.season_distribute(episodes, true)
    elseif mode == "weighted" then
        shuffled = ShowMixer.shuffle.weighted(episodes)
    elseif opts.multi_show_mode then
        shuffled = ShowMixer.multishow.distribute_equal(episodes)
    elseif opts.season_spread then
        shuffled = ShowMixer.shuffle.season_distribute(episodes)
    else
        shuffled = ShowMixer.shuffle.smart(episodes)
    end
    
    if opts.time_management and opts.available_time > 0 then
        shuffled = ShowMixer.time.fit_episodes_to_time(shuffled, opts.available_time)
        mp.osd_message(string.format("Time-fitted %d episodes for %d minutes", #shuffled, opts.available_time), opts.osd_duration)
    end
    
    -- Every episode was played recently, or none fits the time: keep the playlist as it is
    -- instead of clearing it down to the playing file.
    if #shuffled == 0 then
        mp.osd_message("No episodes to shuffle right now (all played recently or too long)", opts.osd_duration)
        return
    end
    
    -- playlist-clear keeps the playing file, so it stays first and isn't appended a second time.
    local pos = mp.get_property_number("playlist-pos", -1)
    local playing = pos >= 0 and mp.get_property(string.format("playlist/%d/filename", pos)) or nil
    mp.command("playlist-clear")
    for _, episode in ipairs(shuffled) do
        if playing and episode == playing then
            playing = nil
        else
            mp.commandv("loadfile", episode, "append-play")
        end
    end
    
    if opts.auto_save_playlists then
        local timestamp = os.date("%Y%m%d_%H%M%S")
        ShowMixer.playlist.save_m3u(shuffled, "shuffle_" .. timestamp)
    end
    
    mp.osd_message(string.format("Shuffled %d episodes (%s)", #shuffled, opts.multi_show_mode and "Multi-Show" or "Single-Show"), opts.osd_duration)
    ShowMixer.core.log("info", string.format("Quick shuffle completed: %d episodes", #shuffled), "Shuffle")
end

ShowMixer.core.show_episode_info = function()
    if not state.current_episode then
        mp.osd_message("No episode loaded", opts.osd_duration)
        return
    end
    
    local history = state.episode_history[state.current_episode] or {}
    local show_info = ShowMixer.core.detect_show(state.current_episode)
    
    local info_text = string.format([[
Episode Information:

Show: %s
Season: %s
Episode: %s
File: %s
Play Count: %d
Last Played: %s
Rating: %s
Tags: %s

Press ESC to close]], 
        state.current_show.name,
        show_info and show_info.season or "Unknown",
        show_info and show_info.episode or "Unknown",
        state.current_episode:match("([^/\\\\]+)$") or state.current_episode,
        history.play_count or 0,
        history.last_played and os.date("%Y-%m-%d %H:%M", history.last_played) or "Never",
        history.rating and string.rep("⭐", history.rating) or "Not rated",
        history.tags and table.concat(history.tags, ", ") or "None"
    )
    
    mp.osd_message(info_text, opts.osd_duration * 3)
end

ShowMixer.core.save_current_playlist = function()
    local playlist_count = mp.get_property_number("playlist-count", 0)
    if playlist_count == 0 then
        mp.osd_message("No playlist to save", opts.osd_duration)
        return
    end
    
    local episodes = {}
    for i = 0, playlist_count - 1 do
        local path = mp.get_property(string.format("playlist/%d/filename", i))
        if path then
            table.insert(episodes, path)
        end
    end
    
    local timestamp = os.date("%Y%m%d_%H%M%S")
    local filename = "manual_" .. timestamp
    
    if ShowMixer.playlist.save_m3u(episodes, filename) then
        mp.osd_message("Playlist saved: " .. filename .. ".m3u", opts.osd_duration)
    else
        mp.osd_message("Failed to save playlist", opts.osd_duration)
    end
end

ShowMixer.core.count_shows = function()
    local count = 0
    for _ in pairs(state.shows_database) do
        count = count + 1
    end
    return count
end

-- ============================================================================
-- RATING INTERFACE
-- ============================================================================

ShowMixer.rating.start_interface = function()
    if not state.current_episode then
        mp.osd_message("No episode loaded to rate", opts.osd_duration)
        return
    end
    
    state.rating_mode_active = true
    state.current_rating = state.episode_history[state.current_episode] and 
                          state.episode_history[state.current_episode].rating or 3
    
    ShowMixer.input.sync()
    ShowMixer.rating.display()
end

ShowMixer.rating.display = function()
    if not state.rating_mode_active then return end
    
    local stars = ""
    for i = 1, 5 do
        stars = stars .. (i <= state.current_rating and "⭐" or "☆")
    end
    
    local rating_text = string.format([[
Rate this episode:

%s

← → to change rating
Enter to save, Esc to cancel]], stars)
    
    mp.osd_message(rating_text, 30)
    -- Give the keys back when the prompt times out.
    if state.rating_timer then state.rating_timer:kill() end
    state.rating_timer = mp.add_timeout(30, function()
        state.rating_timer = nil
        state.rating_mode_active = false
        ShowMixer.input.sync()
    end)
end

ShowMixer.rating.update = function(delta)
    if not state.rating_mode_active then return end
    
    state.current_rating = math.max(1, math.min(5, state.current_rating + delta))
    ShowMixer.rating.display()
end

ShowMixer.rating.save = function()
    if not state.rating_mode_active then return end
    
    ShowMixer.rating.set(state.current_episode, state.current_rating)
    state.rating_mode_active = false
    if state.rating_timer then state.rating_timer:kill(); state.rating_timer = nil end
    ShowMixer.input.sync()
    
    mp.osd_message(string.format("Rated: %s", string.rep("⭐", state.current_rating)), opts.osd_duration)
    ShowMixer.data.save_all()
end

ShowMixer.rating.cancel = function()
    if not state.rating_mode_active then return end
    
    state.rating_mode_active = false
    if state.rating_timer then state.rating_timer:kill(); state.rating_timer = nil end
    ShowMixer.input.sync()
    mp.osd_message("Rating cancelled", opts.osd_duration)
end

-- ============================================================================
-- EXPORT/IMPORT MODULE
-- ============================================================================

ShowMixer.export = {}

ShowMixer.export.full_data = function()
    local export_data = {
        version = SCRIPT_VERSION,
        export_date = os.date("%Y-%m-%d %H:%M:%S"),
        episode_history = state.episode_history,
        shows_database = state.shows_database,
        custom_tags = state.custom_tags,
        episode_durations = state.episode_durations,
        script_stats = {
            shuffle_count = state.shuffle_count,
            rating_count = state.rating_count,
            export_count = state.export_count + 1,
            script_start_time = state.script_start_time
        },
        settings = {
            multi_show_mode = opts.multi_show_mode,
            time_management = opts.time_management,
            season_spread = opts.season_spread,
            auto_skip_recent = opts.auto_skip_recent,
            cooldown_episodes = opts.cooldown_episodes,
            skip_threshold = opts.skip_threshold,
            rating_influence = opts.rating_influence
        }
    }
    
    local timestamp = os.date("%Y%m%d_%H%M%S")
    local filename = "showmixer_export_" .. timestamp .. ".json"
    local filepath = utils.join_path(config_path, filename)
    
    if ShowMixer.data.save_json(filepath, export_data) then
        state.export_count = state.export_count + 1
        ShowMixer.core.log("info", "Full data export completed: " .. filename, "Export")
        return filepath
    end
    
    return nil
end

ShowMixer.export.create_backup = function()
    local backup_data = {
        episode_history = state.episode_history,
        shows_database = state.shows_database,
        custom_tags = state.custom_tags,
        backup_date = os.date("%Y-%m-%d %H:%M:%S"),
        version = SCRIPT_VERSION
    }
    
    local timestamp = os.date("%Y%m%d_%H%M%S")
    local filename = "backup_" .. timestamp .. ".json"
    local filepath = utils.join_path(utils.join_path(config_path, "backups"), filename)
    
    ShowMixer.core.create_directory(utils.join_path(config_path, "backups"))
    
    if ShowMixer.data.save_json(filepath, backup_data) then
        ShowMixer.export.cleanup_old_backups()
        ShowMixer.core.log("info", "Backup created: " .. filename, "Backup")
        return true
    end
    
    return false
end

ShowMixer.export.cleanup_old_backups = function()
    local backup_dir = utils.join_path(config_path, "backups")
    local max_backups = opts.max_backups or 5
    
    local backup_files = ShowMixer.core.list_backups(backup_dir)
    
    for i = max_backups + 1, #backup_files do
        local file_to_delete = utils.join_path(backup_dir, backup_files[i])
        os.remove(file_to_delete)
        ShowMixer.core.log("debug", "Deleted old backup: " .. backup_files[i], "Backup")
    end
end

ShowMixer.import = {}

ShowMixer.import.validate_data = function(data)
    if not data then return false, "No data provided" end
    if type(data) ~= "table" then return false, "Invalid data format" end
    
    local required_fields = {"episode_history", "shows_database"}
    for _, field in ipairs(required_fields) do
        if not data[field] then
            return false, "Missing required field: " .. field
        end
    end
    
    return true, "Data validation passed"
end

ShowMixer.import.merge_data = function(import_data, overwrite)
    local valid, error_msg = ShowMixer.import.validate_data(import_data)
    if not valid then
        ShowMixer.core.log("error", "Import validation failed: " .. error_msg, "Import")
        return false
    end
    import_data = ShowMixer.data.clean(import_data)
    
    ShowMixer.export.create_backup()
    
    if overwrite then
        state.episode_history = import_data.episode_history or {}
        state.shows_database = import_data.shows_database or {}
        state.custom_tags = import_data.custom_tags or {}
    else
        for episode, history in pairs(import_data.episode_history or {}) do
            if not state.episode_history[episode] then
                state.episode_history[episode] = history
            end
        end
        
        for show_id, show_data in pairs(import_data.shows_database or {}) do
            if not state.shows_database[show_id] then
                state.shows_database[show_id] = show_data
            end
        end
        
        for tag, tag_data in pairs(import_data.custom_tags or {}) do
            if not state.custom_tags[tag] then
                state.custom_tags[tag] = tag_data
            end
        end
    end
    
    if import_data.settings and not overwrite then
        for setting, value in pairs(import_data.settings) do
            -- Same type only: a text value in a number setting would break the arithmetic later.
            if opts[setting] ~= nil and type(value) == type(opts[setting]) then
                opts[setting] = value
            end
        end
        ShowMixer.config.validate()
    end
    
    ShowMixer.data.save_all()
    ShowMixer.core.log("info", "Data import completed successfully", "Import")
    return true
end

ShowMixer.import.from_file = function(filepath)
    if not ShowMixer.core.file_exists(filepath) then
        ShowMixer.core.log("error", "Import file not found: " .. filepath, "Import")
        return false
    end
    
    local import_data = ShowMixer.data.load_json(filepath)
    if not import_data then
        ShowMixer.core.log("error", "Failed to read import file: " .. filepath, "Import")
        return false
    end
    
    return ShowMixer.import.merge_data(import_data, false)
end

-- ============================================================================
-- ADVANCED FILTERING MODULE
-- ============================================================================

ShowMixer.filter = {}

ShowMixer.filter.by_rating_range = function(episodes, min_rating, max_rating)
    if not episodes or min_rating > max_rating then return {} end
    
    local filtered = {}
    for _, episode in ipairs(episodes) do
        local history = state.episode_history[episode]
        local rating = (history and history.rating) or 0
        
        if rating >= min_rating and rating <= max_rating then
            table.insert(filtered, episode)
        end
    end
    
    return filtered
end

ShowMixer.filter.by_duration = function(episodes, min_minutes, max_minutes)
    if not episodes then return {} end
    
    local min_seconds = min_minutes * 60
    local max_seconds = max_minutes * 60
    local filtered = {}
    
    for _, episode in ipairs(episodes) do
        local duration = ShowMixer.time.estimate_episode_duration(episode)
        
        if duration >= min_seconds and duration <= max_seconds then
            table.insert(filtered, episode)
        end
    end
    
    return filtered
end

ShowMixer.filter.by_watch_status = function(episodes, status)
    if not episodes then return {} end
    
    local filtered = {}
    for _, episode in ipairs(episodes) do
        local history = state.episode_history[episode]
        local completion = (history and history.completion_percentage) or 0
        
        local episode_status
        if not history or history.play_count == 0 then
            episode_status = "unwatched"
        elseif completion >= 90 then
            episode_status = "completed"
        else
            episode_status = "in_progress"
        end
        
        if episode_status == status then
            table.insert(filtered, episode)
        end
    end
    
    return filtered
end

ShowMixer.filter.by_date_range = function(episodes, start_date, end_date)
    if not episodes then return {} end
    
    local filtered = {}
    for _, episode in ipairs(episodes) do
        local history = state.episode_history[episode]
        local last_played = (history and history.last_played) or 0
        
        if last_played >= start_date and last_played <= end_date then
            table.insert(filtered, episode)
        end
    end
    
    return filtered
end

ShowMixer.filter.combine_filters = function(episodes, filters)
    if not episodes or not filters then return episodes end
    
    local result = episodes
    
    for filter_type, filter_params in pairs(filters) do
        if filter_type == "rating" and filter_params.min and filter_params.max then
            result = ShowMixer.filter.by_rating_range(result, filter_params.min, filter_params.max)
        elseif filter_type == "duration" and filter_params.min and filter_params.max then
            result = ShowMixer.filter.by_duration(result, filter_params.min, filter_params.max)
        elseif filter_type == "status" and filter_params.status then
            result = ShowMixer.filter.by_watch_status(result, filter_params.status)
        elseif filter_type == "tags" then
            result = ShowMixer.tags.filter_episodes(result, filter_params.required, filter_params.excluded)
        end
    end
    
    return result
end

-- ============================================================================
-- SUBTITLE MANAGEMENT MODULE
-- ============================================================================

ShowMixer.subtitle = {}

ShowMixer.subtitle.auto_load = function(filepath)
    if not opts.auto_subtitle or not filepath then return end
    
    local base_path = filepath:match("(.+)%.[^%.]+$")
    if not base_path then return end
    
    local subtitle_extensions = {"srt", "ass", "ssa", "vtt", "sub"}
    local preferred_langs = {opts.subtitle_lang, "eng", "en", "english"}
    
    for _, lang in ipairs(preferred_langs) do
        for _, ext in ipairs(subtitle_extensions) do
            local subtitle_file = base_path .. "." .. lang .. "." .. ext
            if ShowMixer.core.file_exists(subtitle_file) then
                mp.commandv("sub-add", subtitle_file)
                ShowMixer.core.log("info", "Subtitle loaded: " .. subtitle_file, "Subtitle")
                return subtitle_file
            end
        end
    end
    
    for _, ext in ipairs(subtitle_extensions) do
        local subtitle_file = base_path .. "." .. ext
        if ShowMixer.core.file_exists(subtitle_file) then
            mp.commandv("sub-add", subtitle_file)
            ShowMixer.core.log("info", "Subtitle loaded: " .. subtitle_file, "Subtitle")
            return subtitle_file
        end
    end
    
    return nil
end

ShowMixer.subtitle.set_preferences = function(show_id)
    if not show_id or not state.shows_database[show_id] then return end
    
    local show_data = state.shows_database[show_id]
    if show_data.subtitle_lang then
        mp.set_property("sub-lang", show_data.subtitle_lang)
        ShowMixer.core.log("debug", "Set subtitle language: " .. show_data.subtitle_lang, "Subtitle")
    end
    
    if show_data.subtitle_delay then
        mp.set_property("sub-delay", show_data.subtitle_delay)
        ShowMixer.core.log("debug", "Set subtitle delay: " .. show_data.subtitle_delay, "Subtitle")
    end
end

ShowMixer.subtitle.search_directory = function(directory, filename)
    if not directory or not filename then return {} end
    
    local found_subtitles = {}
    local base_name = filename:match("(.+)%.[^%.]+$") or filename
    
    -- Only subtitles whose name contains this episode's name (plain text match, no patterns).
    local wanted = base_name:lower()
    for _, file in ipairs(ShowMixer.core.list_dir(directory, "files")) do
        local lower = file:lower()
        local ext = lower:match("%.([^%.]+)$")
        if (ext == "srt" or ext == "ass" or ext == "vtt") and lower:find(wanted, 1, true) then
            table.insert(found_subtitles, utils.join_path(directory, file))
        end
    end
    
    return found_subtitles
end

-- ============================================================================
-- PERFORMANCE OPTIMIZATION MODULE
-- ============================================================================

ShowMixer.performance = {}

ShowMixer.performance.cleanup_cache = function()
    local max_cache_size = opts.max_cache_size or 1000
    local current_time = os.time()
    local cache_timeout = opts.cache_timeout or 600
    
    local cleaned = 0
    
    for filepath, cache_data in pairs(state.file_cache) do
        if cache_data.timestamp and (current_time - cache_data.timestamp) > cache_timeout then
            state.file_cache[filepath] = nil
            cleaned = cleaned + 1
        end
    end
    
    local cache_count = 0
    for _ in pairs(state.file_cache) do
        cache_count = cache_count + 1
    end
    
    if cache_count > max_cache_size then
        local cache_items = {}
        for filepath, cache_data in pairs(state.file_cache) do
            table.insert(cache_items, {path = filepath, timestamp = cache_data.timestamp or 0})
        end
        
        table.sort(cache_items, function(a, b) return a.timestamp < b.timestamp end)
        
        local to_remove = cache_count - max_cache_size
        for i = 1, to_remove do
            state.file_cache[cache_items[i].path] = nil
            cleaned = cleaned + 1
        end
    end
    
    if cleaned > 0 then
        ShowMixer.core.log("debug", "Cache cleanup: removed " .. cleaned .. " items", "Performance")
    end
end

ShowMixer.performance.optimize_memory = function()
    if opts.performance_mode then
        collectgarbage("collect")
        ShowMixer.performance.cleanup_cache()
        
        local memory_kb = collectgarbage("count")
        ShowMixer.core.log("debug", "Memory usage: " .. math.floor(memory_kb) .. " KB", "Performance")
    end
end

ShowMixer.performance.cache_episode_data = function(filepath, data)
    if not filepath or not data then return end
    
    state.file_cache[filepath] = {
        data = data,
        timestamp = os.time()
    }
end

ShowMixer.performance.get_cached_data = function(filepath)
    if not filepath then return nil end
    
    local cache_entry = state.file_cache[filepath]
    if not cache_entry then return nil end
    
    local current_time = os.time()
    local cache_timeout = opts.cache_timeout or 600
    
    if (current_time - cache_entry.timestamp) > cache_timeout then
        state.file_cache[filepath] = nil
        return nil
    end
    
    return cache_entry.data
end

-- ============================================================================
-- ENHANCED ERROR HANDLING MODULE
-- ============================================================================

ShowMixer.error = {}

ShowMixer.error.handle_data_corruption = function()
    ShowMixer.core.log("error", "Data corruption detected, attempting recovery", "ErrorHandler")
    
    local backup_dir = utils.join_path(config_path, "backups")
    do
        local latest_backup = ShowMixer.core.list_backups(backup_dir)[1]
        if latest_backup then
            local backup_path = utils.join_path(backup_dir, latest_backup)
            if ShowMixer.import.from_file(backup_path) then
                mp.osd_message("Data recovered from backup: " .. latest_backup, opts.osd_duration * 2)
                ShowMixer.core.log("info", "Successfully recovered from backup: " .. latest_backup, "ErrorHandler")
                return true
            end
        end
    end
    
    ShowMixer.core.log("error", "Failed to recover from backup, using default state", "ErrorHandler")
    ShowMixer.error.reset_to_defaults()
    return false
end

ShowMixer.error.reset_to_defaults = function()
    state.episode_history = {}
    state.shows_database = {}
    state.custom_tags = {}
    state.episode_durations = {}
    
    ShowMixer.data.save_all()
    mp.osd_message("ShowMixer reset to default state", opts.osd_duration)
    ShowMixer.core.log("info", "Reset to default state completed", "ErrorHandler")
end

ShowMixer.error.diagnose_system = function()
    local diagnostics = {
        config_exists = ShowMixer.core.file_exists(ShowMixer.data.paths.settings),
        shows_db_exists = ShowMixer.core.file_exists(ShowMixer.data.paths.shows),
        config_writable = ShowMixer.core.create_directory(config_path),
        episode_count = 0,
        show_count = 0,
        memory_usage = collectgarbage("count")
    }
    
    for _ in pairs(state.episode_history) do
        diagnostics.episode_count = diagnostics.episode_count + 1
    end
    
    for _ in pairs(state.shows_database) do
        diagnostics.show_count = diagnostics.show_count + 1
    end
    
    return diagnostics
end

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

-- Periodic timers, kept so a setting toggled later can start or stop them.
ShowMixer.core.timers = {}
ShowMixer.core.sync_timers = function()
    local timers = ShowMixer.core.timers
    local function want(name, on, interval, fn)
        if on and not timers[name] then
            timers[name] = mp.add_periodic_timer(interval, fn)
        elseif not on and timers[name] then
            timers[name]:kill()
            timers[name] = nil
        end
    end
    want("backup", opts.backup_on_changes and opts.auto_backup_interval > 0, opts.auto_backup_interval * 60, ShowMixer.export.create_backup)
    want("session", opts.time_management, 30, ShowMixer.time.check_session_limit)
    -- Watch time feeds auto-skip and watch status, so it is tracked with or without time management.
    want("watch", true, 10, ShowMixer.time.update_watch_time)
    want("memory", opts.performance_mode, opts.memory_cleanup_interval or 300, ShowMixer.performance.optimize_memory)
end

ShowMixer.core.init = function()
    ShowMixer.core.log("info", string.format("ShowMixer %s starting...", SCRIPT_VERSION), "Core")
    
    ShowMixer.core.create_directory(config_path)
    ShowMixer.config.validate()
    ShowMixer.data.load_all()
    ShowMixer.config.validate()
    
    menu_state.active = false
    
    if not state.custom_tags then
        state.custom_tags = {}
    end
    
    if not state.skip_stats then
        state.skip_stats = {
            consecutive_skips = 0,
            total_skips = 0,
            last_skip_time = 0
        }
    end
    
    if not state.session_data then
        state.session_data = {
            start_time = 0,
            total_watched = 0,
            episodes_watched = 0,
            current_episode_start = 0,
            time_limit = 0,
            warning_shown = false
        }
    end
    
    ShowMixer.core.sync_timers()
    
    local current_file = mp.get_property("path")
    if current_file then
        ShowMixer.core.on_file_loaded()
    end
    
    ShowMixer.core.log("info", "ShowMixer initialization complete", "Core")
    
    if state.load_warning then
        mp.osd_message(state.load_warning, opts.osd_duration * 2)
    elseif opts.show_osd_messages then
        mp.osd_message(string.format("ShowMixer %s loaded! Press '%s' for menu", SCRIPT_VERSION, opts.menu_key), 3)
    end
end

-- ============================================================================
-- EVENT REGISTRATION
-- ============================================================================

-- Register MPV event handlers
mp.register_event("file-loaded", ShowMixer.core.on_file_loaded)
mp.register_event("shutdown", ShowMixer.core.on_shutdown)
mp.register_event("playback-restart", ShowMixer.skip.on_playback_restart)

-- Register key bindings
mp.add_key_binding(opts.menu_key, "showmixer-menu", ShowMixer.menu.toggle)
mp.add_key_binding(opts.quick_shuffle_key, "showmixer-quick-shuffle", ShowMixer.core.quick_shuffle)
mp.add_key_binding(opts.rating_key, "showmixer-rate", ShowMixer.rating.start_interface)
mp.add_key_binding(opts.info_key, "showmixer-info", ShowMixer.core.show_episode_info)
mp.add_key_binding(opts.notes_key, "showmixer-notes", function()
    if state.current_episode then
        ShowMixer.tags.add(state.current_episode, "Note")
        mp.osd_message("Note marker added", opts.osd_duration)
        ShowMixer.data.save_all()
    end
end)

-- Menu and rating keys: forced bindings only while the menu or the rating prompt is open,
-- so the arrows, Enter and Esc keep doing their usual mpv jobs the rest of the time.
ShowMixer.input = {bound = {}}
ShowMixer.input.keys = {
    {"UP", "showmixer-menu-up", function() ShowMixer.menu.up() end, "menu", {repeatable = true}},
    {"DOWN", "showmixer-menu-down", function() ShowMixer.menu.down() end, "menu", {repeatable = true}},
    {"LEFT", "showmixer-rating-down", function() ShowMixer.rating.update(-1) end, "rating"},
    {"RIGHT", "showmixer-rating-up", function() ShowMixer.rating.update(1) end, "rating"},
    {"ENTER", "showmixer-enter", function()
        if state.rating_mode_active then
            ShowMixer.rating.save()
        elseif menu_state.active then
            ShowMixer.menu.select()
        end
    end, "any"},
    {"ESC", "showmixer-escape", function()
        if state.rating_mode_active then
            ShowMixer.rating.cancel()
        elseif menu_state.active then
            -- Back to the main menu from a submenu, close from the main menu.
            if menu_state.level ~= "main" then ShowMixer.menu.show_main() else ShowMixer.menu.close() end
        end
    end, "any"},
}
ShowMixer.input.sync = function()
    local menu_on, rating_on = menu_state.active, state.rating_mode_active
    for _, k in ipairs(ShowMixer.input.keys) do
        local want = (k[4] == "menu" and menu_on) or (k[4] == "rating" and rating_on) or (k[4] == "any" and (menu_on or rating_on))
        if want and not ShowMixer.input.bound[k[2]] then
            mp.add_forced_key_binding(k[1], k[2], k[3], k[5])
            ShowMixer.input.bound[k[2]] = true
        elseif not want and ShowMixer.input.bound[k[2]] then
            mp.remove_key_binding(k[2])
            ShowMixer.input.bound[k[2]] = nil
        end
    end
end

-- ============================================================================
-- SCRIPT STARTUP
-- ============================================================================

-- Initialize ShowMixer
ShowMixer.core.init()

-- Export module for debugging/development
return ShowMixer