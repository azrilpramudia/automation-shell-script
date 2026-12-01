# PRD: my-setup (Installer Otomatis Linux)

Status: Draft v0.1 · Pemilik: Azril · Penggunaan: pribadi

## 1. Latar belakang

Setiap kali pindah atau install ulang Linux, semua aplikasi dan tools harus dipasang dan dikonfigurasi satu per satu secara manual. Prosesnya lama, mudah ada yang terlewat (grup `dialout`, PATH Go, udev rules), dan hasilnya tidak konsisten antar mesin.

## 2. Tujuan

Setelah install OS baru, cukup menjalankan satu perintah untuk mendapatkan lingkungan kerja yang siap pakai, dengan memilih apa yang mau dipasang lewat menu atau preset.

## 3. Target

- **Distro**: keluarga Debian (Debian) dan keluarga Red Hat (Fedora). Versi yang dites dicatat di README.
- **Arsitektur**: x86_64.
- **Pengguna**: satu orang (pribadi), dengan hak `sudo`.
- **Peran yang dicakup**: backend (Go), devops, network engineer, sysadmin, IoT.

## 4. Scope

### Termasuk (in scope)

- Menu checklist interaktif (`whiptail`) dan mode non-interaktif: `--only`, `--profile`, `--all`.
- Satu tool = satu file di `tools/`, otomatis terdeteksi menu.
- Profile preset: `backend`, `devops`, `network`, `sysadmin`, `iot`.
- Deteksi distro otomatis dan satu fungsi `pkg_install` untuk apt/dnf.
- Pembagian cara install: Flatpak untuk aplikasi GUI, tarball atau version manager untuk toolchain developer, repo resmi vendor untuk sisanya, `.deb`/`.rpm` dari GitHub untuk tool tertentu.
- Langkah pasca-install: `usermod` (docker, dialout), udev rules, PATH Go, `chsh` ke zsh.
- Dotfiles (nvim, tmux, rofi, zsh) dikelola dengan GNU Stow.
- Script idempotent: aman dijalankan berulang; satu tool gagal tidak menghentikan yang lain, dan kegagalan dilaporkan di akhir.
- Mode `--dry-run` yang hanya mencetak apa yang akan dijalankan.

### Tidak termasuk (non-goals)

- Ansible atau Nix (bisa dipertimbangkan nanti; struktur modular memudahkan migrasi).
- Distro lain (Arch, openSUSE, dan sebagainya) dan macOS.
- Mengelola konfigurasi sistem di luar dotfiles (partisi, driver, tuning kernel).
- Mengurus lisensi atau akun aplikasi berbayar.

## 5. Keputusan utama

| Keputusan                         | Pilihan                                                                  | Alasan                                                                       |
| --------------------------------- | ------------------------------------------------------------------------ | ---------------------------------------------------------------------------- |
| Bahasa script                     | Bash modular                                                             | Tanpa dependensi tambahan, cocok untuk satu mesin pribadi                    |
| Antarmuka                         | `whiptail` checklist + flag CLI                                          | Interaktif untuk pemakaian biasa, flag untuk otomasi dan tes                 |
| Aplikasi GUI                      | Flatpak                                                                  | Satu perintah sama di Debian dan Fedora                                      |
| Go, Node.js, Neovim               | Tarball/version manager resmi                                            | Versi repo distro sering tertinggal                                          |
| Docker, VS Code, Chrome, dll.     | Repo vendor resmi                                                        | Update otomatis lewat package manager                                        |
| Shell interaktif                  | zsh                                                                      | Banyak menjalankan tools dan script dari dokumentasi yang ditulis untuk bash |
| Dotfiles                          | GNU Stow                                                                 | Config terpisah dari installer, mudah di-restore                             |
| Pengganti Mister Download Manager | Dipakai langsung (build Linux experimental) dengan cadangan Motrix/aria2 | Versi Linux ada, tapi masih berlabel experimental                            |

Daftar lengkap tool (129 item) ada di `docs/installer-linux-semua-tools.xlsx`: peran, cara install, catatan Debian/Fedora, prioritas, dan status.

## 6. Struktur repo

```
my-setup/
├── bootstrap.sh        # dijalankan pertama di OS baru
├── install.sh          # entry point: menu + flag
├── lib/common.sh       # deteksi distro, pkg_install, register, log
├── tools/              # satu file per tool
├── profiles/           # backend.txt, devops.txt, network.txt, sysadmin.txt, iot.txt
├── dotfiles/           # nvim, tmux, rofi, zsh
├── docs/               # daftar tool, catatan
├── test.sh             # tes di container Debian dan Fedora
├── PRD.md
└── README.md
```

