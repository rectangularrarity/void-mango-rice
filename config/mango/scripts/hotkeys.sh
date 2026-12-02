#!/usr/bin/env bash
# Niri-style "Important Hotkeys" overlay for mangowm.
#
# Usage:
#   hotkeys.sh            -> show immediately (what the keybind calls)
#   hotkeys.sh now        -> show immediately
#   hotkeys.sh startup    -> wait a few seconds, then show (exec_once at login)
#
# Preferred frontend is noctalia's own dmenu (matches your shell theme);
# falls back to fuzzel if noctalia is not answering.

DELAY=4

case "${1:-now}" in
    startup) sleep "$DELAY" ;;
esac

entries=(
"Super + Shift + /          Show Important Hotkeys"
"Super + Shift + E          Exit mango"
"Super + Q                  Close Focused Window"
"Super + Arrows             Focus Window (or H J K L)"
"Super + Ctrl + Arrows      Move Window (or Ctrl + H J K L)"
"Super + Shift + Arrows     Focus Monitor"
"Super + Page Up / Down     Switch Workspace Up / Down (U / I too)"
"Super + Ctrl + PageUp/Dn   Move Window to Workspace Up / Down"
"Super + 1 ... 9            Switch to Workspace"
"Super + Ctrl + 1 ... 9     Move Window to Workspace"
"Super + R                  Switch Preset Column Widths"
"Super + F                  Maximize Window"
"Super + Shift + F          Real Fullscreen"
"Super + [ / ]              Consume or Expel Window (scroller layout)"
"Super + V                  Move Window Between Floating and Tiling"
"Super + O                  Open the Overview"
"PrtSc                      Take a Screenshot"
"Super + T                  Open a Terminal: alacritty"
"Super + D                  Run an Application: fuzzel"
"Super + Space              Noctalia Launcher"
"Super + B                  Spawn firefox"
"Super + Alt + L            Lock the Screen: noctalia"
"Super + Ctrl + P / B / E   Power Mode: perf / balanced / battery"
"Super + Shift + P          Power off Monitors"
"Alt + Tab                  Window Switcher"
"Super + I                  Minimize Window (Alt + Shift + I to restore)"
"Alt + Z                    Toggle Scratchpad"
"Super + G                  Pin Window to All Workspaces"
"Vol / Brightness Keys      Volume, Mute, Mic, Brightness (OSD)"
"Page Down / Page Up         Skip to next / previous track"
"Home                       Pause / unpause music"
)

show_noctalia() {
    printf '%s\n' "${entries[@]}" \
        | timeout 300 noctalia dmenu -p "Important Hotkeys" >/dev/null 2>&1
}

show_fuzzel() {
    printf '%s\n' "${entries[@]}" \
        | fuzzel --dmenu \
            --prompt-only "Important Hotkeys" \
            --font "monospace:size=9" \
            --background-color "1f2020f2" \
            --text-color "e6e0d4ff" \
            --selection-color "3a4a52f2" \
            --selection-text-color "e6e0d4ff" \
            --border-width "2" \
            --border-radius "8" \
            --border-color "34a4c8ff" \
            --list-padding "6" \
            >/dev/null 2>&1
}

show_noctalia || show_fuzzel
