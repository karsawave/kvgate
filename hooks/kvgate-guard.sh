#!/usr/bin/env bash
# PreToolUse guard untuk agent `kvgate-auditor` (dipakai skill `/kvgate`).
# Didaftarkan di .claude/settings.json, tetapi HANYA aktif saat tool dipanggil oleh
# subagent `kvgate-auditor` (field `agent_type` di input hook). Sesi utama tidak terpengaruh.
# Menegakkan mode read-only pada Bash dengan ALLOWLIST perintah + DENYLIST flag tulis,
# dan memblokir Read/Grep ke file secret (matcher: Bash|Read|Grep).
# Exit 2 = perintah diblokir (alasan dikirim ke Claude lewat stderr).
# Fail-closed di dalam kvgate-auditor: jika input tidak bisa diparse, perintah diblokir.
# Bergantung pada field `agent_type` di input hook (Claude Code 2.1.x). Jika field itu
# tidak dikirim, hook tidak aktif; lapisan lain tetap: allowed-tools sempit + agent tanpa Write/Edit.
# Uji: bash .claude/hooks/test-kvgate-guard.sh

set -u
set -f  # matikan glob expansion saat memecah perintah menjadi token

input="$(cat)"

# Bukan agent kvgate-auditor → tidak diawasi.
printf '%s' "$input" | grep -Eq '"agent_type"[[:space:]]*:[[:space:]]*"kvgate-auditor"' || exit 0

# Parse sekali: tool, command, path, glob dipisah NUL (aman untuk baris baru di command).
if command -v jq >/dev/null 2>&1; then
  parse() { jq -j '[.tool_name, .tool_input.command, (.tool_input.file_path // .tool_input.path), .tool_input.glob, .tool_input.output_mode]
    | map((. // "") | tostring + "\u0000") | add' 2>/dev/null; }
elif command -v python3 >/dev/null 2>&1; then
  parse() { python3 -c 'import json,sys
d=json.load(sys.stdin); t=d.get("tool_input") or {}
v=[d.get("tool_name"), t.get("command"), t.get("file_path") or t.get("path"), t.get("glob"), t.get("output_mode")]
sys.stdout.write("".join(str(x or "")+"\0" for x in v))' 2>/dev/null; }
else
  echo "kvgate-guard: jq/python3 tidak tersedia; Bash diblokir (fail-closed)." >&2
  exit 2
fi
fields=()
while IFS= read -r -d '' f; do fields+=("$f"); done < <(printf '%s' "$input" | parse)
tool="${fields[0]:-}"; cmd="${fields[1]:-}"; fpath="${fields[2]:-}"; fglob="${fields[3]:-}"; fmode="${fields[4]:-}"

block() {
  echo "Diblokir oleh kvgate-guard (read-only): $1" >&2
  echo "Perintah: ${cmd:-<tidak terbaca>}" >&2
  echo "Catat di bagian Keterbatasan jika perintah ini memang dibutuhkan." >&2
  exit 2
}

# Nama file secret (huruf kecil, tanpa folder). Dipakai untuk Bash, Read, dan Grep.
is_secret() {
  case "$1" in
    .env.example|.env.testing) return 1 ;;
    .env|.env.*|.envrc|*.pem|*.key|*.p8|*.p12|*.pfx|*.jks|*.keystore|*.tfvars|id_rsa*|id_ed25519*\
    |credentials*.json|service-account*.json|secrets.json|secrets.yml|secrets.yaml\
    |.npmrc|.pypirc|.netrc|_netrc|.git-credentials|.htpasswd) return 0 ;;
  esac
  return 1
}

# Input tidak terbaca → blokir (fail-closed).
[ -n "$tool" ] || block "input hook tidak bisa diparse"

# Read/Grep: pengganti deny rule `Read(...)` agar larangan secret hanya berlaku untuk
# kvgate-auditor, termasuk saat dipasang global (~/.claude). Glob hanya mendaftar nama: lewati.
case "$tool" in
  Read|Grep)
    if [ -n "$fpath" ]; then
      # Nama file = segmen terakhir. Buang alternate data stream NTFS (`.env::$DATA`,
      # `.env:stream`) dan spasi/titik di akhir yang diabaikan Windows (`.env `, `.env.`).
      base="${fpath##*[/\\]}"; base="${base%%:*}"; base="${base,,}"
      while [[ "$base" == *[\ .] && "$base" != . && "$base" != .. ]]; do base="${base%?}"; done
      is_secret "$base" && { cmd="$tool $fpath"; block "path menunjuk file secret ($base)"; }
    elif [ "$tool" = "Read" ]; then
      block "input hook tidak bisa diparse"
    fi
    # Grep mode content pada folder (atau tanpa path) bisa mencetak isi file secret yang
    # tidak di-gitignore. Di folder hanya boleh daftar file/jumlah; isi dibaca lewat Read
    # per file, yang diperiksa di atas. Path yang bukan file biasa dianggap folder.
    if [ "$tool" = "Grep" ] && [ "$fmode" = "content" ] && ! [ -f "$fpath" ]; then
      cmd="Grep content ${fpath:-.}"
      block "Grep mode content hanya untuk satu file; di folder pakai files_with_matches lalu Read"
    fi
    # Pola glob Grep yang mengarah ke file secret (mis. `.env*`, `*.pem`).
    g="${fglob,,}"
    case "$g" in
      *.env*|*.pem*|*.key*|*.p8*|*.p12*|*.pfx*|*.jks*|*.keystore*|*.tfvars*|*id_rsa*|*id_ed25519*\
      |*credential*|*service-account*|*secret*|*npmrc*|*pypirc*|*netrc*|*git-credentials*|*htpasswd*)
        cmd="$tool glob=$fglob"; block "glob menunjuk file secret ($fglob)" ;;
    esac
    exit 0 ;;
  Bash) ;;
  *) exit 0 ;;
