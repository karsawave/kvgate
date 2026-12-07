#!/usr/bin/env bash
# PreToolUse guard untuk agent `kvgate-auditor` (dipakai skill `/kvgate`).
# Didaftarkan di .claude/settings.json, tetapi HANYA aktif saat tool dipanggil oleh
# subagent `kvgate-auditor` (field `agent_type` di input hook). Sesi utama tidak terpengaruh.
# Menegakkan mode read-only pada Bash dengan ALLOWLIST perintah + DENYLIST flag tulis.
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

if command -v jq >/dev/null 2>&1; then
  tool="$(printf '%s' "$input" | jq -r '.tool_name // ""' 2>/dev/null)" || tool=""
  cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // ""' 2>/dev/null)" || cmd=""
elif command -v python3 >/dev/null 2>&1; then
  tool="$(printf '%s' "$input" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_name",""))' 2>/dev/null)" || tool=""
  cmd="$(printf '%s' "$input" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))' 2>/dev/null)" || cmd=""
else
  echo "kvgate-guard: jq/python3 tidak tersedia; Bash diblokir (fail-closed)." >&2
  exit 2
fi

block() {
  echo "Diblokir oleh kvgate-guard (read-only): $1" >&2
  echo "Perintah: ${cmd:-<tidak terbaca>}" >&2
  echo "Catat di bagian Keterbatasan jika perintah ini memang dibutuhkan." >&2
  exit 2
}

# Input tidak terbaca → blokir (fail-closed). Tool selain Bash → lewati.
[ -n "$tool" ] || block "input hook tidak bisa diparse"
[ "$tool" = "Bash" ] || exit 0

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
  case "$base" in
    .env.example|.env.testing) ;;
    .env|.env.*|.envrc|*.pem|*.key|*.p8|*.p12|*.pfx|*.jks|*.keystore|*.tfvars|id_rsa*|id_ed25519*\
    |credentials*.json|service-account*.json|secrets.json|secrets.yml|secrets.yaml\
    |.npmrc|.pypirc|.netrc|_netrc|.git-credentials|.htpasswd)
      block "argumen menunjuk file secret ($base)" ;;
  esac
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
printf '%s' "$check" | grep -Eiq -- '(^| )--(out|write|init|coverage|cov|generate|migrate|recreate|export|fix|update|save|report|log|junit|baseline|snapshot|debug|basetemp|pastebin|diag|results-dir)[^ ]*' \
  && block "flag/subkomando yang menulis file atau mengubah dependency"
# dotnet test: alias pendek -l (logger), -d (diag), -r (results dir), -o (output).
printf '%s' "$check" | grep -Eq -- '^dotnet test( .*)? -(l|d|r|o)( |=|$)' \
  && block "flag/subkomando yang menulis file atau mengubah dependency"
# go test -c menulis binary test ke direktori kerja.
printf '%s' "$check" | grep -Eq -- '^GOPROXY=off go test( .*)? -c( |=|$)' && block "go test -c menulis binary"
# Subkomando `npm audit` wajib tanpa `fix`; ditangani denylist (`fix`).
printf '%s' "$check" | grep -Eq -- "$deny" && block "flag/subkomando yang menulis file atau mengubah dependency"
# RuboCop `-x` = fix-layout (di tool lain `-x` aman, mis. pytest -x).
printf '%s' "$check" | grep -Eq -- '^bundle exec rubocop( .*)? -[a-zA-Z]*x' && block "rubocop -x mengubah file"

exit 0
