#!/usr/bin/env bash
# Start waybar with a host-specific config if one exists
host_config="$HOME/.config/waybar/config-$(cat /etc/hostname).jsonc"
if [[ -f "$host_config" ]]; then
    exec waybar -c "$host_config"
else
    exec waybar
fi
