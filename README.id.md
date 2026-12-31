# kvgate

[![check](https://github.com/karsawave/kvgate/actions/workflows/check.yml/badge.svg)](https://github.com/karsawave/kvgate/actions/workflows/check.yml)
[![release](https://img.shields.io/github/v/release/karsawave/kvgate)](https://github.com/karsawave/kvgate/releases)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[English](README.md) · **Bahasa Indonesia**

kvgate (Karsa Wave Gate) adalah skill audit kode yang ketat dan read-only untuk AI coding agent. Jalankan dengan `/kvgate`. Skill ini memeriksa perubahan kode (atau seluruh repo) dari sisi security, bug logika, integritas data, performance, kualitas test, dependency, dan kesiapan production, lalu memberi satu verdict: **BLOCK**, **FIX BEFORE MERGE**, atau **OK WITH NOTES**.

Skill ini mengikuti format terbuka [Agent Skills](https://agentskills.io/specification), sehingga bisa dipakai di AI builder apa pun yang mendukung skill (Claude Code, Codex, GitHub Copilot, Gemini CLI, Cursor, dan lainnya).

Laporan audit ditulis dalam Bahasa Indonesia secara default. Untuk laporan berbahasa Inggris, lihat [Mengganti bahasa laporan](#mengganti-bahasa-laporan).

## Isi

- [Fitur](#fitur)
- [Instalasi](#instalasi)
- [Cara pakai](#cara-pakai)
- [Contoh hasil](#contoh-hasil)
- [Model keamanan](#model-keamanan)
- [Kustomisasi](#kustomisasi)
- [Keterbatasan](#keterbatasan)
- [Dokumentasi](#dokumentasi)
- [Skill terkait](#skill-terkait)
- [Berkontribusi](#berkontribusi)

## Fitur

- **Semua bahasa:** PHP, JS/TS, Python, Dart/Flutter, Go, Rust, Java/Kotlin, C#, Ruby, Swift, Elixir, SQL, Docker/CI.
- **7 area audit:** logika dan edge case, integritas data, security (OWASP Top 10 + API), performance, kualitas test, dependency dan supply chain, kesiapan production.
- **Temuan berbasis bukti:** setiap temuan punya `file:line`, skenario gagal yang konkret, status `CONFIRMED`/`PLAUSIBLE`, dan arah perbaikan 1-2 baris.
- **Langkah membantah diri sendiri:** agent mencoba membuktikan setiap temuannya salah sebelum melaporkannya, sehingga false positive berkurang.
- **Read-only:** tidak pernah mengubah file, menginstal dependency, atau membaca secret.
- **Progressive disclosure:** `SKILL.md` ringkas, detail dimuat dari `references/` hanya saat dibutuhkan.

## Instalasi

### AI builder apa pun

Salin atau symlink `skills/kvgate/` ke folder skill yang dibaca tool kamu:

| Tool | Folder skill project |
|---|---|
| Codex dan agent lain yang membaca `.agents` | `.agents/skills/kvgate/` |
| GitHub Copilot | `.github/skills/kvgate/` |
| Gemini CLI | `.gemini/skills/kvgate/` |
| Cursor | `.cursor/skills/kvgate/` |
| Tool lain | Arahkan tool ke `SKILL.md`, atau tempel isinya sebagai instruksi |

Nama folder bisa berbeda antar tool dan versi, jadi cek dokumentasi tool kamu.

```bash
# Contoh: salin ke project lain untuk GitHub Copilot
mkdir -p /path/ke/project/.github/skills
cp -r skills/kvgate /path/ke/project/.github/skills/
```

### Claude Code, satu project

```bash
bash install.sh --project /path/ke/project
```

Ini menambahkan perintah `/kvgate`, subagent `kvgate-auditor` yang terisolasi, dan hook penjaga, plus `.agents/skills/kvgate/` untuk agent lain. Installer menulis `.claude/settings.json` hanya kalau project belum punya. Kalau sudah ada, gabungkan sendiri [claude-code/settings.json](claude-code/settings.json) ke dalamnya, karena hook belum aktif sebelum itu.

Kebutuhan: `git`, `bash`, dan `jq` (atau `python3`) untuk hook. Di Windows, jalankan Claude Code dari Git Bash atau WSL.

### Claude Code, semua project

Pasang kvgate sekali untuk semua project, ke `~/.claude/skills`, `~/.claude/agents`, dan `~/.claude/hooks`:

```bash
bash install.sh
```

Lalu tambahkan hook ke `~/.claude/settings.json` (gabungkan dengan `hooks` yang sudah ada):

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash|Read|Grep",
        "hooks": [{ "type": "command", "command": "bash \"$HOME/.claude/hooks/kvgate-guard.sh\"" }]
      }
    ]
  }
}
```

Hook hanya bekerja untuk subagent `kvgate-auditor`, jadi sesi biasa kamu tetap punya akses penuh, termasuk membaca `.env` saat kamu memintanya. Jalankan ulang `install.sh` setiap kali update.

### Validasi skill (opsional)

Pasang validator `skills-ref` dari repo [agentskills](https://github.com/agentskills/agentskills), lalu jalankan. CI melakukan hal yang sama dengan commit yang dikunci (lihat `.github/workflows/check.yml`).

```bash
pip install "git+https://github.com/agentskills/agentskills.git#subdirectory=skills-ref"
skills-ref validate skills/kvgate
```

## Cara pakai

### Claude Code

| Perintah | Yang diaudit |
|---|---|
| `/kvgate` | Perubahan kerja: `git diff HEAD` + file untracked |
| `/kvgate full` | Seluruh repo (file berisiko tinggi didahulukan) |
| `/kvgate src/api` | Perubahan di path itu; jika tidak ada, seluruh isi path |
| `/kvgate main` | Branch saat ini terhadap `main` + perubahan yang belum di-commit |
| `/kvgate main..feature` | Range commit |
| `/kvgate a1b2c3d` | Satu commit |

Claude juga bisa menjalankan kvgate sendiri saat kamu meminta code review atau cek kesiapan merge, dan [kwav](https://github.com/karsawave/kwav) menjalankannya lewat `/kwav gate` (alias `/kwav gerbang`). Subagent `kvgate-auditor` dan hook penjaga tetap berlaku di kedua cara.

### Agent lain

Minta dengan bahasa biasa. Deskripsi skill memberi tahu agent kapan harus memuatnya:

- "Audit perubahan kerja saya."
- "Lakukan security review branch ini terhadap main."
- "Audit folder `src/payments` sebelum deploy."
- "Cek bug di commit a1b2c3d."

### Mengganti bahasa laporan

Format laporan ada di `skills/kvgate/references/report.md` dan secara default berbahasa Indonesia. Untuk laporan berbahasa Inggris, pilih salah satu:
- tambahkan "write the report in English" di permintaan, atau
- ubah baris pertama `report.md` agar mewajibkan bahasa Inggris, lalu terjemahkan judul-judulnya.

## Contoh hasil

```markdown
**Verdict:** BLOCK
**Scope:** mode diff - git diff HEAD (3 file)
**Stack terdeteksi:** PHP 8.3, Laravel 11
**Tool dijalankan:** vendor/bin/phpunit - 42 pass, 1 fail; composer audit - 0 advisory

### [CRITICAL] wajib diperbaiki sebelum merge/deploy
- `app/Http/Controllers/OrderController.php:42` - Order diambil tanpa cek kepemilikan.
  - Skenario: user A memanggil `GET /orders/{id}` dengan id milik user B → data order B terbaca.
  - Status: CONFIRMED
  - Arah fix: tambahkan `$this->authorize('view', $order)` atau scope query ke `auth()->id()`.
```

## Model keamanan

| Lapisan | Claude Code | Tool lain |
|---|---|---|
| Instruksi di `SKILL.md` + `references/safety.md` | ya | ya |
| Subagent terisolasi tanpa tool Write/Edit | ya | tergantung tool |
| Hook `kvgate-guard` yang memblokir perintah tulis/instal/berantai | ya | tidak |
| File secret diblokir untuk Read/Grep (hook, khusus auditor) dan oleh deny rule (instalasi project) | ya | pakai pengaturan ignore/izin di tool kamu |

Di tool tanpa hook, perilaku read-only hanya bergantung pada kepatuhan agent terhadap instruksi. Jika bisa, jalankan audit di sandbox atau dengan mode izin read-only / minta konfirmasi sebelum bertindak.

### Batas jaminan

Hook `kvgate-guard` adalah penyaring best-effort, bukan sandbox. Hook ini menggabungkan allowlist perintah dengan denylist flag tulis/eksekusi. Tool punya banyak flag, jadi celah baru bisa muncul. Celah yang diketahui:
- Hook tidak bisa mencegah `git show <commit>` atau `git log -p` menampilkan file secret yang sudah ter-commit. Skill menginstruksikan agent untuk melaporkan file itu tanpa mengutip isinya.
- Hook hanya aktif jika input hook memuat `agent_type: "kvgate-auditor"` (Claude Code 2.1.x). Tanpa field itu, yang tersisa hanya `allowed-tools` yang sempit dan subagent tanpa Write/Edit.
- Test dan linter tetap mengeksekusi kode project.

Untuk kode yang tidak tepercaya, jalankan audit di container atau VM tanpa secret dan tanpa akses tulis ke apa pun yang penting. Jalankan `bash hooks/test-kvgate-guard.sh` setiap kali hook diubah.

## Kustomisasi

- **Menambah perintah test/analyzer:** perbarui tabel di `references/safety.md`, daftar `allowed-tools` di `claude-code/skill-frontmatter.md`, dan regex `allowed` di `hooks/kvgate-guard.sh`.
- **Menambah pemeriksaan bahasa:** tambahkan di `references/checklist.md`.
- **Menguji hook** (jalankan setiap kali `kvgate-guard.sh` diubah; tambahkan kasus untuk setiap aturan baru):
  ```bash
  bash hooks/test-kvgate-guard.sh
  ```

## Keterbatasan

- Test dan linter mengeksekusi kode project (`conftest.py`, bootstrap PHPUnit, config ESLint/Jest, `build.rs`). Audit kode yang tidak tepercaya di dalam container atau sandbox.
- Test yang menyentuh database hanya dijalankan jika konfigurasi test jelas memakai database terpisah.
- Dependency tidak pernah diunduh. Tool yang butuh dependency yang belum terpasang dilewati dan dicatat di bagian Keterbatasan laporan.
- Audit oleh AI tidak membuktikan kode bebas bug. Tetap gunakan CI, code review manusia, dan monitoring production.

## Dokumentasi

Tutorial langkah demi langkah ada di [docs/](docs/README.id.md):

- [Gate pertama](docs/getting-started/first-gate.id.md): pasang, daftarkan hook, jalankan `/kvgate`, baca verdict
- [Memilih target](docs/targets/choose-a-target.id.md): diff kerja, path, branch, range, commit, atau `full`
- [Hook penjaga](docs/safety/guard-hook.id.md): apa yang diizinkan dan diblokir, self-test, langkah saat perintah aman diblokir

Catatan rilis ada di [CHANGELOG.md](CHANGELOG.md) (bahasa Inggris).

## Skill terkait

kvgate bisa dipakai sendiri. Skill lain dari keluarga yang sama ini opsional, masing-masing di repo sendiri:

| Skill | Kegunaan |
|---|---|
| [kwav](https://github.com/karsawave/kwav) | Mengaudit seluruh proyek atau satu bidang, lalu menyimpan laporan |
| [kvemo](https://github.com/karsawave/kvemo) | Riwayat temuan audit: terbuka, diperbaiki, muncul lagi |
| [kvmap](https://github.com/karsawave/kvmap) | Apa saja yang terkena perubahan sebuah fungsi atau file |
| [GuShot](https://github.com/karsawave/gushot) | Screenshot untuk buku panduan |
| [kvidi](https://github.com/karsawave/kvidi) | Video, demo aplikasi, dan tutorial |
| [kvarti](https://github.com/karsawave/kvarti) | Artikel untuk blog atau website, dengan metadata SEO dan GEO |

## Berkontribusi

```
skills/kvgate/                  # Skill portabel (berlaku di semua tool)
  SKILL.md                      # Alur kerja, aturan temuan, verdict
  references/                   # scope, safety, checklist, format laporan
agents/kvgate-auditor.md        # Subagent yang dibatasi ke Read, Grep, Glob, Bash
hooks/                          # kvgate-guard.sh dan self-test-nya
claude-code/                    # Frontmatter dan settings khusus Claude Code
install.sh                      # Memasang semuanya untuk Claude Code
docs/                           # Tutorial
```

Jalankan self-test hook sebelum mengirim perubahan:

```bash
bash hooks/test-kvgate-guard.sh
```

CI menjalankannya di setiap push ke `main` dan setiap pull request, bersama `skills-ref validate`, cek bahwa `version` di `SKILL.md` sama dengan judul teratas [CHANGELOG.md](CHANGELOG.md), dan pemindaian em dash, en dash, karakter elipsis, serta tanda kutip melengkung. Setiap halaman docs dibuat berpasangan: `name.md` dan `name.id.md`.

Verdict yang salah, temuan palsu atau terlewat, perintah aman yang diblokir hook, dan ide bisa dikirim lewat [issues](https://github.com/karsawave/kvgate/issues/new/choose).

## Lisensi

[MIT](LICENSE)
