# Aturan keamanan & read-only

Berlaku untuk semua agent. Di Claude Code aturan ini juga ditegakkan oleh hook `.claude/hooks/kvgate-guard.sh`; di agent lain, patuhi secara manual.

## File yang dilarang dibaca
- **Secret:** `.env*` (kecuali `.env.example` dan `.env.testing`), `*.pem`, `*.key`, `*.p8`, `*.p12`, `*.pfx`, `*.jks`, `*.keystore`, `id_rsa*`, `id_ed25519*`, `credentials*.json`, `service-account*.json`, `secrets.json/yml/yaml`, `*.tfvars`, `.npmrc`, `.pypirc`, `.netrc`/`_netrc`, `.git-credentials`, `.htpasswd`. Nama dicocokkan tanpa peka huruf (`.ENV` = `.env`).
- **Dependency/build:** `vendor/`, `node_modules/`, `build/`, `dist/`, `target/`, `bin/`, `obj/`, `out/`, `.gradle/`, `.dart_tool/`, `Pods/`, `.venv/`, `venv/`, `__pycache__/`, `_build/`, `deps/`, `.next/`, `.nuxt/`.
  - File yang **muncul di diff tetap wajib diaudit** walaupun berada di folder di atas (kecuali secret). Keberadaan folder dependency boleh dicek, isinya tidak dibaca.
- **Pengecualian terbatas:** konfigurasi test (`phpunit.xml`, `phpunit.xml.dist`, `.env.testing`, `pytest.ini`, `conftest.py`, `appsettings.Test*.json`, `application-test.*`, `config/test.exs`, `jest.config.*`, `vitest.config.*`) boleh dibaca HANYA untuk memastikan test memakai DB terpisah. Jangan mengutip credential, token, password, atau connection string.
- File secret yang muncul di diff atau ter-track di git → laporkan sebagai temuan security **tanpa** mengutip isinya.
- **Batasan yang diketahui:** secret yang sudah ter-commit tetap bisa tercetak lewat `git show <commit>`, `git log -p`, atau `git show <hash-blob>` tanpa menyebut namanya. Jangan mencari hash blob file secret; jika isi secret terlanjur tampil di output, jangan mengutipnya.

## Perintah shell
- Project **tidak boleh diubah, dibuat, atau dihapus**. Artefak cache dari test runner/analyzer diperbolehkan.
- Satu perintah tunggal per eksekusi: tanpa `&&`, `;`, `|`, redirect `>`/`<`, atau `$(...)`. Tulis argumen **tanpa quote, backslash, atau tab** (mis. `git log --format=%h`, bukan `--format="%h"`).
- Jangan menyebut path file secret sebagai argumen perintah apa pun (mis. `git show HEAD:.env`); aturan file terlarang berlaku juga lewat shell.
- Grep di folder: pakai `output_mode` `files_with_matches` atau `count`, lalu baca file yang relevan satu per satu dengan Read. Mode `content` hanya untuk satu file (di Claude Code, hook memblokir `content` pada folder).
- `php artisan test` hanya dengan `--env=testing` atau tanpa `--env`.
- Tanpa wildcard, glob, brace, atau magic pathspec (`*`, `?`, `[`, `{`, `:(`); sebut path secara eksplisit.
- Maven/Gradle: sesudah `test` hanya flag (`-pl`, `-Dtest=...`, `--tests ...`), tanpa goal/task tambahan. `gitleaks` tepat satu `--redact` (atau `--redact=100`). Jangan `cd`; pakai argumen path/config (mis. `pytest packages/api`, `npx --no-install tsc --noEmit -p packages/web`).
- Dilarang flag/subkomando yang menulis file atau mengubah dependency: `--fix`, `--write`, `--output`, `-o`, `-u`, `--update*`, `--coverage*`, `--cov*`, `-coverprofile`, `--collect`, `--log-*`, `--junit*`, `--report*`, `--baseline`, `--generate-baseline`, `--set-baseline`, `--alter`, `--update-goldens`, `--snapshot-update`, `rubocop -a/-A`, `--ext-diff`, `--textconv`, `--no-index`, `--autocorrect*`, `rubocop -x`, `--auto-gen-config`, Go `-exec`/`-toolexec`/`-vettool`/`-*profile`/`-trace`/`-outputdir`, `--*-report`, `--generateTrace`, `--testdox-*`, `--logger`, `--results-directory`, `--diag`, `--pastebin`, `--init`, `--basetemp`, `--add-noqa`, `go test -c`, flag panjang berawalan `--out*`, `--write*`, `--init*`, `--generate*`, `--migrate*`, `--recreate*`, `--export*`, `--debug` (tanpa peka huruf, mis. `--outputFile`), bentuk dua strip flag Go (`--exec`), alias `dotnet test -l/-d/-r/-o`, serta `fix`, `format`, `fmt`, `install`, `add`, `update`, `upgrade`, `tidy`, `get`, `restore`. (`git status -uall` boleh.)
- Dilarang menjalankan script via `npm run`, `yarn`, `pnpm`, `composer run`, `make`, `rake`, atau task runner lain.