esac

[ -n "$cmd" ] || block "perintah kosong / tidak terbaca"

# 1) Satu perintah saja: tanpa chaining, pipe, redirect, substitusi, atau baris baru.
case "$cmd" in
  *$'\n'*|*';'*|*'&'*|*'|'*|*'<'*|*'>'*|*'`'*|*'$('*|*'${'*)
    block "chaining/pipe/redirect/substitusi tidak diizinkan" ;;
esac

# 1b) Tanpa quote, backslash, atau whitespace selain spasi. Quoting/escaping bisa
#     menyamarkan flag terlarang dari regex (mis. "--fix", \--fix, <tab>--fix).
case "$cmd" in
  *'"'*|*"'"*|*'\'*|*$'\t'*|*$'\r'*|*$'\v'*|*$'\f'*)
    block "quote, backslash, dan tab tidak diizinkan (tulis argumen tanpa quoting)" ;;
esac

# Normalisasi spasi di awal, dan buang `git -C <path>` agar subkomando git tetap dicek.
c="${cmd#"${cmd%%[![:space:]]*}"}"
c="$(printf '%s' "$c" | sed -E 's/^git +-C +[^ ]+ +/git /')"

# 1b2) Tanpa wildcard/glob/brace dan magic pathspec git: `.en?`, `.e[n]v`, `.e{n,x}v`,
#      `:(glob)` bisa menunjuk file secret tanpa menyebut namanya.
case "$c" in
  *'*'*|*'?'*|*'['*|*'{'*|*':('*)
    block "wildcard/glob/magic pathspec tidak diizinkan (sebut path secara eksplisit)" ;;
esac

# 1c) Argumen yang menunjuk file secret (mis. `git show HEAD:.env`) diblokir untuk
#     perintah apa pun, karena Bash melewati deny rule `Read(...)` di settings.json.
for tok in $c; do
  base="${tok##*[:/=]}"
  base="${base,,}"  # huruf kecil: nama file di Windows/macOS tidak peka huruf
  is_secret "$base" && block "argumen menunjuk file secret ($base)"
done

# 2) Allowlist prefix perintah (cocok sebagai kata utuh).
allowed='^(git (status|diff|log|show|ls-files|rev-parse|merge-base|blame|branch --show-current)'
allowed+='|php -l|node --check|php artisan test|php spark test|(\./)?vendor/bin/(phpunit|pest|phpstan|psalm)'
allowed+='|composer audit'
allowed+='|npx --no-install (tsc --noEmit|eslint|jest|vitest run|astro check)'
allowed+='|npm audit'
allowed+='|pytest|python3? -m pytest|(\./)?\.venv/bin/(pytest|ruff check|mypy|pip-audit)|ruff check|mypy|pip-audit'
allowed+='|flutter (test|analyze) --no-pub|dart analyze'
allowed+='|GOPROXY=off go (test|vet)|govulncheck'
allowed+='|cargo (test|clippy) --offline|cargo audit'
allowed+='|(\./)?gradlew test --offline|mvn -o test|dotnet test --no-restore'
allowed+='|bundle exec (rspec|rubocop)|swift test --disable-automatic-resolution|mix test'
allowed+='|gitleaks (detect|git|dir) .*--redact(=100)?'
allowed+=')( |$)'

# Test regresi hook ini sendiri (persis, tanpa argumen).
if [ "$c" = "bash .claude/hooks/test-kvgate-guard.sh" ]; then exit 0; fi

printf '%s' "$c" | grep -Eq -- "$allowed" || block "perintah di luar allowlist kvgate"

# 2b) gitleaks: tepat satu --redact, tanpa persentase selain 100 (pflag memakai nilai terakhir).
case "$c" in
  gitleaks\ *)
    n=0; for tok in $c; do
      case "$tok" in
        --redact|--redact=100) n=$((n+1)) ;;
        --redact=*) block "gitleaks --redact wajib 100%" ;;
      esac
    done
    [ "$n" = 1 ] || block "gitleaks wajib tepat satu --redact" ;;
esac

