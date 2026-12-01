#!/usr/bin/env bash
# shellcheck disable=SC2329

register arduino-ide "Arduino IDE 2"
register mqtt-explorer "MQTT Explorer desktop client"
register winbox "MikroTik WinBox 4"

_iot_install_appimage_runtime() {
  done_once appimage-fuse-runtime && return 0

  if [ "$PM" = apt ]; then
    pkg_update
    if apt-cache show libfuse2t64 >/dev/null 2>&1; then
      pkg_install libfuse2t64
    else
      pkg_install libfuse2
    fi
  else
    pkg_install fuse-libs
  fi
  mark_done appimage-fuse-runtime
}

_iot_write_desktop_entry() {
  local app_name="$1" executable="$2" desktop_file="$3" categories="$4"
  local applications_dir="$HOME/.local/share/applications"
  local path="$applications_dir/$desktop_file"

  if [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m create desktop entry %s for %s\n' "$path" "$app_name"
    return 0
  fi
  [ -e "$path" ] && return 0

  mkdir -p "$applications_dir"
  printf '[Desktop Entry]\nType=Application\nName=%s\nExec="%s" %%U\nTerminal=false\nCategories=%s;\n' \
    "$app_name" "$executable" "$categories" > "$path"
}

_iot_install_appimage() {
  local app_name="$1" repository="$2" pattern="$3" filename="$4" desktop_file="$5" categories="$6"
  local app_dir="$HOME/.local/opt/my-setup" appimage="$HOME/.local/opt/my-setup/$filename"

  _iot_install_appimage_runtime

  if [ "${FORCE:-0}" != 1 ] && [ -x "$appimage" ]; then
    ok "$app_name is already installed; skipping download"
  elif [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download the latest %s AppImage from %s\n' "$app_name" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install AppImage at %s\n' "$appimage"
  else
    local url tmp
    url="$(github_latest_asset "$repository" "$pattern")" || return 1
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT
    run curl -fsSL -o "$tmp/$filename" "$url"
    run mkdir -p "$app_dir"
    run install -m 0755 "$tmp/$filename" "$appimage"
  fi

  _iot_write_desktop_entry "$app_name" "$appimage" "$desktop_file" "$categories"
}

install_arduino_ide() {
  case "$(get_arch)" in
    amd64) ;;
    *)
      warn "Arduino IDE 2's official Linux AppImage is available for x86_64 only"
      return 1
      ;;
  esac

  _iot_install_appimage "Arduino IDE 2" arduino/arduino-ide \
    "arduino-ide_[0-9].*_Linux_64bit\.AppImage$" \
    arduino-ide.AppImage arduino-ide.desktop "Development;IDE"
  log "Serial group membership and ESP32 udev rules are left for manual setup"
}

install_mqtt_explorer() {
  case "$(get_arch)" in
    amd64) ;;
    *)
      warn "The official MQTT Explorer AppImage is available for x86_64 only"
      return 1
      ;;
  esac

  _iot_install_appimage "MQTT Explorer" thomasnordquist/MQTT-Explorer \
    "MQTT-Explorer-[0-9]+(\.[0-9]+){1,2}\.AppImage$" \
    mqtt-explorer.AppImage mqtt-explorer.desktop "Network"
}

install_winbox() {
  case "$(get_arch)" in
    amd64) ;;
    *)
      warn "The official WinBox Linux build is available for x86_64 only"
      return 1
      ;;
  esac

  local app_dir="$HOME/.local/opt/my-setup/winbox"
  local executable="$app_dir/WinBox"
  have curl || pkg_install curl
  have unzip || pkg_install unzip

  if [ "${FORCE:-0}" != 1 ] && [ -x "$executable" ]; then
    ok "WinBox is already installed; skipping download"
  elif [ "$DRY_RUN" = 1 ]; then
    printf "\033[0;36m[dry-run]\033[0m find the latest Linux 64-bit WinBox ZIP on MikroTik's download page\n"
    printf '\033[0;36m[dry-run]\033[0m install WinBox at %s\n' "$executable"
  else
    local page url tmp binary
    page="$(curl -fsSL https://mikrotik.com/download/winbox/)" || {
      warn "Failed to fetch MikroTik's WinBox download page"
      return 1
    }
    url="$(printf '%s\n' "$page" |
      grep -oE 'https://download\.mikrotik\.com/routeros/winbox/[0-9]+(\.[0-9]+)*/WinBox_Linux\.zip' |
      head -n 1)" || true
    [ -n "$url" ] || {
      warn "Could not find the Linux 64-bit WinBox download URL"
      return 1
    }

    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT
    run curl -fsSL -o "$tmp/winbox.zip" "$url"
    run unzip -q "$tmp/winbox.zip" -d "$tmp/unpacked"
    binary="$(find "$tmp/unpacked" -type f \( -name WinBox -o -name winbox \) -print -quit)"
    [ -n "$binary" ] || {
      warn "The WinBox ZIP did not contain the expected Linux executable"
      return 1
    }
    run mkdir -p "$app_dir"
    run install -m 0755 "$binary" "$executable"
  fi

  _iot_write_desktop_entry "MikroTik WinBox" "$executable" winbox.desktop "Network"
}
