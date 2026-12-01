# my-setup

Installer otomatis untuk lingkungan kerja Linux pribadi. Setelah install ulang OS, cukup jalankan satu perintah, pilih tools lewat menu centang (atau pakai preset), dan semuanya terpasang tanpa setup manual.

Mendukung keluarga **Debian** dan keluarga **Red Hat (Fedora)**.

> **Status:** dalam pengembangan (draft). Isi dokumen ini adalah rencana dan akan diperbarui seiring script selesai. Lihat [PRD.md](PRD.md) untuk tujuan, scope, dan keputusan.

## Fitur

- Menu checklist interaktif (`whiptail`) dan mode non-interaktif.
- Satu tool = satu file, jadi menambah atau memperbaiki tool tidak mengganggu yang lain.
- Preset profile: `backend`, `devops`, `network`, `sysadmin`, `iot`.
- Idempotent: aman dijalankan berulang, tool yang sudah ada dilewati.
- Satu tool gagal tidak menghentikan yang lain, kegagalan dilaporkan di akhir.
- Langkah pasca-install otomatis (grup `docker` dan `dialout`, udev rules, PATH Go, shell zsh).
- Dotfiles dikelola dengan GNU Stow.

## Cara install

Di OS yang baru diinstal:

```bash
curl -fsSL https://raw.githubusercontent.com/<username>/my-setup/main/bootstrap.sh | bash
```

`bootstrap.sh` memasang `git`, `curl`, dan `whiptail` (Fedora: `newt`), meng-clone repo ini, lalu menjalankan `install.sh`.

Atau manual:

```bash
git clone https://github.com/<username>/my-setup.git
cd my-setup
./install.sh
```

> Sebelum menjalankan script apa pun dari internet, baca isinya dulu.

## Cara pakai

```bash
./install.sh                     # menu checklist interaktif
./install.sh --only go,docker    # pasang tool tertentu tanpa menu
./install.sh --profile backend   # pakai preset
./install.sh --all               # pasang semuanya
./install.sh --dry-run --only go # hanya tampilkan yang akan dijalankan
```

Setelah selesai, login ulang agar perubahan grup dan shell berlaku, lalu restore dotfiles:

```bash
cd dotfiles && stow nvim tmux rofi zsh
```

## Profile

| Profile    | Isi (contoh)                                                                                                |
| ---------- | ----------------------------------------------------------------------------------------------------------- |
| `backend`  | Go, Node.js (fnm), VS Code, Neovim, tmux, Docker, DBeaver, Bruno, `sqlc`, `golang-migrate`, `gh`, `lazygit` |
| `devops`   | Docker, `kubectl`, `k9s`, `kind`, `ansible`, `trivy`, `lazydocker`, `opentofu`                              |
| `network`  | `mtr`, `nmap`, `tcpdump`, Wireshark, `iperf3`, `picocom`, `containerlab`, Tailscale, WARP                   |
| `sysadmin` | `btop`, `fail2ban`, `restic`, `rsync`, `ncdu`, KVM/virt-manager, `cockpit`                                  |
| `iot`      | Arduino IDE 2, MQTT Explorer, Winbox                                                                        |

Daftar lengkap (129 tool) beserta cara install, catatan Debian/Fedora, prioritas, dan status ada di [`docs/installer-linux-semua-tools.xlsx`](docs/installer-linux-semua-tools.xlsx).

## Cara install per jenis tool

| Jenis                   | Cara                                          | Contoh                                                             |
| ----------------------- | --------------------------------------------- | ------------------------------------------------------------------ |
| Aplikasi GUI            | Flatpak                                       | Discord, Telegram, Spotify, Obsidian, Godot, DBeaver, Zoom         |
| Toolchain developer     | Tarball / version manager resmi               | Go, Node.js (fnm), Neovim                                          |
| Tool dengan repo vendor | Repo apt/dnf resmi                            | Docker, VS Code, Chrome, Edge, WARP, Tailscale                     |
| Tool dari GitHub        | Paket `.deb`/`.rpm` atau binary dari releases | RustDesk, MQTT Explorer, Mister Download Manager, `k9s`, `lazygit` |
| Tool umum               | Repo distro (apt/dnf)                         | tmux, nginx, VLC, `ripgrep`, `htop`                                |
| Khusus                  | AppImage + setup manual                       | Arduino IDE 2                                                      |

## Struktur repo

```
my-setup/
├── bootstrap.sh        # dijalankan pertama di OS baru
├── install.sh          # entry point: menu + flag
├── lib/common.sh       # deteksi distro, pkg_install, register, log
├── tools/              # satu file per tool (go.sh, docker.sh, ...)
├── profiles/           # daftar tool per profile (backend.txt, ...)
├── dotfiles/           # nvim, tmux, rofi, zsh (untuk Stow)
├── docs/               # daftar tool dan catatan
├── test.sh             # tes di container Debian dan Fedora
├── PRD.md
└── README.md
```

## Menambah tool baru

Buat file di `tools/`, misalnya `tools/ripgrep.sh`:

```bash
register ripgrep "ripgrep: pencarian teks cepat"

install_ripgrep() {
  have rg && { log "ripgrep sudah ada, skip"; return; }
  pkg_install ripgrep
}
```

Aturannya:

- `register <nama> "<deskripsi>"` membuat tool muncul di menu.
- Fungsi bernama `install_<nama>` melakukan pemasangan.
- Cek dulu dengan `have` supaya idempotent.
- Bedakan apt dan dnf di dalam fungsi hanya jika perlu (`if [ "$PM" = apt ]`).
- Tambahkan nama tool ke file di `profiles/` kalau ingin masuk preset.

## Pengujian

Jangan menguji pertama kali di laptop utama.

1. **Tahap cepat**: `./test.sh` menjalankan installer di container `debian:13` dan `fedora:latest`. Menangkap salah nama paket dan sintaks.
2. **Tahap penuh**: VM Debian dan Fedora bersih dengan snapshot `clean-install` (jaringan NAT, tanpa shared folder). Jalankan installer, cek hasilnya, jalankan sekali lagi untuk tes idempotent, lalu revert snapshot setiap kali ada perbaikan.
3. **Laptop asli**: setelah lolos di VM, dengan data dan dotfiles sudah di-backup. Cek manual untuk yang tidak bisa dites di VM: board Arduino/ESP32 lewat USB, driver Wi-Fi/GPU, suspend dan baterai.

Linting:

```bash
shellcheck install.sh bootstrap.sh lib/*.sh tools/*.sh
```

## Distro yang dites

| Distro | Versi  | Status      |
| ------ | ------ | ----------- |
| Debian | latest | belum dites |
| Fedora | latest | belum dites |

## Catatan dan batasan

- Mister Download Manager: build Linux (`.deb`/`.rpm`/AppImage) tersedia di GitHub releases tetapi masih berlabel experimental. Cadangan: Motrix atau aria2 + AriaNg.
- Flatpak Zoom dan Discord kadang bermasalah dengan screen sharing di Wayland. Fallback: `.deb`/`.rpm` resmi.
- Zsh tidak membaca `~/.profile`. PATH Go ditulis ke `~/.zshrc` atau `~/.zprofile`.
- Untuk Arduino/ESP32, user perlu masuk grup `dialout` (Fedora: `dialout`/`uucp`) dan butuh login ulang.
- Fedora membutuhkan RPM Fusion untuk codec VLC lengkap (atau pakai Flatpak).

## Lisensi

Belum ditentukan.
