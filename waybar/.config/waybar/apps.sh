#!/usr/bin/env bash
# Waybar app launcher: shows whether an app is running
# Usage: apps.sh <id>
#
# To add an app: add a line to APPS below:
#   [id]="Name|icon|process names (space separated)|command line pattern (optional)"
# The optional 4th field is matched against full command lines (pgrep -f),
# useful for Wine/Lutris apps. Then add a matching custom/<id> module to config.jsonc

declare -A APPS=(
    [steam]="Steam|"$'\uf1b6'"|steam|"
    [discord]="Discord|"$'\uf392'"|Discord discord|"
    [spotify]="Spotify|"$'\uf1bc'"|spotify|"
    [zoom]="Zoom|"$'\U000f0567'"|zoom|"
    [zoom]="Zoom|"$'\U000f0567'"|zoom|"
    [battlenet]="Battle.net|"$'\uf11b'"||lutris-wrapper Battle.net"
)

entry="${APPS[$1]}"
[[ -z "$entry" ]] && exit 1

IFS='|' read -r name icon procs pattern <<< "$entry"

# Left-click for Spotify: focus if running (also from scratchpad), otherwise launch
if [[ "$1" == "spotify" && "$2" == "focus" ]]; then
    if pgrep -x spotify > /dev/null; then
        hyprctl dispatch 'hl.dsp.focus({ window = "class:(?i)spotify" })'
    else
        setsid -f spotify-launcher > /dev/null 2>&1
    fi
    exit 0
fi

# Zoom: hidden when not running, left click focuses the window
if [[ "$1" == "zoom" ]]; then
    if [[ -z "$2" ]] && ! pgrep -x zoom > /dev/null; then
        echo '{"text": "", "class": "stopped"}'
        exit 0
    fi
    if [[ "$2" == "focus" ]]; then
        hyprctl dispatch 'hl.dsp.focus({ window = "class:(?i)zoom" })' | grep -q ok \
            || setsid -f zoom > /dev/null 2>&1
        exit 0
    fi
fi

# Zoom: hidden when not running, left click focuses the window
if [[ "$1" == "zoom" ]]; then
    if [[ -z "$2" ]] && ! pgrep -x zoom > /dev/null; then
        echo '{"text": "", "class": "stopped"}'
        exit 0
    fi
    if [[ "$2" == "focus" ]]; then
        hyprctl dispatch 'hl.dsp.focus({ window = "class:(?i)zoom" })' | grep -q ok \
            || setsid -f zoom > /dev/null 2>&1
        exit 0
    fi
fi

# Right-click menus: apps.sh <id> menu
if [[ "$2" == "menu" ]]; then
    # When the app is not running, only offer to launch it
    is_running=false
    for p in $procs; do
        pgrep -x "$p" > /dev/null && is_running=true
    done
    [[ -n "$pattern" ]] && pgrep -f "$pattern" > /dev/null && is_running=true

    if ! $is_running; then
        declare -A LAUNCH=(
            [steam]="steam"
            [discord]="discord"
            [spotify]="spotify-launcher"
    [zoom]="zoom"
    [zoom]="zoom"
            [battlenet]="env LUTRIS_SKIP_INIT=1 lutris lutris:rungameid/1"
        )
        choice=$(printf "Launch %s" "$name" | fuzzel --dmenu --prompt "$name: " --lines 1 --width 22)
        [[ -n "$choice" && -n "${LAUNCH[$1]}" ]] && setsid -f ${LAUNCH[$1]} > /dev/null 2>&1
        exit 0
    fi

    case "$1" in
        steam)
            choice=$(printf "Library\nStore\nFriends\nDownloads\nSettings\nExit Steam" \
                | fuzzel --dmenu --prompt "Steam: " --lines 6 --width 20)
            case "$choice" in
                "Library")    steam steam://open/games ;;
                "Store")      steam steam://store ;;
                "Friends")    steam steam://open/friends ;;
                "Downloads")  steam steam://open/downloads ;;
                "Settings")   steam steam://open/settings ;;
                "Exit Steam") steam steam://exit ;;
            esac
            ;;
        discord)
            choice=$(printf "Open\nFriends\nRestart Discord\nQuit Discord" \
                | fuzzel --dmenu --prompt "Discord: " --lines 4 --width 20)
            case "$choice" in
                "Open")            discord ;;
                "Friends")         discord "discord://-/channels/@me" ;;
                "Restart Discord") pkill -x Discord; sleep 2; setsid -f discord > /dev/null 2>&1 ;;
                "Quit Discord")    pkill -x Discord; for i in $(seq 10); do pgrep -x Discord > /dev/null || break; sleep 0.5; done; pkill -9 -x Discord 2> /dev/null; pkill -RTMIN+9 waybar ;;
            esac
            ;;

        battlenet)
            choice=$(printf "Open\nQuit Battle.net" \
                | fuzzel --dmenu --prompt "Battle.net: " --lines 2 --width 22)
            case "$choice" in
                "Open")            setsid -f env LUTRIS_SKIP_INIT=1 lutris lutris:rungameid/1 > /dev/null 2>&1 ;;
                "Quit Battle.net") pkill -f 'Battle\.net' ;;
            esac
            ;;

        spotify)
            choice=$(printf "Show Spotify\nPlay/Pause\nNext\nPrevious\nQuit Spotify" \
                | fuzzel --dmenu --prompt "Spotify: " --lines 5 --width 20)
            case "$choice" in
                "Show Spotify") hyprctl dispatch 'hl.dsp.focus({ window = "class:(?i)spotify" })' ;;
                "Play/Pause")   playerctl -p spotify play-pause ;;
                "Next")         playerctl -p spotify next ;;
                "Previous")     playerctl -p spotify previous ;;
                "Quit Spotify") pkill -x spotify; sleep 1; pkill -RTMIN+9 waybar ;;
            esac
            ;;

        zoom)
            choice=$(printf "Show Zoom\nQuit Zoom" \
                | fuzzel --dmenu --prompt "Zoom: " --lines 2 --width 20)
            case "$choice" in
                "Show Zoom") hyprctl dispatch 'hl.dsp.focus({ window = "class:(?i)zoom" })' ;;
                "Quit Zoom") pkill -x zoom; sleep 1; pkill -RTMIN+9 waybar ;;
            esac
            ;;

    esac
    exit 0
fi

running=false
for p in $procs; do
    pgrep -x "$p" > /dev/null && running=true
done
if [[ -n "$pattern" ]] && pgrep -f "$pattern" > /dev/null; then
    running=true
fi

# Apps that are hidden from the bar when not running
HIDE_WHEN_STOPPED=(battlenet)
if ! $running && [[ " ${HIDE_WHEN_STOPPED[*]} " == *" $1 "* ]]; then
    echo '{"text": ""}'
    exit 0
fi

if $running; then
    printf '{"text": "%s", "class": "running", "tooltip": "%s is running"}\n' "$icon" "$name"
else
    printf '{"text": "%s", "class": "stopped", "tooltip": "Click to start %s"}\n' "$icon" "$name"
fi
