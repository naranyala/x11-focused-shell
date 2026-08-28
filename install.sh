#!/bin/sh
set -eu

NAME="x11-focused-shell"
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CONFIG_HOME=${XDG_CONFIG_HOME:-"$HOME/.config"}
QUICKSHELL_DIR="$CONFIG_HOME/quickshell/$NAME"
AUTOSTART_FILE="$CONFIG_HOME/autostart/$NAME.desktop"
SAMPLE_FILE="$CONFIG_HOME/$NAME/config.example.json"

usage() {
    cat <<EOF
Usage: $0 [check|install|uninstall] [--no-autostart]

  check          Validate runtime and development dependencies.
  install        Install the Quickshell configuration and X11 autostart entry.
  uninstall      Remove the installed configuration and autostart entry.
  --no-autostart Install only the Quickshell configuration.
EOF
}

has_command() {
    command -v "$1" >/dev/null 2>&1
}

check_dependencies() {
    missing=0

    printf '%-22s' "quickshell"
    if has_command quickshell; then
        printf 'ok (%s)\n' "$(quickshell --version 2>/dev/null)"
    else
        printf 'missing\n'
        missing=1
    fi

    printf '%-22s' "xprop"
    if has_command xprop; then
        printf 'ok (%s)\n' "$(command -v xprop)"
    else
        printf 'missing\n'
        missing=1
    fi

    if [ -n "${DISPLAY:-}" ]; then
        printf '%-22s' "X11 display"
        if xprop -root _NET_SUPPORTING_WM_CHECK >/dev/null 2>&1; then
            printf 'ok (%s)\n' "$DISPLAY"
        else
            printf 'unavailable (%s)\n' "$DISPLAY"
        fi
    else
        printf '%-22s warning (DISPLAY is not set)\n' "X11 display"
    fi

    printf '\nOptional integrations:\n'
    for command in wmctrl xdotool rofi pactl nmcli playerctl brightnessctl bluetoothctl qterminal; do
        printf '%-22s' "$command"
        if has_command "$command"; then
            printf 'available\n'
        else
            printf 'missing\n'
        fi
    done

    printf '\nDevelopment tools:\n'
    for command in qmllint python3 make; do
        printf '%-22s' "$command"
        if has_command "$command"; then
            printf 'available\n'
        else
            printf 'missing\n'
        fi
    done

    if [ "$missing" -ne 0 ]; then
        printf '\nMissing required dependencies.\n' >&2
        printf 'On Artix/Arch: sudo pacman -S quickshell xorg-xprop\n' >&2
        return 1
    fi
}

check_project() {
    if has_command qmllint; then
        qmllint -I "$ROOT" \
            "$ROOT/shell.qml" "$ROOT/components/Panel.qml" \
            "$ROOT/components/ControlCenter.qml" "$ROOT/services/Services.qml" \
            "$ROOT/services/AppService.qml" "$ROOT/theme/Theme.qml" \
            "$ROOT/components/ActionButton.qml" "$ROOT/components/ToggleTile.qml" \
            "$ROOT/components/AppDock.qml" "$ROOT/components/AppButton.qml" \
            "$ROOT/components/BottomPanel.qml"
    else
        printf 'Skipping QML lint: qmllint is not installed.\n'
    fi

    if has_command python3; then
        python3 -m py_compile "$ROOT/x11_focused_shell.py"
    else
        printf 'Skipping fallback Python check: python3 is not installed.\n'
    fi
}

install_configuration() {
    check_dependencies
    check_project

    install -d "$QUICKSHELL_DIR"
    for file in shell.qml; do
        install -Dm644 "$ROOT/$file" "$QUICKSHELL_DIR/$file"
    done
    for file in components/ActionButton.qml components/AppButton.qml components/AppDock.qml \
        components/BottomPanel.qml components/ControlCenter.qml components/Panel.qml \
        components/ToggleTile.qml \
        services/AppService.qml services/Services.qml theme/Theme.qml; do
        install -Dm644 "$ROOT/$file" "$QUICKSHELL_DIR/$file"
    done
    install -Dm644 "$ROOT/config.example.json" "$SAMPLE_FILE"

    if [ "$AUTOSTART" -eq 1 ]; then
        install -Dm644 "$ROOT/$NAME.desktop" "$AUTOSTART_FILE"
    fi

    printf '\nInstalled %s at %s\n' "$NAME" "$QUICKSHELL_DIR"
    if [ "$AUTOSTART" -eq 1 ]; then
        printf 'Autostart entry: %s\n' "$AUTOSTART_FILE"
    fi
    printf 'Run now: quickshell --no-duplicate --config %s\n' "$NAME"
}

uninstall_configuration() {
    rm -rf "$QUICKSHELL_DIR"
    rm -f "$SAMPLE_FILE" "$AUTOSTART_FILE"
    printf 'Removed %s from %s\n' "$NAME" "$QUICKSHELL_DIR"
}

ACTION=check
AUTOSTART=1
for argument in "$@"; do
    case "$argument" in
        check|install|uninstall)
            ACTION=$argument
            ;;
        --no-autostart)
            AUTOSTART=0
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            printf 'Unknown argument: %s\n' "$argument" >&2
            usage >&2
            exit 2
            ;;
    esac
done

case "$ACTION" in
    check)
        check_dependencies
        check_project
        ;;
    install)
        install_configuration
        ;;
    uninstall)
        uninstall_configuration
        ;;
esac
