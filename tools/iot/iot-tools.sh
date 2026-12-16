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
  local pinned_url="${7:-}" pinned_checksum="${8:-}"  # optional: for releases without a GitHub digest
  local app_dir="$HOME/.local/opt/my-setup" appimage="$HOME/.local/opt/my-setup/$filename"

  _iot_install_appimage_runtime

  if [ "${FORCE:-0}" != 1 ] && [ -x "$appimage" ]; then
    ok "$app_name is already installed; skipping download"
  elif [ "$DRY_RUN" = 1 ]; then
    printf '\033[0;36m[dry-run]\033[0m download and verify the latest %s AppImage from %s\n' "$app_name" "$repository"
    printf '\033[0;36m[dry-run]\033[0m install AppImage at %s\n' "$appimage"
  else
    local asset_info url checksum tmp
    have curl || pkg_install curl
    have sha256sum || pkg_install coreutils
    if [ -n "$pinned_url" ]; then
      url="$pinned_url"
      checksum="$pinned_checksum"
    else
      asset_info="$(github_latest_asset_info "$repository" "$pattern")" || return 1
      IFS=$'\t' read -r url checksum <<< "$asset_info"
    fi
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT
    run curl -fsSL -o "$tmp/$filename" "$url"
    verify_sha256 "$checksum" "$tmp/$filename" "$app_name" || return 1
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
    mqtt-explorer.AppImage mqtt-explorer.desktop "Network" \
    https://github.com/thomasnordquist/MQTT-Explorer/releases/download/v0.3.5/MQTT-Explorer-0.3.5.AppImage \
    61fcf8dbe755231df1c083a6625b69e5ef6b6246be2ac92f42ec495550606e0e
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
  have sha256sum || pkg_install coreutils

  if [ "${FORCE:-0}" != 1 ] && [ -x "$executable" ]; then
    ok "WinBox is already installed; skipping download"
  elif [ "$DRY_RUN" = 1 ]; then
    printf "\033[0;36m[dry-run]\033[0m download WinBox 4.5 and verify its pinned SHA-256 checksum\n"
    printf '\033[0;36m[dry-run]\033[0m install WinBox at %s\n' "$executable"
  else
    local url tmp binary checksum
    url=https://download.mikrotik.com/routeros/winbox/4.5/WinBox_Linux.zip
    checksum=5192817089eb91ac5d03edc68661b2603ef81f8098627ab4fd9425b6cc7546a2
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT
    run curl -fsSL -o "$tmp/winbox.zip" "$url"
    verify_sha256 "$checksum" "$tmp/winbox.zip" "WinBox 4.5" || return 1
    run unzip -tq "$tmp/winbox.zip"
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
