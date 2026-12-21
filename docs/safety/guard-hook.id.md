# 3. Hook penjaga

[English](guard-hook.md) · **Bahasa Indonesia**

kvgate bersifat read-only. Di Claude Code ada tiga lapisan yang menjaganya. Halaman ini menjelaskan apa yang diizinkan dan diblokir tiap lapisan, cara menguji hook, dan langkah saat hook memblokir perintah yang menurut kamu aman.

## Lapisan

| Lapisan | Fungsinya |
|---|---|
| Subagent `kvgate-auditor` ([.claude/agents/kvgate-auditor.md](../../.claude/agents/kvgate-auditor.md)) | hanya punya Read, Grep, Glob, dan Bash. Tanpa tool Write atau Edit |
| `allowed-tools` di [.claude/skills/kvgate/SKILL.md](../../.claude/skills/kvgate/SKILL.md) | membatasi Bash ke perintah git read-only dan daftar tetap perintah test dan analyzer |
| Hook `kvgate-guard` ([.claude/hooks/kvgate-guard.sh](../../.claude/hooks/kvgate-guard.sh)) | memeriksa setiap panggilan Bash, Read, dan Grep sebelum jalan, dan memblokir yang melanggar aturan |

Hook hanya aktif kalau panggilan datang dari subagent `kvgate-auditor` (field `agent_type` di input hook). Sesi utama kamu tidak terpengaruh, jadi kamu tetap bisa membaca `.env` sendiri saat memintanya.

## Yang diizinkan hook

Perintah Bash dari allowlist di [references/safety.md](../../.agents/skills/kvgate/references/safety.md), misalnya:

- git read-only: `git status`, `git diff`, `git log`, `git show`, `git ls-files`, `git rev-parse`, `git merge-base`, `git blame`, `git branch --show-current`
- test dan analyzer yang tidak mengunduh apa pun: `vendor/bin/phpunit`, `npx --no-install eslint`, `pytest`, `ruff check`, `GOPROXY=off go test`, `cargo test --offline`, `mvn -o test`, `dotnet test --no-restore`, dan lainnya
- cek advisory: `npm audit`, `composer audit`, `pip-audit`, `govulncheck`, `cargo audit`
- `gitleaks` dengan tepat satu `--redact`
- self-test hook itu sendiri, persis `bash .claude/hooks/test-kvgate-guard.sh`

Read dan Grep ke file source biasa diizinkan.

## Yang diblokir hook

- Lebih dari satu perintah: `;`, `&`, `|`, redirect, `$(...)`, backtick, baris baru.
- Quote, backslash, dan tab, karena bisa menyamarkan flag.
- Wildcard, glob, brace, dan magic pathspec git (`*`, `?`, `[`, `{`, `:(`).
- Perintah di luar allowlist, termasuk `npm run`, `make`, dan task runner lain.
- Flag dan subkomando yang menulis file atau mengubah dependency, seperti `--fix`, `--write`, `-o`, `-u`, `--coverage`, `install`, `update`.
- File secret, dicocokkan dari nama: `.env` dan variannya (kecuali `.env.example` dan `.env.testing`), `*.pem`, `*.key`, `id_rsa*`, `credentials*.json`, `.npmrc`, dan lainnya. Berlaku untuk argumen Bash, path Read, serta path dan glob Grep.
- Grep mode `content` pada folder. Di folder, Grep hanya boleh mendaftar file atau jumlah, lalu Read membuka file satu per satu.
- `php artisan test --env` selain `--env=testing`.

Panggilan yang diblokir mendapat exit code 2 dan pesan yang diawali `Diblokir oleh kvgate-guard (read-only):`, diikuti alasan dan perintahnya. Auditor diinstruksikan untuk tidak mencari jalan pintas dan mencatat perintah itu di bagian `Keterbatasan` laporan.

Hook ini penyaring, bukan sandbox. Hook tidak bisa mencegah `git show` atau `git log -p` menampilkan secret yang sudah ter-commit, dan test tetap mengeksekusi kode project. Untuk kode yang tidak tepercaya, jalankan audit di container atau VM tanpa secret.

## Jalankan self-test

Dari root repo kvgate:

```bash
bash .claude/hooks/test-kvgate-guard.sh
```

Setiap kasus mencetak `ok` atau `FAIL` beserta perintahnya. Baris terakhir adalah `SEMUA LULUS` (exit code 0) atau `ADA YANG GAGAL` (exit code 1). Butuh `jq` atau `python3`. Jalankan setiap kali `kvgate-guard.sh` diubah. CI menjalankannya di setiap push dan pull request.

## Kalau perintah aman diblokir

1. Baca alasan di pesannya. Sering kali perintahnya cukup ditulis ulang: tanpa quote (`git log --format=%h`, bukan `--format="%h"`), satu perintah per panggilan, path eksplisit sebagai ganti wildcard.
2. Kalau tool-nya belum ada di allowlist dan memang read-only, tambahkan di tiga tempat: tabel di `references/safety.md`, `allowed-tools` di `.claude/skills/kvgate/SKILL.md`, dan regex `allowed` di `.claude/hooks/kvgate-guard.sh`. Tambahkan kasus `allow` untuknya di `test-kvgate-guard.sh`, lalu jalankan self-test.
3. Kalau kamu memasang secara global, jalankan lagi `bash install-global.sh` supaya `~/.claude/hooks` mendapat hook yang baru.
4. Kalau menurut kamu hook-nya salah, buka issue dengan template [wrong verdict or false finding](https://github.com/karsawave/kvgate/issues/new/choose) dan tempel pesan lengkapnya.

Kembali ke [daftar dokumentasi](../README.id.md).