# 2c) Maven/Gradle: sesudah `test` hanya flag, tanpa goal/task tambahan.
#     Nilai non-flag hanya boleh mengikuti -pl/-f/-P/--tests/-p.
case "$c" in
  'mvn -o test'*|'gradlew test --offline'*|'./gradlew test --offline'*)
    rest="${c#*test}"; prev=""
    for tok in $rest; do
      case "$tok" in
        -*) ;;
        *) case "$prev" in -pl|-f|-P|--tests|-p) ;; *) block "goal/task tambahan tidak diizinkan ($tok)" ;; esac ;;
      esac
      prev="$tok"
    done ;;
esac

# 3) Denylist flag yang menulis file / mengubah state.
deny='(^| )('
deny+='--fix[a-z-]*|--write|--output[= ]?|-o|--out[a-z-]*|--update[a-zA-Z-]*|-u|--ci-update'
deny+='|--coverage[a-zA-Z-]*|--cov[a-z-]*|-coverprofile.*|--collect.*|--log-[a-z]+.*|--junit[a-z-]*|--report[a-z-]*'
deny+='|-r|--report-path.*|--baseline.*|--generate-baseline.*|--set-baseline.*|--alter|--update-goldens'
deny+='|--ext-diff|--textconv|--no-index|-a|-A|--auto-?correct[a-z-]*|--auto-gen-config|--snapshot-update|--save[a-z-]*|--force'
# Go: menjalankan program lain / menulis profil & artefak.
deny+='|-exec.*|-toolexec.*|-vettool.*|-(cpu|mem|block|mutex)profile.*|-trace.*|-outputdir.*'
# Report/trace/log ke file atau jaringan: mypy --html-report, tsc --generateTrace,
# phpunit --testdox-html, dotnet --logger/--results-directory/--diag, pytest --pastebin.
deny+='|--[a-z-]*-report.*|--generateTrace.*|--testdox-[a-z]+.*|--logger.*|--results-directory.*|--diag.*|--pastebin.*|--init'
# pytest --basetemp menghapus isi direktori target; ruff --add-noqa menulis ke source.
deny+='|--basetemp.*|--add-noqa'
deny+='|fix|format|fmt|install|add|remove|update|upgrade|tidy|get|restore'
deny+=')(=| |$)'

# `git status -uall` dan `-uno` diperbolehkan; `-u` polos (vitest/jest update snapshot) tidak.
check="$(printf '%s' "$c" | sed -E 's/ -u(all|no|normal)( |$)/ \2/g')"
# `mvn -o` = offline (bukan output file); jangan sampai kena denylist `-o`.
check="$(printf '%s' "$check" | sed -E 's/^mvn -o test/mvn test/')"
# Go menerima `--flag` sama dengan `-flag`: normalisasi agar denylist satu strip berlaku.
case "$check" in
  'GOPROXY=off go '*) check="$(printf '%s' "$check" | sed -E 's/ --([a-zA-Z])/ -\1/g')" ;;
esac
# Awalan flag panjang yang menulis file/menjalankan skrip, TANPA peka huruf
# (mis. --outputFile, --generateCpuProfile, --coverage.enabled, --write-locks,
# --init-script, --migrate-configuration, --recreate-databases, --export-coverage, --debug).
printf '%s' "$check" | grep -Eiq -- '(^| )--(out|write|init|install|coverage|cov|generate|migrate|recreate|export|fix|update|save|report|log|junit|baseline|snapshot|debug|basetemp|pastebin|diag|results-dir)[^ ]*' \
  && block "flag/subkomando yang menulis file atau mengubah dependency"
# dotnet test: alias pendek -l (logger), -d (diag), -r (results dir), -o (output).
printf '%s' "$check" | grep -Eq -- '^dotnet test( .*)? -(l|d|r|o)( |=|$)' \
  && block "flag/subkomando yang menulis file atau mengubah dependency"
# go test -c menulis binary test ke direktori kerja.
printf '%s' "$check" | grep -Eq -- '^GOPROXY=off go test( .*)? -c( |=|$)' && block "go test -c menulis binary"
# Subkomando `npm audit` wajib tanpa `fix`; ditangani denylist (`fix`).
printf '%s' "$check" | grep -Eq -- "$deny" && block "flag/subkomando yang menulis file atau mengubah dependency"
# RuboCop menerima flag pendek gabungan (`-Da`, `-DA`, `-Do file`): -x/-a/-A mengubah
# source, -o menulis file. Di tool lain huruf ini aman (mis. pytest -x).
printf '%s' "$check" | grep -Eq -- '^bundle exec rubocop( .*)? -[a-zA-Z]*[xaAo]' && block "rubocop -x/-a/-A/-o mengubah atau menulis file"
# `php artisan test --env=<x>` memakai .env.<x>; selain testing bisa menyentuh DB production.
case "$check" in
  'php artisan test'*)
    for tok in $check; do
      case "$tok" in
        --env=testing) ;;
        --env|--env=*) block "php artisan test --env hanya boleh --env=testing" ;;
      esac
    done ;;
esac

exit 0
