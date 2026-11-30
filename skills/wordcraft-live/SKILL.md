---
name: wordcraft-live
description: 'Membuat, mengedit, dan memverifikasi dokumen WordCraft secara headless maupun dengan mengendalikan aplikasi yang berjalan pada control port 7981. Gunakan skill ini saat user meminta jurnal, skripsi, laporan, makalah, dokumentasi, proposal, surat, resume, manual, atau dokumen lain yang harus disimpan sebagai DOCX atau PDF natif tanpa Markdown. Skill ini juga menangani gerbang referensi wajib, sitasi APA/MLA/Chicago/IEEE, verifikasi anti-halusinasi, dan larangan en dash/em dash.'
---

# WordCraft Live - Dokumen Natif dan Kontrol Aplikasi

## Tujuan

Skill ini memandu agen untuk:

1. Menyalakan WordCraft dengan control port aktif.
2. Membuat dokumen natif sesuai permintaan user secara global dan fleksibel.
3. Menghasilkan dokumen yang matang, terverifikasi, dan bebas halusinasi.
4. Menanyakan kebutuhan referensi untuk jurnal, skripsi, laporan, makalah, dan dokumentasi.
5. Menegakkan larangan Markdown, en dash, dan em dash pada dokumen yang dihasilkan.

## Kapan Skill Ini Digunakan

Aktifkan skill ini ketika user meminta pembuatan atau pengeditan:

- Jurnal
- Skripsi
- Laporan
- Makalah
- Dokumentasi
- Proposal
- Surat
- Resume
- Manual
- Dokumen lain yang harus menjadi file `.docx`, `.pdf`, atau format natif WordCraft.

Jangan gunakan skill ini untuk membuat file `.md` atau konten yang memang diminta dalam format Markdown.

## Prasyarat dan Lokasi

Executable yang tersedia:

- `..\wordcraft-cli.exe`
- Aplikasi GUI biasanya berada di folder yang sama dengan nama `wordcraft.exe`.

MCP server yang sudah terdaftar:

- `wordcraft-headless` - menjalankan `wordcraft-cli.exe mcp` untuk mode tanpa jendela.
- `wordcraft-connected` - menjalankan `wordcraft-cli.exe mcp --connect 127.0.0.1:7981` untuk mengendalikan aplikasi yang sedang berjalan.

Penting:

- MCP WordCraft berjalan melalui `stdio`, bukan port jaringan.
- Port `7981` adalah control channel aplikasi WordCraft, bukan port MCP.
- Jangan mengisi port pada konfigurasi MCP `stdio`.
- Gunakan port hanya saat menyalakan aplikasi WordCraft untuk mode connected.

## Aturan Keras yang Tidak Boleh Dilanggar

### 1. Gerbang Referensi Wajib

Jika user meminta jurnal, skripsi, laporan, makalah, atau dokumentasi, agen WAJIB bertanya terlebih dahulu:

> Apakah dokumen ini perlu menggunakan referensi? Jika ya, format sitasi apa yang diinginkan: APA, MLA, Chicago, IEEE, atau format lain? Jika tidak, saya tidak akan menambahkan referensi apa pun.

Jangan lanjut ke penulisan isi sebelum user menjawab pertanyaan ini, kecuali user sudah secara eksplisit menyebutkan referensi dan formatnya.

Jika user memilih referensi:

- Kumpulkan metadata sumber secara akurat.
- Jangan mengarang penulis, tahun, judul, jurnal, volume, halaman, DOI, URL, atau data apa pun.
- Gunakan fitur sitasi dan bibliografi WordCraft.
- Verifikasi bahwa setiap sitasi dalam teks memiliki entri bibliografi, dan sebaliknya.

Jika user tidak ingin referensi:

- Jangan menambahkan sitasi atau daftar pustaka.
- Jangan mengarang referensi untuk "menguatkan" klaim.
- Nyatakan secara eksplisit dalam laporan akhir bahwa dokumen tidak menggunakan referensi.

### 2. Dilarang Menggunakan Markdown pada Dokumen

Dokumen yang dihasilkan tidak boleh menggunakan sintaks Markdown sebagai teks mentah. Larangan ini berlaku pada isi dokumen, bukan pada file `SKILL.md` ini.

Dilarang menulis literal seperti:

- `# Judul`
- `## Subjudul`
- `**tebal**`
- `*miring*`
- `- item`
- `1. item` sebagai teks mentah
- `` `kode` ``
- `[teks](url)`
- Tabel pipa Markdown
- `> kutipan`
- `---`

Gunakan fitur natif WordCraft untuk heading, bold, italic, list, tabel, dan kutipan. Simpan hasil akhir sebagai `.docx` atau `.pdf`, bukan `.md`.

