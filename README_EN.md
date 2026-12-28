# macOS Screen Sharing Input Method Sync

> **For:** Apple Mac, MacBook Air, MacBook Pro, Mac mini, iMac, Mac Studio, Mac Pro  
> **Keywords:** macOS, Screen Sharing, Input Method, IME, VNC, Hammerspoon

Sync input method between local and remote Mac when using Screen Sharing.

## ⚠️ Check if you need this tool

Newer macOS Screen Sharing has a built-in "Sync Keyboard Language" feature.

Please check: **Screen Sharing App → Settings**, see if this option exists.

- ✅ **Option exists** → Try the built-in feature first. If it works, you don't need this tool
- ⚠️ **Enabled but not working** (e.g. Zhuyin is selected but English letters come out) → Turn the built-in option off and use this tool. Don't run both at once
- ❌ **Option not found** → Your macOS version is older, please use this tool

**This tool is for:**
- Local or remote Mac running older macOS without built-in sync feature
- Newer macOS where the built-in sync does not work properly

## Problem

When using macOS built-in Screen Sharing, input method behaves like this:

| Local Input | Remote Input | Actual Output |
|-------------|--------------|---------------|
| English | Zhuyin | English ❌ |
| Zhuyin | English | Zhuyin ❌ |
| Zhuyin | Zhuyin | Zhuyin ✅ |

This happens because Screen Sharing sends "processed characters" instead of raw keystrokes.

## Features

- ✅ **Exact Sync** — Selects a specific input method and checks that the switch happened
- ✅ **Automatic Mode** — Picks a mode from the remote macOS version and macism; you can also set it by hand
- ✅ **SSH ControlMaster Acceleration** — Only 10-50ms latency
- ✅ **Focus-aware** — Only triggers when Screen Sharing window is focused
- ✅ **Auto-detect New Hosts** — Enter the SSH info on first connection, remembered afterwards
- ✅ **Waits While Locked** — Catches up once the remote Mac is unlocked
- ✅ **Menubar Control** — Pause/resume, add/edit/delete hosts

## Sync Modes

The default is **Automatic**, so there is normally nothing to set. The first time you click into a host's window, the tool checks the remote over SSH and picks a mode:

| Remote Mac | Mode Used |
|------------|-----------|
| macOS 11 or later, with macism | 🎯 macism |
| macOS 10.x, with macism | 🖥️ Remote only |
| No working macism | 🔄 Toggle |

| Mode | Icon | Description | Remote Requirement |
|------|------|-------------|-------------------|
| **macism** | 🎯 | Switches both sides to the same input method | SSH + Accessibility permission + macism |
| **Remote only** | 🖥️ | Local stays English; switching input inside the window only switches the remote. Switch again to return to English | SSH + macism |
| **Toggle** | 🔄 | Sends Ctrl+Space; align both sides by hand first | SSH + Accessibility permission |

**Why "Remote only" for older systems?** In our tests from macOS 27.2 to 10.14.6, nothing could be typed while the local input was Zhuyin. Keeping the local side in English and switching only the remote worked. In this mode the local menubar always shows English, so check the input icon on the remote screen.

**Tested with:** Only macOS 10.14.6 and 27.2 have been tested as the remote. Other versions are not guaranteed. If typing doesn't work, choose another mode from menubar ⌨️ → host → ⚙️ Advanced.

## Requirements

**Local (Control Mac):**
- macOS 10.15 or later
- Homebrew
- Hammerspoon

**Remote (Controlled Mac):**
- macOS 10.14 or later
- SSH (Remote Login) enabled
- Accessibility permission granted

---

## Installation

### Step 1: Remote Setup (On the controlled Mac)

#### 1. Enable SSH (Remote Login)

```
System Preferences → Sharing → Check "Remote Login"
```

Note the connection info, e.g., `ssh user@192.168.1.100`

#### 2. Grant Accessibility Permission

SSH-executed AppleScript needs accessibility permission:

```
System Preferences → Security & Privacy → Privacy → Accessibility
```

1. Click 🔒 to unlock
2. Click "+" and add `/usr/bin/osascript`
   - Press `Cmd+Shift+G` and enter `/usr/bin/`
   - Select `osascript`

