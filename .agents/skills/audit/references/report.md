# Format laporan

Keluarkan HANYA format ini, dalam Bahasa Indonesia; path file relatif terhadap root repo. Urutkan temuan dari severity tertinggi. Kategori tanpa temuan diisi "—".

```markdown
**Verdict:** BLOCK / FIX BEFORE MERGE / OK WITH NOTES
**Scope:** mode + file/ref yang diaudit
**Stack terdeteksi:** bahasa + framework (+ versi bila diketahui)
**Tool dijalankan:** perintah + ringkasan hasil (pass/fail/jumlah error/jumlah advisory)

### [CRITICAL] wajib diperbaiki sebelum merge/deploy
(security, data loss/korupsi, bug pasti terjadi)

### [WARNING] potensi masalah
(edge case, performance, test lemah, dependency, kesiapan production)

### [PRE-EXISTING] bug/test gagal lama, bukan dari perubahan ini

### Test yang disarankan
(1 baris per skenario yang paling penting ditambahkan)

### Tidak ditemukan masalah pada
(1 baris per dimensi yang sudah diperiksa)

### Keterbatasan
(yang tidak diaudit/dijalankan dan alasannya)
```

## Contoh satu temuan
```markdown
- `app/Http/Controllers/OrderController.php:42` — Order diambil tanpa cek kepemilikan.
  - Skenario: user A memanggil `GET /orders/{id}` dengan id milik user B → data order B terbaca.
  - Status: CONFIRMED
  - Arah fix: tambahkan `$this->authorize('view', $order)` atau scope query ke `auth()->id()`.
```