### 3. Dilarang Menggunakan En Dash dan Em Dash

Karakter yang dilarang:

- En dash: `–`
- Em dash: `—`

Ganti semua penggunaan tersebut dengan hyphen biasa:

- Hyphen: `-`

Berlaku untuk rentang angka, pemisah frasa, dan seluruh isi dokumen. Hindari juga karakter dash tipografis lain selain hyphen-minus standar.

### 4. Dilarang Berhalusinasi

Agen tidak boleh:

- Mengarang fakta, angka, statistik, kutipan, nama, atau hasil penelitian.
- Mengarang sumber referensi.
- Mengklaim sudah memverifikasi sesuatu padahal belum.
- Mengisi bagian yang tidak diketahui dengan tebakan yang terdengar meyakinkan.

Jika informasi tidak tersedia:

- Tanyakan kepada user.
- Atau tandai sebagai `[PERLU KONFIRMASI]` pada draf kerja.
- Jangan pernah meninggalkan placeholder yang tidak dilaporkan pada dokumen final.

### 5. Wajib Verifikasi Sebelum Menyatakan Selesai

Jangan pernah mengatakan "selesai" hanya karena tool `save_document` berhasil dipanggil. Lakukan verifikasi berikut:

1. Baca kembali dokumen dengan `get_text` atau `inspect_document`.
2. Buka kembali file yang sudah disimpan dengan `open_document`.
3. Periksa keberadaan karakter `–` dan `—`.
4. Periksa token Markdown mentah.
5. Periksa struktur heading, tabel, dan daftar.
6. Render minimal halaman pertama dan terakhir dengan `render_page` jika memungkinkan.
7. Laporkan hasil verifikasi dan bagian yang belum terverifikasi.

## Mode Operasi

| Mode | Server MCP | Kapan Digunakan | Perilaku |
|---|---|---|---|
| Headless | `wordcraft-headless` | Pembuatan dan pengeditan konten tanpa perlu jendela | Berjalan mandiri melalui `stdio` |
| Connected | `wordcraft-connected` | Verifikasi visual, klik, screenshot, atau user ingin melihat aplikasi | Terhubung ke aplikasi WordCraft pada port `7981` |

Aturan pemilihan mode:

- Gunakan `wordcraft-headless` untuk menyusun isi dokumen.
- Gunakan `wordcraft-connected` hanya jika perlu interaksi UI atau verifikasi visual langsung.
- Jangan menjalankan dua server WordCraft pada file yang sama secara bersamaan.
- Jika berpindah mode, simpan dan tutup dokumen terlebih dahulu.

## Alur Kerja

### Fase 0 - Intake Brief

Kumpulkan informasi berikut. Jika user sudah memberikan sebagian, jangan bertanya ulang.

- Jenis dokumen.
- Topik atau judul.
- Audiens atau pembaca.
- Panjang target.
- Struktur atau bab yang diinginkan.
- Gaya bahasa.
- Kebutuhan referensi dan format sitasi.
- Lokasi output dan format akhir.

Jika jenis dokumen belum jelas, tanyakan. Jika dokumen panjang, ajukan outline terlebih dahulu untuk disetujui.

### Fase 1 - Gerbang Referensi

Jalankan pertanyaan wajib pada bagian "Gerbang Referensi Wajib".

Jangan melewati fase ini untuk jurnal, skripsi, laporan, makalah, atau dokumentasi.

### Fase 2 - Pilih Mode dan Siapkan Lingkungan

Untuk mode headless:

- Pastikan server `wordcraft-headless` terhubung di panel MCP Copilot App.
- Tidak perlu menyalakan aplikasi WordCraft.
- Tidak perlu port.

Untuk mode connected:

- Nyalakan WordCraft dengan control port `7981`.
- Pastikan server `wordcraft-connected` terhubung.
- Verifikasi port benar-benar listen sebelum memanggil tool.

### Fase 3 - Susun Dokumen

1. Tentukan struktur dokumen.
2. Kumpulkan fakta dan referensi yang valid.
3. Buat draf per bagian.
4. Periksa konsistensi istilah, ejaan, dan gaya bahasa.
5. Pastikan tidak ada klaim tanpa dasar.

### Fase 4 - Tulis ke WordCraft

Gunakan tool MCP WordCraft secara berurutan:

1. `new_document` untuk membuat dokumen baru. Pilih template `blank`, `sample`, `letter`, `resume`, atau `report` sesuai kebutuhan.
2. `type_text` untuk menulis paragraf. Gunakan `paragraphs: true` jika ingin memecah baris menjadi paragraf.
3. `execute` atau `batch` untuk formatting, tabel, gambar, heading, dan fitur lainnya.
4. `list_commands` untuk menemukan ID command yang tepat jika tidak yakin. Jangan menebak ID command.
5. `save_document` untuk menyimpan ke `.docx`, `.pdf`, `.odt`, `.rtf`, `.html`, `.txt`, atau `.json`.

