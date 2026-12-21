# 1. Gate pertama

[English](first-gate.md) · **Bahasa Indonesia**

Di tutorial ini kamu memasang kvgate sekali untuk semua project di Claude Code, mendaftarkan hook penjaga, menjalankan audit, dan membaca verdict-nya.

```mermaid
flowchart LR
    A[install-global.sh] --> B[Daftarkan hook] --> C["/kvgate"] --> D[Baca verdict]
```

## Sebelum mulai

- Claude Code. Di Windows, jalankan dari Git Bash atau WSL.
- `git`, `bash`, dan `jq` atau `python3` (hook butuh salah satunya).
- Repo sudah di-clone: `git clone https://github.com/karsawave/kvgate.git`

Kalau kvgate cukup dipakai di satu project, salin saja `.agents/` dan `.claude/` ke root project itu. `.claude/settings.json` di project sudah mendaftarkan hook, jadi langkah 2 bisa dilewati.

## Langkah 1: pasang

Dari root repo kvgate:

```bash
bash install-global.sh
```

Script ini menyalin skill, subagent `kvgate-auditor`, dan hook ke `~/.claude/skills`, `~/.claude/agents`, dan `~/.claude/hooks` (atau ke `$CLAUDE_CONFIG_DIR` kalau diisi). Jalankan ulang setiap kali update.

## Langkah 2: daftarkan hook

Tambahkan ini ke `~/.claude/settings.json`. Kalau sudah ada `hooks`, gabungkan.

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

Hook hanya bekerja untuk subagent `kvgate-auditor`. Sesi biasa kamu tetap punya akses penuh.

## Langkah 3: jalankan

Buka Claude Code di project yang punya perubahan belum di-commit, lalu ketik:

```
/kvgate
```

Tanpa argumen, kvgate mengaudit `git diff HEAD` ditambah file untracked. Untuk target lain, lihat [tutorial 2](../targets/choose-a-target.id.md).

Audit berjalan di subagent `kvgate-auditor`. Subagent ini membaca perubahan dan kode di sekitarnya, menjalankan test dan analyzer yang sudah terpasang untuk stack kamu, dan mencoba membantah setiap temuan sebelum melaporkannya.

Kalau kamu juga memakai [kwav](https://github.com/karsawave/kwav), audit yang sama bisa dimulai dengan `/kwav gate [target]`. kwav menyerahkan pekerjaan ke kvgate, yang tetap berjalan di subagent `kvgate-auditor` sendiri dengan hook aktif.

## Langkah 4: baca verdict

Laporan ditulis dalam Bahasa Indonesia. Baris pertamanya adalah verdict:

| Verdict | Kapan |
|---|---|
| **BLOCK** | minimal satu temuan `[CRITICAL]` berstatus `CONFIRMED` |
| **FIX BEFORE MERGE** | ada `[CRITICAL]` berstatus `PLAUSIBLE`, atau `[WARNING]` yang berdampak ke data atau security |
| **OK WITH NOTES** | selain itu |

Setiap temuan punya `file:line`, skenario gagal yang konkret, status, dan arah fix singkat. `CONFIRMED` artinya terbukti dari kode atau hasil test. `PLAUSIBLE` artinya perlu kamu cek manual.

Baca juga bagian ini:

- `[PRE-EXISTING]`: test gagal dan bug lama yang sudah ada sebelum perubahan ini.
- `Keterbatasan`: apa yang tidak diaudit atau tidak dijalankan, dan alasannya. Kalau test suite dilewati, cakupan verdict lebih sempit dari yang kamu kira.

kvgate tidak pernah menyebut kode "aman". OK WITH NOTES artinya tidak ditemukan masalah pada bagian yang diperiksa, bukan berarti masalahnya tidak ada.

Berikutnya: [2. Memilih target](../targets/choose-a-target.id.md).
