#!/usr/bin/env bash

# Lock order: gtklock (Niri-safe, ext-session-lock, time via config.ini)
# -> hyprlock tiny -> swaylock-effects (Hyprland only, old 1.6 lacks ext-session-lock)
# -> vanilla swaylock (solid color, bypasses effects-only config).

# Check dependencies
if ! command -v gtklock &> /dev/null && ! command -v hyprlock &> /dev/null && ! command -v swaylock &> /dev/null; then
    echo "No locker installed (gtklock/hyprlock/swaylock). Please install one."
    notify-send "Lock screen" "No locker installed (gtklock/hyprlock/swaylock). Please install one."
    exit 1
fi

echo "Executing lock command..."
if command -v gtklock &> /dev/null; then
    # Fresh blurred wallpaper for the lock background (hyprlock-like).
    LOCK_BLUR="$HOME/.cache/gtklock-blur.jpg"
    if command -v awww &> /dev/null && command -v magick &> /dev/null; then
        CUR_WALL=$(awww query 2>/dev/null | sed -n 's/.*currently displaying: image: //p' | head -n 1)
        if [[ -n "$CUR_WALL" && -f "$CUR_WALL" ]]; then
            magick "$CUR_WALL[0]" -background black -alpha remove -blur 0x8 "$LOCK_BLUR" 2>/dev/null || true
        fi
    fi
    if [[ -f "$LOCK_BLUR" ]]; then
        gtklock -d -b "$LOCK_BLUR"
    else
        gtklock -d
    fi
elif command -v hyprlock &> /dev/null; then
    hyprlock -c ~/.config/hypr/hyprlock_tiny.conf
elif swaylock -h 2>&1 | grep -q -- --screenshots; then
    # swaylock-effects: all visuals (blur, clock) come from the config file
    # Note: 1.6.x fails on Niri (no ext-session-lock, needs input-inhibitor).
    swaylock -f
else
    # vanilla swaylock: bypass config (it rejects clock/blur keys), solid accent color
    swaylock -f -C /dev/null -c BFC9D1
fi