# Dokumentasi kvgate

[English](README.md) · **Bahasa Indonesia**

Tutorial singkat, diurutkan sesuai kebutuhan yang biasanya muncul.

| Tutorial | Yang dipelajari |
|---|---|
| [1. Gate pertama](getting-started/first-gate.id.md) | pasang kvgate untuk semua project, daftarkan hook, jalankan `/kvgate`, baca verdict |
| [2. Memilih target](targets/choose-a-target.id.md) | audit perubahan kerja, path, branch, range, commit, atau seluruh repo |
| [3. Hook penjaga](safety/guard-hook.id.md) | apa yang diizinkan dan diblokir subagent `kvgate-auditor` dan hook penjaga, self-test hook, langkah saat perintah aman diblokir |

Aturan yang diikuti agent ada di skill-nya: [SKILL.md](../.agents/skills/kvgate/SKILL.md) dan [references/](../.agents/skills/kvgate/references/). Catatan rilis ada di [CHANGELOG.md](../CHANGELOG.md) (bahasa Inggris).