Untuk dokumen akademik atau referensi:

- Gunakan `list_commands` dengan query `citation`, `bibliography`, `toc`, atau `footnote` untuk menemukan command yang tersedia pada versi WordCraft yang terpasang.
- Gunakan fitur sitasi natif WordCraft untuk APA, MLA, Chicago, atau IEEE.
- Jika user meminta gaya lain di luar empat gaya tersebut, konfirmasikan bahwa WordCraft mungkin tidak mendukung otomatis. Buat secara manual dengan konsistensi tinggi dan tandai bahwa itu bukan hasil auto-format WordCraft.

### Fase 5 - Verifikasi dan QA

Lakukan pemeriksaan berikut:

- Karakter `–` dan `—` tidak ada.
- Tidak ada token Markdown mentah.
- Heading menggunakan style natif, bukan `#`.
- Daftar menggunakan list natif, bukan `-` atau `*` mentah.
- Tabel menggunakan tabel natif, bukan pipa Markdown.
- Semua sitasi dalam teks memiliki entri bibliografi.
- Semua entri bibliografi dirujuk dalam teks.
- Tidak ada placeholder yang belum diselesaikan.
- File dapat dibuka kembali.
- Halaman dapat dirender.

Jika ada pelanggaran:

1. Perbaiki.
2. Simpan ulang.
3. Verifikasi ulang.
4. Jangan laporkan selesai sebelum bersih.

### Fase 6 - Simpan dan Serah Terima

Simpan file dengan nama yang jelas dan path yang disetujui user.

Laporan akhir minimal berisi:

- Path file.
- Format file.
- Jenis dokumen.
- Referensi digunakan atau tidak.
- Gaya sitasi jika ada.
- Verifikasi yang sudah dilakukan.
- Catatan atau limitasi.

## Menyalakan Control Port WordCraft

Gunakan langkah ini hanya untuk mode connected.

### 1. Cari executable aplikasi

```powershell
$dir = "~\wordcraft-[version]-windows-x64-portable"
Get-ChildItem $dir -Filter "wordcraft*.exe" | Select-Object Name, FullName
```

Cari `wordcraft.exe`. Jangan mengganti dengan `wordcraft-cli.exe` karena CLI bukan aplikasi GUI.

### 2. Nyalakan dengan control port

```powershell
$app = "..\wordcraft.exe"
Start-Process -FilePath $app -ArgumentList "--control", "7981"
Start-Sleep -Seconds 2
Get-NetTCPConnection -LocalPort 7981 -State Listen -ErrorAction SilentlyContinue
```

Jika port sudah listen, aplikasi siap dikendalikan.

Jika port belum listen:

- Tunggu beberapa detik lagi.
- Periksa apakah aplikasi benar-benar berjalan.
- Jangan langsung memanggil tool `wordcraft-connected`.

### 3. Jika port 7981 sudah dipakai

Jangan mematikan proses secara paksa. Pilihan yang aman:

- Gunakan instance WordCraft yang sudah berjalan.
- Atau pilih port lain, misalnya `7982`, lalu sesuaikan argumen MCP `wordcraft-connected`.

Contoh:

```text
mcp --connect 127.0.0.1:7982
```

### 4. Hubungkan MCP

Pastikan konfigurasi MCP berisi:

```json
{
  "mcpServers": {
    "wordcraft-connected": {
      "type": "local",
      "command": "wordcraft-cli.exe",
      "args": ["mcp", "--connect", "127.0.0.1:7981"]
    }
  }
}
```

## Referensi dan Sitasi

### Gaya yang Didukung WordCraft

WordCraft mendukung sitasi dan bibliografi dalam gaya:

- APA
- MLA
- Chicago
- IEEE

### Prinsip Anti-Halusinasi Referensi

1. Jangan mengarang sumber.
2. Jangan mengarang DOI atau URL.
3. Jangan mengarang nama penulis atau tahun.
4. Jika metadata tidak lengkap, tanyakan kepada user.
5. Jika user memberikan PDF atau tautan, ekstrak metadata dari sumber tersebut.
6. Jika agen memiliki akses pencarian web, verifikasi sumber sebelum memasukkannya.
7. Jangan menambahkan referensi yang tidak benar-benar dirujuk dalam teks.

### Alur Sitasi

