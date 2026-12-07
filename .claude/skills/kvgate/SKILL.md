---
name: kvgate
description: kvgate (Karsa Wave Gate). Audit kode read-only yang ketat untuk semua bahasa (security, logic, data integrity, performance, test quality, dependency, kesiapan production) dengan verdict BLOCK / FIX BEFORE MERGE / OK WITH NOTES. Gunakan saat pengguna meminta audit, code review, security review, atau cek kesiapan merge/deploy atas perubahan kerja, branch, range, commit, path, atau seluruh repo.
argument-hint: "[kosong=diff kerja | full | <path> | <branch> | <a>..<b> | <commit>]"
context: fork
agent: kvgate-auditor
disable-model-invocation: true
allowed-tools: Read, Grep, Glob, Bash(git status*), Bash(git diff*), Bash(git log*), Bash(git show*), Bash(git ls-files*), Bash(git rev-parse*), Bash(git merge-base*), Bash(git blame*), Bash(git branch --show-current), Bash(git -C * status*), Bash(git -C * diff*), Bash(git -C * log*), Bash(git -C * show*), Bash(git -C * ls-files*), Bash(git -C * rev-parse*), Bash(git -C * merge-base*), Bash(git -C * blame*), Bash(php -l *), Bash(node --check *), Bash(php artisan test*), Bash(php spark test*), Bash(vendor/bin/phpunit*), Bash(vendor/bin/pest*), Bash(vendor/bin/phpstan*), Bash(vendor/bin/psalm*), Bash(./vendor/bin/phpunit*), Bash(./vendor/bin/pest*), Bash(./vendor/bin/phpstan*), Bash(./vendor/bin/psalm*), Bash(composer audit*), Bash(npx --no-install tsc --noEmit*), Bash(npx --no-install eslint*), Bash(npx --no-install jest*), Bash(npx --no-install vitest run*), Bash(npx --no-install astro check*), Bash(npm audit*), Bash(pytest*), Bash(python -m pytest*), Bash(python3 -m pytest*), Bash(.venv/bin/pytest*), Bash(.venv/bin/ruff check*), Bash(.venv/bin/mypy*), Bash(.venv/bin/pip-audit*), Bash(ruff check*), Bash(mypy*), Bash(pip-audit*), Bash(flutter test --no-pub*), Bash(flutter analyze --no-pub*), Bash(dart analyze*), Bash(GOPROXY=off go test*), Bash(GOPROXY=off go vet*), Bash(govulncheck*), Bash(cargo test --offline*), Bash(cargo clippy --offline*), Bash(cargo audit*), Bash(./gradlew test --offline*), Bash(mvn -o test*), Bash(dotnet test --no-restore*), Bash(bundle exec rspec*), Bash(bundle exec rubocop*), Bash(swift test --disable-automatic-resolution*), Bash(mix test*), Bash(bash .claude/hooks/test-kvgate-guard.sh), Bash(gitleaks detect *), Bash(gitleaks git *), Bash(gitleaks dir *)
---

Argumen: `$ARGUMENTS`

Wrapper Claude Code untuk skill kanonik portabel di `.agents/skills/kvgate/`.

1. Baca `.agents/skills/kvgate/SKILL.md` (relatif terhadap root repo) dan ikuti seluruh instruksinya dengan argumen di atas.
2. Baca file `references/` yang dirujuk skill tersebut saat dibutuhkan (`safety.md` wajib dibaca sebelum menjalankan perintah apa pun).
3. Di Claude Code, aturan read-only juga ditegakkan oleh hook `kvgate-guard` (`.claude/settings.json`). Jika perintah diblokir, jangan mencari jalan pintas; catat di Keterbatasan.

Jika file kanonik tidak ditemukan, hentikan audit dan laporkan bahwa `.agents/skills/kvgate/SKILL.md` hilang.
