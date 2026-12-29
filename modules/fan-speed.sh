#!/bin/bash

ASUS_HWMON=""
for dir in /sys/class/hwmon/hwmon*; do
    [[ -r "$dir/name" ]] || continue
    read -r name < "$dir/name"
    if [[ "$name" == "asus" && ( -r "$dir/fan1_input" || -r "$dir/fan2_input" ) ]]; then
        ASUS_HWMON="$dir"
        break
    fi
done

if [[ -z "$ASUS_HWMON" ]]; then
    echo '{"text": "󰈐 N/A", "tooltip": "ASUS sensor offline"}'
    exit 0
fi

CPU_FAN=0
GPU_FAN=0
if [[ -r "$ASUS_HWMON/fan1_input" ]] && read -r val < "$ASUS_HWMON/fan1_input" 2>/dev/null && [[ -n "$val" ]]; then
    CPU_FAN="$val"
fi
if [[ -r "$ASUS_HWMON/fan2_input" ]] && read -r val < "$ASUS_HWMON/fan2_input" 2>/dev/null && [[ -n "$val" ]]; then
    GPU_FAN="$val"
fi

printf '{"text": " 󰈐  %s 󰈐  %s ", "tooltip": "CPU Fan: %s RPM\\nGPU Fan: %s RPM", "class": "fans"}\n' \
    "$CPU_FAN" "$GPU_FAN" "$CPU_FAN" "$GPU_FAN"