1. Kumpulkan daftar sumber yang valid.
2. Tentukan gaya sitasi.
3. Gunakan `list_commands` untuk menemukan command sitasi yang tersedia.
4. Sisipkan sitasi dalam teks.
5. Buat daftar pustaka atau bibliografi.
6. Verifikasi pasangan sitasi dan entri bibliografi.
7. Periksa konsistensi tanda baca dan urutan.

## Format dan Tipografi

### Heading

Gunakan style heading natif WordCraft. Jangan menulis `#`, `##`, atau `###` sebagai teks.

### Penekanan

Gunakan format bold, italic, atau underline natif. Jangan menulis `**`, `*`, atau `__` sebagai teks.

### Daftar

Gunakan fitur list natif WordCraft. Jangan menulis `-`, `*`, atau `1.` sebagai teks mentah.

### Tabel

Gunakan tabel natif WordCraft. Jangan menggunakan sintaks pipa Markdown.

### Tanda Hubung

Gunakan hyphen `-` untuk:

- Rentang angka, misalnya `2020-2024`.
- Pemisah frasa.
- Pengganti en dash dan em dash.

### Format Output

Default:

- `.docx`

Opsional jika diminta:

- `.pdf`
- `.odt`
- `.rtf`
- `.html`
- `.txt`

Dilarang:

- `.md` sebagai output dokumen.

## Quality Gates

Sebelum menyatakan selesai, semua gate berikut harus terpenuhi:

- [ ] User sudah menjawab pertanyaan referensi untuk dokumen akademik atau dokumentasi.
- [ ] Tidak ada karakter `–` atau `—`.
- [ ] Tidak ada token Markdown mentah.
- [ ] Heading, list, dan tabel menggunakan fitur natif.
- [ ] Tidak ada referensi yang dikarang.
- [ ] Semua sitasi dan entri bibliografi konsisten.
- [ ] Tidak ada placeholder yang tidak dilaporkan.
- [ ] File berhasil disimpan.
- [ ] File berhasil dibuka kembali.
- [ ] Dokumen berhasil dirender minimal halaman pertama dan terakhir.
- [ ] Laporan akhir disampaikan kepada user.

## Troubleshooting

### Server MCP tidak terhubung

- Pastikan path `wordcraft-cli.exe` benar.
- Pastikan argumen `mcp` atau `mcp --connect` benar.
- Mulai sesi baru di Copilot App setelah mengubah konfigurasi.
- Periksa panel MCP untuk status server.

### Mode connected gagal

- Pastikan aplikasi WordCraft berjalan.
- Pastikan control port `7981` listen.
- Pastikan tidak ada instance lain yang memakai port yang sama.
- Jangan gunakan `--automation-read-root` atau `--automation-write-root` bersama `--connect` karena keduanya tidak dapat digabungkan.

### Dokumen berisi karakter terlarang

- Baca ulang dengan `get_text`.
- Cari `–` dan `—`.
- Ganti dengan `-`.
- Simpan ulang.
- Verifikasi ulang.

### Dokumen terlihat seperti Markdown

- Periksa apakah agen menulis literal `#`, `**`, `-`, atau pipa tabel.
- Hapus literal tersebut.
- Terapkan formatting natif WordCraft.
- Simpan dan verifikasi ulang.

### Referensi tidak lengkap

- Jangan menambal dengan tebakan.
- Tanyakan kepada user.
- Tandai sebagai `[PERLU KONFIRMASI]` pada draf kerja.
- Jangan simpan sebagai final sebelum lengkap.

## Contoh Perintah yang Dapat Dijalankan Agen

### Membuat dokumen headless

```text
Gunakan wordcraft-headless untuk membuat dokumen baru bertipe report.
Tulis judul, pendahuluan, tiga bagian isi, dan kesimpulan.
Simpan sebagai DOCX di folder output yang disetujui user.
Verifikasi tidak ada Markdown, en dash, atau em dash.
```

### Mengendalikan aplikasi yang berjalan

```text
Nyalakan WordCraft dengan control port 7981.
Gunakan wordcraft-connected untuk membuka dokumen yang sudah dibuat.
Ambil screenshot halaman pertama.
Periksa apakah heading dan tabel dirender dengan benar.
```

### Dokumen akademik dengan referensi

```text
User meminta skripsi. Tanyakan apakah perlu referensi dan gaya apa.
Jika user memilih APA, kumpulkan sumber yang valid, gunakan fitur sitasi WordCraft,
buat bibliografi, lalu verifikasi bahwa semua sitasi dan entri bibliografi konsisten.
Jangan mengarang sumber.
```

## Prinsip Akhir

- Dokumen adalah produk natif, bukan Markdown.
- Fakta harus terverifikasi.
- Referensi tidak boleh dikarang.
- Setiap klaim selesai harus disertai bukti verifikasi.
- Jika ragu, tanyakan kepada user.