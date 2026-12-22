# Hyprland Desktop

[Hyprland](https://hypr.land) is a tiling Wayland compositor. Manjikaze can install it as an alternative to GNOME, with everything you'd expect from a desktop: an app launcher with search, a top bar, notifications with quick settings, settings apps for Wi-Fi, VPN, Bluetooth, sound and displays, a lock screen and idle handling. The setup takes a lot of inspiration from [Omarchy](https://omarchy.org).

GNOME stays installed. You choose the desktop on the login screen and can switch back any time.

## Installation

1. Run `manjikaze` and choose **Setup → Choose optional apps → hyprland**, or **Configuration → Hyprland desktop**.
2. Pick which desktop starts when you log in.
3. Log out or reboot. With automatic login (the default with disk encryption) the chosen desktop starts right away.

To pick a desktop on the login screen, click your name: the gear icon next to **Sign In** offers **Hyprland (uwsm-managed)** and **GNOME**. With a YubiKey inserted, the login screen signs you in without asking for a password and you never see the gear, so remove the key first. The desktop you pick there becomes the default for automatic login.

Run **Configuration → Hyprland desktop** again at any time to update the configuration files or to change the default desktop. Files you changed yourself are only replaced after you confirm, and a backup is kept. The top bar and quick settings are built from extensions instead; see [Top bar and quick settings](#top-bar-and-quick-settings).

## First Steps

| Shortcut | Action |
|----------|--------|
| `Super + Space` | Search apps, files, calculator, emoji, clipboard and the web |
| `Super + K` | Searchable list of all keyboard shortcuts |
| `Super + I` | Settings: Wi-Fi, VPN, Bluetooth, sound, displays, appearance |
| `Super + Esc` | Power menu: lock, suspend, log out, restart, shut down |
| `Super + N` | Notifications and quick settings |

The bar at the top works with the mouse too. The status icons on the right sit together in one button, like GNOME's system menu: click it for quick settings (Wi-Fi, Bluetooth, microphone, Stay awake, VPN, lock, power, volume) and notifications. Right-click the network, Bluetooth or volume icon to go straight to Wi-Fi networks, Bluetooth devices or sound devices, and scroll on the volume icon to change the volume. Icons with nothing to report stay hidden: the keyboard layout appears with more than one layout, Bluetooth while a device is connected, the bell when there are notifications or Do not disturb is on. Click the clock for a month calendar with week numbers; a click anywhere else or `Esc` closes it.

When an app shares your screen or captures microphone audio through PipeWire, a red indicator appears in the top bar. Hover over the screen or microphone icon to see which app is using it. Each icon disappears when its capture ends.

## Keyboard Shortcuts

The most used shortcuts are below; `Super + K` always shows the complete, current list.

### Applications

| Shortcut | Action |
|----------|--------|
| `Super + Enter` | Terminal |
| `Super + Alt + Enter` | Terminal with Zellij (when Zellij is installed) |
| `Super + Ctrl + Enter` | Herdr (when Herdr is installed) |
| `Super + E` | Files, as a floating window like in GNOME (`Super + T` tiles it) |
| `Super + W` | Browser (your default browser) |
| `Super + C` | Code editor (Cursor, or VS Code) |
| `Super + Shift + S` | Slack (focuses it when it's already open) |
| `Super + Shift + D` | DBeaver |
| `Ctrl + Shift + Esc` | System monitor |

### Windows

| Shortcut | Action |
|----------|--------|
| `Super + Q` / `Alt + F4` | Close window |
| `Super + ←/→/↑/↓` | Move focus |
| `Super + Shift + ←/→/↑/↓` | Move window |
| `Super + Ctrl + ←/→/↑/↓` | Resize window |
| `Super + Shift + Ctrl + ←/→` | Move window to the monitor on the left/right |
| `Super + F` | Fullscreen |
| `Super + M` | Maximize |
| `Super + T` | Toggle floating |
| `Super + O` | Pop out: float the window and keep it on top (video calls) |
| `Super + G` | Group windows as tabs, `Super + Alt + ←/→` switches tabs |
| `Super + J` | Toggle split direction |
| `Super + Alt + L` | Switch this workspace between tiling and scrolling (windows as side-by-side columns, nice on wide screens) |
| `Super + drag` | Move window with the mouse, right button resizes |
| `Alt + Tab` | Next window |

Focus follows the mouse. When an app asks for focus, for example the browser when you click a link in Slack, its window comes to the front and the pointer moves along. Two kinds of apps would keep you from getting away, so they're handled differently:

- An app that pulls focus back right after you move away from it, like a dialog that won't let go, doesn't get it: its workspace turns red in the bar instead. While it keeps asking, that's all it gets, until it has been quiet for 10 seconds.
- An app that closes a window and opens the next one while you work in another app, like a browser opening a window for every Playwright test, opens it without focus on the workspace of the window it closed. You can keep working, or switch to another workspace, while the tests run.

To turn this off, set `manjikaze_focus_guard = false` before `require("manjikaze")` in your configuration.

### Workspaces

| Shortcut | Action |
|----------|--------|
| `Super + 1` … `Super + 0` | Go to workspace 1–10 |
| `Super + Shift + 1` … `0` | Move window to workspace 1–10 |
| `Super + Tab` / `Super + Page Down` | Next workspace on this monitor |
| `Super + S` | Show/hide the scratchpad, `Super + Alt + S` moves a window there |
| `` Super + ` `` | Show/hide the notes drawer |

The notes drawer is Text Editor dropping down from the bar on the screen you're working on, with a tab per note. A click outside it hides it again. The first time you open it, Text Editor starts. Notes you don't save as a file are kept by Text Editor and come back after a restart. Every Text Editor window lives in the drawer, so a text file opened from Files shows up there as a new tab.

With one monitor, workspaces come and go as you use them. With several monitors they follow the screens from left to right: with three screens, workspaces 1, 2 and 3 are on the left, middle and right screen, 4, 5 and 6 are the second workspace of each, and so on. Those stay in the bar even when empty. To keep three per screen instead of two, set `manjikaze_workspaces_per_monitor = 3` before `require("manjikaze")` in your configuration. Higher numbers open on the screen you're working on.

Three-finger swipes on a touchpad switch workspaces.

### Screenshots, Recordings and System

| Shortcut | Action |
|----------|--------|
| `Print` | Screenshot or screen recording; during a recording it stops |
| `Super + Print` | Screenshot of a region, annotate, `Enter` copies and saves |
| `Shift + Print` | Screenshot of the current monitor |
| `Alt + Print` | Screenshot of the active window |
| `Super + Shift + C` | Color picker |
| `Super + V` | Clipboard history |
| `Super + .` | Emoji and symbols (copied to the clipboard) |
| `Super + L` | Lock screen |
| `Super + P` | Displays |
| `Super + Ctrl + W` | Wallpaper |
| `Super + Shift + K` | 42kb menu (when 42kb-ui is installed) |
| `Super + Ctrl + Space` | Next keyboard layout |

`Print` opens a menu, like GNOME's screenshot tool: a screenshot of a region or of the screen, or a recording of either, with or without audio. To select a region, drag an area or click a window or screen.

A region screenshot opens in [Satty](https://github.com/gabm/Satty) to add arrows, text or highlights; `Enter` copies and saves it, `Escape` discards it. Other screenshots are saved straight away; click their notification to annotate them. Screenshots are saved to `~/Pictures/Screenshots` and copied to the clipboard.

While recording, a red timer shows in the bar. Click it or press `Print` to stop. Recordings are saved as MP4 to `~/Videos/Screencasts`; click the notification to play one. Recording with audio takes the system sound and the microphone together. [GPU Screen Recorder](https://git.dec05eba.com/gpu-screen-recorder/about/) encodes the video on the graphics card, so recording barely loads the processor.

## Launcher

`Super + Space` opens [Walker](https://github.com/abenz1267/walker). Start typing to search apps, or use a prefix:

| Prefix | Searches |
|--------|----------|
| `=` | Calculator and unit conversion (`=3 * 1.21`, `=5 km to mi`) |
| `/` | Files |
| `.` | Emoji and symbols |
| `:` | Clipboard history |
| `@` | Web search; `gh:` searches GitHub and `mdn:` MDN |
| `>` | Run a command |
| `;` | All providers, including Bluetooth and sound devices |

## Settings

There is no single settings app like GNOME's. `Super + I` collects them in one menu:

- **Wi-Fi**: pick a network from the list. New networks ask for their password.
- **VPN**: connect or disconnect NetworkManager VPN and WireGuard connections.
- **Bluetooth and sound devices**: quick lists to connect devices or switch outputs.
- **Network connections**: wired, VPN and proxy settings (`nm-connection-editor`).
- **Bluetooth and sound settings**: Blueman and PulseAudio Volume Control.
- **Displays**: arrange monitors, see below.
- **Wallpaper** (`Super + Ctrl + W`, or search "wallpaper" in the launcher): browse to any image on your computer, with a preview of the selected file. The Manjaro and GNOME wallpapers are in `/usr/share/backgrounds`. The choice is used on every monitor, on the lock screen and in GNOME.
- **Appearance**: GTK theme, icons and cursor (`nwg-look`).

Password prompts for Wi-Fi and VPN and Bluetooth pairing requests work like in GNOME. Their applets run in the background without their own tray icon.

The 10KB tools have their Hyprland counterparts of the GNOME extensions: **42kb-ui** puts the 10KB icon in the tray of the bar (or `Super + Shift + K`), and **host-gate** shows approval cards for requests from devcontainer agents. Both start with the Hyprland session when they are installed.

## Monitors

Monitors are never configured by connector name or in a text file:

- **Any screen works right away**: it gets its native resolution at the highest refresh rate it supports at that resolution, is placed to the right of the other screens and is scaled by its pixel density.
- **Arrange once, remembered per set of screens**: open **Displays** (`Super + P`), drag the screens into position, set resolution or scale and click **Apply**. The layout is saved for that exact combination of screens and restored automatically whenever the same screens are connected, regardless of which port or dock they use. Your home desk and the three office monitors each keep their own layout.
- **Laptops**: unknown screens, such as a beamer, extend the desktop. With the lid closed and an external screen connected, the laptop panel turns off.
- **Starting over**: **Settings → Reset display layout for these screens** removes the saved layout for the screens connected right now.

Screens are recognized by make, model and serial number. Two identical screens without a serial number fall back to the port they're connected to.

## Lock Screen and Idle

The screen locks after 5 minutes of inactivity and turns off 30 seconds later. Fullscreen video and video calls keep it on, and **Stay awake** in quick settings keeps it on manually; the bar shows a coffee cup while it is on. The computer never suspends by itself.

**Security → Auto lock on Yubikey removal** works in Hyprland as well.

If you configured the YubiKey for the system (**Security → Configure Yubikey as MFA for system**), **Configuration → Hyprland desktop** offers to enable it for the lock screen too. Then press `Enter` on the empty password field and touch the key when it blinks. The lock screen runs as you and can't read the system's root-only YubiKey challenges, so it gets its own in `~/.yubico`. After replacing your YubiKey, run **Configuration → Hyprland desktop** again.

## Customizing

Your configuration lives in `~/.config/hypr/hyprland.lua`. It loads Manjikaze's defaults first, so updating Manjikaze improves the defaults without overwriting your changes. Add your own settings below the `require("manjikaze")` line:

```lua
-- Smaller gaps and square corners
hl.config({ general = { gaps_out = 4 }, decoration = { rounding = 0 } })

-- An extra shortcut
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd("uwsm-app -- gitkraken"), { description = "GitKraken" })

-- Remove a default shortcut
hl.unbind("SUPER + C")
```

To open an app on a fixed screen, send it to that screen's workspace. These rules also work with a single screen, where each workspace is just a separate desktop:

```lua
-- Slack and SmartGit on the left screen, the browser on the right one
hl.window_rule({ name = "slack", match = { class = "^(Slack)$" }, workspace = "1", scrolling_width = 0.4 })
hl.window_rule({ name = "smartgit", match = { class = "^(SmartGit)$" }, workspace = "1", scrolling_width = 0.8 })
hl.window_rule({ name = "browser", match = { class = "^(firefox)$" }, workspace = "3" })
```

`scrolling_width` is the share of the screen a window takes on a workspace with the scrolling layout (`Super + Alt + L`): here SmartGit and Slack are side-by-side columns you scroll between. `hyprctl clients` shows the class of every open window. Herdr (`Super + Ctrl + Enter`) opens with the class `herdr`.

To change the default apps, set them before `require("manjikaze")`:

```lua
manjikaze_apps = { terminal = "kitty", editor = "code" }
```

Hyprland reloads the configuration as soon as you save the file. Since version 0.55 Hyprland is configured in Lua; see the [Hyprland wiki](https://wiki.hypr.land/Configuring/Start/) for all options.

### Top bar and quick settings

The top bar ([Waybar](https://github.com/Alexays/Waybar/wiki/Configuration)) and quick settings ([swaync](https://github.com/ErikReider/SwayNotificationCenter)) are built from Manjikaze's defaults and the extensions in `~/.config/manjikaze/bar.d`. Updating Manjikaze improves the defaults, and your extensions stay as they are. Don't edit the files in `~/.config/waybar/` and `~/.config/swaync/` themselves: once changed by hand, a file is no longer rebuilt.

An extension is a JSON file. This one adds an icon to the system menu in the bar and a toggle to quick settings:

```json
{
  "description": "Headset mode for video calls",
  "waybar": {
    "config": {
      "custom/headset": { "exec": "headset waybar", "return-type": "json", "interval": 5, "on-click": "headset toggle" }
    },
    "place": { "custom/headset": "group/system before pulseaudio" }
  },
  "swaync": {
    "quick-settings": [
      {
        "label": "󰋎  Meeting",
        "type": "toggle",
        "command": "if [ $SWAYNC_TOGGLE_STATE = true ]; then headset on; else headset off; fi",
        "update-command": "headset status"
      }
    ]
  }
}
```

Save it as `~/.config/manjikaze/bar.d/headset.json` and the bar and quick settings rebuild right away. Everything in an extension is optional:

| Key | Purpose |
|-----|---------|
| `waybar.config` | Merged into the Waybar configuration: new modules, and changes to existing modules or to the bar itself. A list such as `modules-right` is replaced as a whole. |
| `waybar.place` | Where a module goes: `modules-left`, `modules-center`, `modules-right` or a group such as `group/system`, optionally followed by `before` or `after` and the module next to it. |
| `waybar.remove` | Modules to take out of the bar, for example `["battery"]`. |
| `swaync.quick-settings` | Buttons for quick settings. Toggles follow the last toggle, other buttons follow those. |
| `swaync.config` | Merged into the swaync configuration. |
| `description` | What the extension is for. |

To change only a setting, leave out the rest. This makes the clock show just the time and removes the battery icon:

```json
{ "waybar": { "config": { "clock": { "format": "{:%H:%M}" } }, "remove": ["battery"] } }
```

Styles go next to the extension: `headset.waybar.css` for the bar and `headset.swaync.css` for quick settings and notifications. They follow Manjikaze's style, so colors such as `@accent` work there too.

swaync runs a button's commands as `/bin/sh -c "<command>"`, so a command can't contain double quotes or backslashes. The build leaves such a button out and says why.

Packages can bring extensions too, in `/usr/share/manjikaze/bar.d`. Those apply first and yours after them, each in alphabetical order, so your extensions can change what a package adds. A file of yours with the same name replaces the package's extension, and one with just `{}` turns it off.

| Command | Purpose |
|---------|---------|
| `manjikaze-hypr-bar list` | Shows the extensions in the order they apply |
| `manjikaze-hypr-bar build` | Rebuilds the bar and quick settings, and shows mistakes in the extensions |
| `manjikaze-hypr-bar import` | Moves changes you made by hand to the bar or quick settings into `~/.config/manjikaze/bar.d/imported.json` |

A rebuild also runs at login and whenever a file in a `bar.d` directory changes; it then shows mistakes as a notification. When an extension isn't valid JSON, the bar keeps its current configuration.

If you changed the bar or quick settings by hand before, **Configuration → Hyprland desktop** and the Manjikaze update that introduced extensions offer to move those changes into an extension. You can also do it yourself: run `manjikaze-hypr-bar import`, check `imported.json`, then run `manjikaze-hypr-bar build --replace`. The files it replaces stay next to the new ones as a `.bak` backup.

### Other configuration files

| File | Purpose |
|------|---------|
| `~/.config/manjikaze/bar.d/` | Top bar and quick settings, see above |
| `~/.config/walker/`, `~/.config/elephant/` | Launcher |
| `~/.config/hypr/hyprlock.conf`, `hypridle.conf`, `hyprpaper.conf` | Lock screen, idle timeouts, wallpaper |
| `~/.config/uwsm/env-hyprland` | Session environment |

## Troubleshooting

- **Configuration errors** show up as a banner at the top of the screen. `hyprctl configerrors` lists them.
- **No bar or launcher**: make sure you picked **Hyprland (uwsm-managed)** on the login screen. The plain **Hyprland** entry starts without the session services.
- **Back to GNOME**: choose GNOME with the gear icon on the login screen, or run **Configuration → Hyprland desktop** and pick GNOME as default.
- **Services**: the bar, launcher, notifications and monitor handling run as user services. Check them with `systemctl --user status manjikaze-hyprland.target` and logs with `journalctl --user -u manjikaze-hypr-monitors`.
- **NVIDIA**: Hyprland needs kernel modesetting (`nvidia_drm.modeset=1`), which recent drivers enable by default. Manjikaze sets the NVIDIA environment variables only when the NVIDIA GPU drives the display, so hybrid laptops keep working video in browsers.
- **Clicking workspaces in the bar does nothing**: this needs Waybar 0.16 or newer. Manjikaze installs `waybar-git` while the repositories still ship 0.15.
