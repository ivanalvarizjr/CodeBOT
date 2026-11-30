---
name: figcraft-live
description: >
  Gunakan skill ini untuk memulai sesi desain UI interaktif dan real-time menggunakan
  FigCraft MCP dalam mode Attached. Skill ini memandu agen untuk memverifikasi
  koneksi, membuka aplikasi FigCraft, dan mengeksekusi alur kerja desain
  (frame, auto-layout, style, dan komponen) sesuai dengan konvensi resmi FigCraft.
  FigCraft BUKAN Figma; semua tool dan perintah bersifat spesifik untuk FigCraft.
---

# FigCraft Live Design Workflow

Skill ini memungkinkan agen untuk berkolaborasi secara langsung dengan aplikasi desktop FigCraft melalui MCP server. Tujuannya adalah menghasilkan desain UI yang presisi, terstruktur, dan dapat langsung diimplementasikan.

## Prasyarat: Verifikasi Koneksi & Mulai Aplikasi

Sebelum memulai desain, pastikan lingkungan FigCraft sudah siap.

1. **Verifikasi Port Kontrol**:
   Aplikasi FigCraft harus berjalan dengan channel kontrol aktif. Periksa port `7979` (atau port yang Anda tentukan) menggunakan perintah berikut:
   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 7979 -InformationLevel Quiet
   ```
   * Jika hasilnya `False`, lanjut ke langkah 2.
   * Jika `True`, lanjut ke langkah 3.

2. **Jalankan Aplikasi FigCraft (Mode Attached)**:
   Jika port tertutup, instruksikan pengguna untuk membuka terminal baru dan menjalankan perintah berikut (sesuaikan path dengan instalasi mereka):
   ```powershell
   ./figcraft.exe --control 7979
   ```
   Minta pengguna untuk mengonfirmasi dengan kata **"Ready"** setelah jendela FigCraft terbuka.

3. **Hubungkan MCP Client ke Aplikasi**:
   Pastikan klien MCP (seperti Claude Desktop atau Codex) dikonfigurasi untuk terhubung ke aplikasi yang sedang berjalan, bukan mode *headless*. Gunakan flag `--attach 7979` pada konfigurasi MCP Anda.

---

## Alur Kerja Desain (Design Generation Workflow)

Setelah koneksi terverifikasi, ikuti urutan tool MCP berikut untuk menghasilkan desain yang berkualitas tinggi.

### Langkah 1: Inspeksi Dokumen & Perencanaan
Gunakan tool `inspect_ui` atau `inspect` untuk memahami struktur dokumen saat ini (jika ada). Rencanakan hierarki frame, komponen, dan teks sebelum menggambar.

### Langkah 2: Membuat Frame Utama
Gunakan perintah `create_frame` (atau `node.create` dengan tipe frame) untuk membuat kanvas dasar. Tentukan ukuran (misal `375x812` untuk mobile) dan posisi.
```json
// Contoh payload command
{ "command": "node.create", "args": { "type": "FRAME", "width": 375, "height": 812, "name": "Mobile Screen" } }
```

### Langkah 3: Menerapkan Auto Layout (Sangat Direkomendasikan)
Jangan memposisikan anak frame dengan koordinat `x`/`y` manual. Gunakan tool `set_layout` untuk mengaktifkan auto-layout (vertical/horizontal), lalu atur `gap`, `padding`, dan `sizing` (fixed, hug, fill).
```json
// Contoh
{ "command": "node.set_layout", "args": { "id": "<frame-id>", "mode": "VERTICAL", "gap": 16, "padding": 24 } }
```

### Langkah 4: Menambahkan Elemen Visual (Teks, Bentuk, Gambar)
- **Teks**: Gunakan `create_text` dengan properti `fontName`, `fontSize`, `fills` (warna hex seperti `"#1A1A1A"`), dan `textAutoResize`.
- **Bentuk**: Gunakan `create_rectangle` atau `create_ellipse` dengan `fills`, `cornerRadius`, dan `strokes`.
- **Gambar**: Gunakan `create_image` dengan `imageUrl` atau `imageHash`.

### Langkah 5: Styling & Design Tokens
- Gunakan tool `set_fill`, `set_stroke`, dan `set_effect` untuk menerapkan warna, border, dan shadow.
- Untuk konsistensi, gunakan **variable/style** jika tersedia di dokumen. Cek dengan `list_styles` atau `list_variables`, lalu terapkan dengan `apply_style` atau `apply_variable`.

### Langkah 6: Verifikasi Visual
Gunakan tool `screenshot` atau `render` untuk menangkap tampilan frame saat ini sebagai PNG. Bandingkan hasilnya dengan spesifikasi desain. Jika ada yang kurang pas, ulangi langkah 3–5.

### Langkah 7: Ekspor Aset (Opsional)
Jika Orchestrator meminta aset siap pakai, gunakan tool `export` dengan format `svg` atau `png` dan simpan ke path yang ditentukan.

---

## Aturan & Konvensi Wajib (Berdasarkan Dokumentasi Resmi)

- **Koordinat**: Satuan halaman adalah *page units* (1 unit = 1 px pada zoom 100%), dengan sumbu Y ke bawah. Gunakan ini hanya jika benar-benar tidak memakai auto-layout.
- **Warna**: Selalu gunakan string hex, contoh `"#7048E8"`.
- **Auto Layout**: Untuk frame dengan anak-anak yang dinamis, wajib hukumnya menggunakan auto-layout. Jangan menempatkan anak dengan `x`/`y` manual.
- **Perintah Universal**: Hampir semua aksi menu di FigCraft adalah *command*. Anda bisa memanggil `list_commands` untuk melihat daftar lengkap dan `execute_command` untuk menjalankannya.
- **Mode Headless**: Jangan pernah menjalankan `figcraft-cli mcp` tanpa flag `--attach` untuk sesi live. Mode *headless* hanya untuk render/export otomatis, bukan untuk desain interaktif dengan pengguna.

## Format Laporan Akhir (Jika Diminta Orchestrator)

Setelah desain selesai, laporkan:
- `status`: `DONE` | `PARTIAL` | `BLOCKED`
- `artifacts`: Path file PNG/SVG hasil ekspor, atau referensi ke frame/komponen.
- `skills_used`: `["figcraft-live"]`
- `design_summary`: Ringkasan singkat keputusan desain (auto-layout, token yang dipakai, dll).