## Perintah yang diizinkan
| Kategori | Perintah |
|---|---|
| Git (read-only) | `git status`, `git diff`, `git log`, `git show`, `git ls-files`, `git rev-parse`, `git merge-base`, `git blame`, `git branch --show-current` |
| PHP | `php -l`, `php artisan test`, `php spark test`, `vendor/bin/phpunit`, `vendor/bin/pest`, `vendor/bin/phpstan`, `vendor/bin/psalm`, `composer audit` |
| JS/TS | `node --check`, `npx --no-install tsc --noEmit`, `npx --no-install eslint`, `npx --no-install jest`, `npx --no-install vitest run`, `npx --no-install astro check`, `npm audit` |
| Python | `pytest`, `python -m pytest`, `ruff check`, `mypy`, `pip-audit` (atau versi `.venv/bin/`) |
| Dart/Flutter | `flutter test --no-pub`, `flutter analyze --no-pub`, `dart analyze` |
| Go | `GOPROXY=off go test`, `GOPROXY=off go vet`, `govulncheck` |
| Rust | `cargo test --offline`, `cargo clippy --offline`, `cargo audit` |
| JVM / .NET | `./gradlew test --offline`, `mvn -o test`, `dotnet test --no-restore` |
| Ruby / Swift / Elixir | `bundle exec rspec`, `bundle exec rubocop`, `swift test --disable-automatic-resolution`, `mix test` |
| Secret scan | `gitleaks` hanya dengan `--redact`, tanpa `-r`/`--report-path` |
| Verifikasi hook (Claude Code) | `bash .claude/hooks/test-kvgate-guard.sh` (persis, tanpa argumen) |

## Dependency & jaringan
- **Jangan mengunduh dependency.** Python, Ruby, Dart, Elixir: jalankan HANYA jika dependency sudah terpasang (`.venv/`, gems, `.dart_tool/`, `deps/`). Gradle wrapper hanya jika distribusinya sudah ada. Jika tidak, catat di Keterbatasan.
- Pengecualian jaringan: `npm audit`, `composer audit`, `pip-audit`, `govulncheck`, `cargo audit` (hanya membaca database advisory, tanpa `fix`).

## Kode tidak tepercaya & database
- Test/linter mengeksekusi kode project (`conftest.py`, `build.rs`, skrip Gradle, config ESLint/Jest, bootstrap PHPUnit). Jika diff menambah/mengubah file semacam itu dengan isi mencurigakan (akses jaringan, membaca secret, menulis file, `exec`), JANGAN jalankan tool yang memuatnya; laporkan sebagai temuan dan catat di Keterbatasan.
- Sebelum test yang menyentuh database: pastikan konfigurasi test memakai DB terpisah, SQLite in-memory, atau container test. Jika tidak bisa dipastikan, JANGAN jalankan dan catat di Keterbatasan.