## 7. Kebutuhan fungsional

| ID  | Kebutuhan                                                                   | Prioritas |
| --- | --------------------------------------------------------------------------- | --------- |
| F1  | Mendeteksi distro lewat `/etc/os-release` dan memilih apt atau dnf          | Wajib     |
| F2  | Menampilkan menu checklist dari semua file di `tools/`                      | Wajib     |
| F3  | Menjalankan tool terpilih lewat `--only`, `--profile`, `--all`              | Wajib     |
| F4  | Idempotent: tool yang sudah terpasang dilewati                              | Wajib     |
| F5  | Satu tool gagal tidak menghentikan proses; ringkasan kegagalan di akhir     | Wajib     |
| F6  | Langkah pasca-install (grup, udev, PATH, chsh)                              | Wajib     |
| F7  | `--dry-run`                                                                 | Sebaiknya |
| F8  | `bootstrap.sh` yang bisa dijalankan dengan satu perintah `curl ... \| bash` | Sebaiknya |
| F9  | Restore dotfiles dengan Stow                                                | Sebaiknya |

## 8. Kebutuhan non-fungsional

- Lolos `shellcheck` tanpa peringatan berarti.
- Tidak menyimpan rahasia (token, kunci) di repo.
- Setiap unduhan binary memeriksa hasilnya (versi, kode status) dan gagal dengan pesan yang jelas.
- Tidak menjalankan perintah destruktif (hapus data, format disk).

## 9. Rencana pengujian

1. **Tahap cepat**: container `debian:13` dan `fedora:latest` lewat `test.sh` untuk mengecek nama paket, deteksi distro, dan sintaks.
2. **Tahap penuh**: VM Debian dan Fedora bersih dengan snapshot `clean-install` (jaringan NAT, tanpa shared folder). Jalankan `bootstrap.sh`, cek hasil, jalankan sekali lagi untuk tes idempotent, lalu revert snapshot setiap perbaikan.
3. **Laptop asli**: hanya setelah lolos di kedua VM, dengan backup data dan dotfiles. Cek manual yang tidak bisa di VM: board Arduino/ESP32 lewat USB, driver Wi-Fi/GPU, suspend/baterai.

## 10. Kriteria selesai (v1.0)

- [ ] Lolos di VM Debian dan Fedora dari kondisi bersih.
- [ ] Dijalankan dua kali tanpa error atau duplikasi (repo, PATH).
- [ ] Semua tool berprioritas **Tinggi** terpasang dan berfungsi.
- [ ] Docker berjalan tanpa `sudo`, shell default zsh, PATH Go terbaca.
- [ ] Profile `backend` dan `iot` bisa dipasang sekali jalan.
- [ ] README menjelaskan cara pakai dan versi distro yang dites.

## 11. Risiko

| Risiko                                                 | Dampak                | Mitigasi                                                     |
| ------------------------------------------------------ | --------------------- | ------------------------------------------------------------ |
| Nama paket berbeda antar distro/versi                  | Install gagal         | Tabel beda paket, tes di kedua distro                        |
| Unduhan dari GitHub releases berubah format            | Tool gagal terpasang  | Pilih asset berdasarkan ekstensi, pin versi untuk yang rawan |
| `curl \| sh` dari pihak ketiga                         | Risiko keamanan       | Periksa URL, hanya sumber resmi                              |
| Mister Download Manager build Linux masih experimental | Bisa tidak stabil     | Tes di VM, siapkan cadangan Motrix/aria2                     |
| Flatpak Zoom/Discord bermasalah di Wayland             | Screen sharing gagal  | Fallback ke `.deb`/`.rpm` resmi                              |
| Hardware tidak bisa dites di VM                        | Arduino/ESP32, driver | Cek manual di laptop asli                                    |

## 12. Urutan pengerjaan

1. `lib/common.sh`
2. `install.sh` (menu dan flag)
3. Tool prioritas Tinggi: go, docker, vscode, nvim, tmux, flatpak-apps, zsh
4. Tool sisanya, satu per satu
5. Profile preset dan dotfiles
6. `test.sh` dan `shellcheck`
7. `bootstrap.sh`
8. Tes di VM Debian dan Fedora, lalu laptop asli

## 13. Pertanyaan terbuka

- Versi Debian dan Fedora yang dijadikan target resmi.
- Apakah repo dibuat publik atau privat.
- Apakah dotfiles di repo yang sama atau dipisah.
