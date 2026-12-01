#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/flatpak-apps.sh: GUI applications from Flathub

register discord  "Discord (Flatpak)"
register telegram "Telegram Desktop (Flatpak)"
register spotify  "Spotify (Flatpak)"
register obsidian "Obsidian (Flatpak)"
register godot    "Godot Engine (Flatpak)"
register dbeaver  "DBeaver Community (Flatpak)"
register bruno    "Bruno: klien API (Flatpak)"
register zoom     "Zoom (Flatpak)"
register vlc      "VLC (Flatpak, complete codec support without RPM Fusion)"

install_discord()  { flatpak_app com.discordapp.Discord; }
install_telegram() { flatpak_app org.telegram.desktop; }
install_spotify()  { flatpak_app com.spotify.Client; }
install_obsidian() { flatpak_app md.obsidian.Obsidian; }
install_godot()    { flatpak_app org.godotengine.Godot; }
install_dbeaver()  { flatpak_app io.dbeaver.DBeaverCommunity; }
install_bruno()    { flatpak_app com.usebruno.Bruno; }
install_zoom()     { flatpak_app us.zoom.Zoom; }
install_vlc()      { flatpak_app org.videolan.VLC; }