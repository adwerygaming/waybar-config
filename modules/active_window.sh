#!/usr/bin/env bash
# Prints the focused application's friendly name from its .desktop entry,
# falling back to "<process_name> (<pid>)". Outputs nothing if no window is focused.

set -euo pipefail

DESKTOP_DIRS=(
    "/usr/share/applications"
    "/var/lib/flatpak/exports/share/applications"
    "$HOME/.local/share/flatpak/exports/share/applications"
    "$HOME/.local/share/applications"
)

extract_desktop_name() {
    local file="$1"
    awk -F'=' '
        /^\[Desktop Entry\]/ { in_entry=1; next }
        /^\[/                { in_entry=0 }
        in_entry && /^Name=/ { sub(/^Name=/, ""); print; exit }
    ' "$file"
}

find_app_name() {
    local cls="$1"
    [[ -z "$cls" ]] && return 1
    local cls_lower="${cls,,}"
    local dir f name

    # 1. Direct filename match (<class>.desktop or <lowercase>.desktop)
    for dir in "${DESKTOP_DIRS[@]}"; do
        [[ -d "$dir" ]] || continue
        for candidate in "$dir/$cls.desktop" "$dir/$cls_lower.desktop"; do
            if [[ -r "$candidate" ]]; then
                name=$(extract_desktop_name "$candidate")
                if [[ -n "$name" ]]; then
                    printf '%s\n' "$name"
                    return 0
                fi
            fi
        done
    done

    # 2. Match StartupWMClass (case-insensitive)
    for dir in "${DESKTOP_DIRS[@]}"; do
        [[ -d "$dir" ]] || continue
        f=$(grep -rilm 1 -x -F "StartupWMClass=${cls}" "$dir" --include='*.desktop' 2>/dev/null | head -n 1 || true)
        if [[ -n "$f" && -r "$f" ]]; then
            name=$(extract_desktop_name "$f")
            if [[ -n "$name" ]]; then
                printf '%s\n' "$name"
                return 0
            fi
        fi
    done

    return 1
}

resolve_window() {
    local cls="$1"
    local init_cls="$2"
    local pid="$3"

    local app_name=""
    if app_name=$(find_app_name "$cls") && [[ -n "$app_name" ]]; then
        printf '%s\n' "$app_name"
        return 0
    fi
    if [[ -n "$init_cls" && "$init_cls" != "$cls" ]] && app_name=$(find_app_name "$init_cls") && [[ -n "$app_name" ]]; then
        printf '%s\n' "$app_name"
        return 0
    fi

    # Fallback: process name + pid
    local proc_name=""
    if [[ -n "$pid" && "$pid" != "0" && -r "/proc/$pid/comm" ]]; then
        read -r proc_name < "/proc/$pid/comm"
    fi

    if [[ -n "$proc_name" && -n "$pid" && "$pid" != "0" ]]; then
        printf '%s (%s)\n' "$proc_name" "$pid"
    elif [[ -n "$cls" ]]; then
        printf '%s\n' "$cls"
    fi
}

# Allow testing with explicit args: active_window.sh <class> <initialClass> <pid>
if [[ $# -eq 3 ]]; then
    resolve_window "$1" "$2" "$3"
    exit 0
fi

json=$(hyprctl activewindow -j 2>/dev/null || true)
[[ -z "$json" || "$json" == "{}" ]] && exit 0

IFS=$'\t' read -r cls init_cls pid < <(
    jq -r '[.class // "", .initialClass // "", (.pid // 0 | tostring)] | @tsv' <<< "$json"
)

[[ -z "$cls" && ( -z "$pid" || "$pid" == "0" ) ]] && exit 0

resolve_window "$cls" "$init_cls" "$pid"
