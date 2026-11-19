# Tooling Claude Code: `/audit`

Skill audit kode **read-only** untuk security, bug, data integrity, performance, test, dependency, dan kesiapan production. Mendukung semua bahasa utama (PHP, JS/TS, Python, Dart/Flutter, Go, Rust, Java/Kotlin, C#, Ruby, Swift, Elixir, SQL, Docker/CI).

## Cara pakai

| Perintah | Yang diaudit |
|---|---|
| `/audit` | Perubahan kerja: `git diff HEAD` + file untracked |
| `/audit full` | Seluruh repo (diprioritaskan ke file berisiko tinggi) |
| `/audit app/Http` | Perubahan di path itu; jika tidak ada perubahan, seluruh isi path |
| `/audit main` | Perubahan branch saat ini terhadap `main` (`git diff main...HEAD`) + perubahan kerja |
| `/audit main..feature` | Range commit |
| `/audit a1b2c3d` | Satu commit (`git show`) |

Hasilnya berupa laporan dengan verdict **BLOCK / FIX BEFORE MERGE / OK WITH NOTES**, berisi temuan `file:line`, skenario gagal, status CONFIRMED/PLAUSIBLE, arah fix, dan test yang disarankan.

## Komponen

| File | Fungsi |
|---|---|
| `skills/audit/SKILL.md` | Instruksi audit, scope, aturan temuan, dan format laporan. Berjalan di subagent terpisah (`context: fork`). |
| `agents/auditor.md` | Subagent dengan tool terbatas: `Read`, `Grep`, `Glob`, `Bash` (tanpa Write/Edit). |
| `hooks/audit-guard.sh` | Hook `PreToolUse`: hanya aktif untuk agent `auditor`. Allowlist perintah test/analyzer/git read-only, memblokir flag tulis (`--fix`, `-u`, `--output`, `--coverage`…), install dependency, `npm run`, dan chaining/pipe/redirect. |
| `settings.json` | Mendaftarkan hook + deny rule `Read` untuk file secret (`.env`, `*.pem`, `*.key`, credential, dll.). |

Hook didaftarkan di `settings.json` (bukan di frontmatter skill/agent) karena hook di frontmatter tidak terpanggil untuk subagent fork pada Claude Code 2.1.x. Hook mengenali auditor dari field `agent_type` di input hook, sehingga sesi utama tidak terpengaruh.

## Kebutuhan
- `bash` dan `jq` (atau `python3`) untuk hook. Di Windows, jalankan Claude Code dari Git Bash/WSL.
- Tool stack project yang sudah terpasang (mis. `vendor/`, `node_modules/`, `.venv/`). Auditor tidak akan mengunduh dependency.

## Batasan yang perlu diketahui
- Test/linter **mengeksekusi kode project** (`conftest.py`, bootstrap PHPUnit, config ESLint/Jest, `build.rs`). Untuk kode dari pihak yang tidak tepercaya, audit di container/sandbox.
- Test yang menyentuh DB hanya dijalankan jika konfigurasi test terbukti memakai DB terpisah.
- Audit oleh AI tidak menjamin kode bebas bug; tetap pakai CI, code review manusia, dan monitoring production.

## Menambah tool baru
Tambahkan perintahnya di dua tempat: `allowed-tools` pada `skills/audit/SKILL.md` dan regex `allowed` di `hooks/audit-guard.sh`. Uji hook secara manual:

```bash
echo '{"agent_type":"auditor","tool_name":"Bash","tool_input":{"command":"npx --no-install eslint --fix ."}}' | .claude/hooks/audit-guard.sh; echo "exit=$?"
```

Exit `2` berarti diblokir, `0` berarti diizinkan.