Or add "Terminal" app (/Applications/Utilities/Terminal.app).

#### 3. Test Accessibility Permission

Run this on the remote Mac:

```bash
osascript -e 'tell application "System Events" to key code 49 using control down'
```

If input method switches, permission is set correctly.

---

### Step 2: Local Setup (On the control Mac)

#### 1. Install Hammerspoon

```bash
brew install --cask hammerspoon
```

#### 2. Download Configuration

```bash
mkdir -p ~/.hammerspoon
curl -o ~/.hammerspoon/init.lua https://raw.githubusercontent.com/taigadit/mac-screen-sharing-input-sync/main/init.lua
```

#### 3. Grant Hammerspoon Permission

1. Open Hammerspoon
2. Go to "System Settings → Privacy & Security → Accessibility"
3. Allow Hammerspoon

#### 4. Setup SSH Passwordless Login

```bash
# Generate key (if not already done)
ssh-keygen -t ed25519

# Copy to remote (enter password once)
ssh-copy-id user@remote-IP
```

Verify passwordless login:

```bash
ssh user@remote-IP "echo ok"
```

If it shows `ok` without password prompt, it's working.

#### 5. Test Remote Input Switch

```bash
ssh user@remote-IP "osascript -e 'tell application \"System Events\" to key code 49 using control down'"
```

If remote input method switches, everything is set up correctly!

#### 6. Setup SSH ControlMaster (Recommended)

```bash
mkdir -p ~/.ssh/sockets
```

Edit `~/.ssh/config`, add:

```
Host *
    ControlMaster auto
    ControlPath ~/.ssh/sockets/%r@%h-%p
    ControlPersist 600
```

Set permissions:

```bash
chmod 600 ~/.ssh/config
```

This reduces latency from 200-500ms to 10-50ms.

#### 7. Load Hammerspoon Config

Click Hammerspoon icon (🔨) in menubar → Reload Config

---

### Step 3 (Optional): Install macism on Remote

Recommended for exact sync. On macOS 10.15 or later:

```bash
ssh user@remote-IP
brew tap laishulu/homebrew
brew install macism
```

After installing, click ⌨️ in the menubar → Reload so the mode is detected again.

**Note:** On macOS 10.14 (Mojave), macism cannot be installed with Homebrew and has to be built from [source](https://github.com/laishulu/macism). Without macism, Toggle mode is used.

---

## Usage

1. **Open Screen Sharing** and connect to remote Mac
2. **Click into the Screen Sharing window** (make it focused)
3. **Switch local input method**
4. Remote will sync automatically!

### First Connection

First time will show a dialog:
1. Enter SSH connection info (e.g., `user@192.168.1.100`)
2. The sync mode is detected automatically
3. Settings are saved automatically

### Toggle Mode Note

Toggle mode uses Ctrl+Space, which only toggles between inputs.

**Important:** Manually align both sides first (both English or both Zhuyin), then they'll stay synced.

If they ever get out of step, pause sync from the menubar, set both sides to the same input, then resume.

### Menubar Control

⌨️ icon appears in menubar. Click to:
- ✅ View sync status
- ⏸️ Pause/resume sync
- 📋 Manage host list
- ➕ Add host
- ⚙️ Advanced: set the sync mode by hand

---

## FAQ

### Q: Remote not responding?

1. Check SSH passwordless login:
   ```bash
   ssh user@remote-IP "echo ok"
   ```

2. Check accessibility permission on remote:
   ```bash
   ssh user@remote-IP "osascript -e 'tell application \"System Events\" to key code 49 using control down'"
   ```

3. Make sure Screen Sharing window is focused

### Q: Input methods misaligned?

- **macism / Remote only**: Selects a specific input method, no manual alignment needed
- **Toggle mode**: Manually align first, then they'll stay synced

### Q: macism installation failed?

Installing with Homebrew requires macOS 10.15 (Catalina) or later. On Mojave (10.14), build it from source or use Toggle mode.

### Q: High latency?

Setup SSH ControlMaster (see installation steps) to reduce latency from 200-500ms to 10-50ms.

---

## License

MIT License

---

**Developed by [Dajiade Co., Ltd.](https://www.dajiade.com)** (taigadit)
