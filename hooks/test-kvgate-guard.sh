#!/usr/bin/env bash
# Regression test untuk kvgate-guard.sh. Jalankan: bash .claude/hooks/test-kvgate-guard.sh
# Kasus blokir memeriksa exit 2 DAN potongan alasan di stderr, supaya regresi per aturan
# tidak tertutupi aturan lain. Exit 0 jika semua kasus lulus.

set -u
hook="$(dirname "$0")/kvgate-guard.sh"
fail=0

json_str() { python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$1" 2>/dev/null \
  || jq -Rn --arg s "$1" '$s'; }

hook_run() { # hook_run <agent_type> <command>  → set $got dan $err
  err="$(printf '{"agent_type":"%s","tool_name":"Bash","tool_input":{"command":%s}}' "$1" "$(json_str "$2")" \
    | bash "$hook" 2>&1 >/dev/null)"
  got=$?
}

allow() { # allow <command>
  hook_run kvgate-auditor "$1"
  if [ "$got" = 0 ]; then echo "ok    allow  $1"; else echo "FAIL  allow  $1  (exit=$got: ${err%%$'\n'*})"; fail=1; fi
}

deny() { # deny <potongan-alasan> <command>
  hook_run kvgate-auditor "$2"
  if [ "$got" = 2 ] && [[ "$err" == *"$1"* ]]; then echo "ok    deny   $2"
  else echo "FAIL  deny   $2  (exit=$got, ingin alasan '$1', dapat: ${err%%$'\n'*})"; fail=1; fi
}

R_CHAIN="chaining/pipe"; R_QUOTE="quote, backslash"; R_GLOB="wildcard/glob"; R_SECRET="file secret"
R_ALLOW="di luar allowlist"; R_FLAG="flag/subkomando"; R_REDACT="gitleaks"; R_TASK="goal/task tambahan"

echo "== harus diizinkan =="
allow 'git status -uall'
allow 'git diff HEAD'
allow 'git log --oneline -5'
allow 'git show HEAD'
allow 'git -C . ls-files'
allow 'git show HEAD:.env.example'
allow 'npm audit'
allow 'composer audit'
allow 'npx --no-install eslint src'
allow 'npx --no-install tsc --noEmit -p packages/web'
allow 'pytest -x tests'
allow 'ruff check .'
allow 'GOPROXY=off go test ./...'
allow 'cargo test --offline'
allow 'bundle exec rubocop app'
allow 'gitleaks detect --redact'
allow 'gitleaks detect --redact=100'
allow 'mvn -o test'
allow 'mvn -o test -pl core -Dtest=FooTest'
allow './gradlew test --offline --tests com.example.FooTest'
allow 'bash .claude/hooks/test-kvgate-guard.sh'

echo "== harus diblokir =="
deny "$R_CHAIN"  'git status; rm -rf .'
deny "$R_CHAIN"  'git log | head'
deny "$R_QUOTE"  'npx --no-install eslint "--fix" .'
deny "$R_QUOTE"  'npx --no-install eslint \--fix .'
deny "$R_QUOTE"  "bundle exec rubocop '-A'"
deny "$R_QUOTE"  $'npx --no-install eslint\t--fix .'
deny "$R_GLOB"   'git log -p -- .en?'
deny "$R_GLOB"   'git diff HEAD -- .e[n]v'
deny "$R_GLOB"   'git diff HEAD -- .e{n,x}v'
deny "$R_GLOB"   'git log -p -- *.pem'
deny "$R_SECRET" 'git show HEAD:.env'
deny "$R_SECRET" 'git show HEAD:config/.env.production'
deny "$R_SECRET" 'git diff HEAD -- certs/server.pem'
deny "$R_SECRET" 'git blame config/credentials.prod.json'
deny "$R_ALLOW"  'rm -rf .'
deny "$R_ALLOW"  'npm run test'
deny "$R_ALLOW"  'bash .claude/hooks/test-kvgate-guard.sh --x'
deny "$R_REDACT" 'gitleaks detect --redact --redact=0'
deny "$R_REDACT" 'gitleaks detect --redact=0'
deny "$R_TASK"   'mvn -o test exec:exec'
deny "$R_TASK"   './gradlew test --offline clean'
deny "$R_FLAG"   'npx --no-install eslint --fix .'
deny "$R_FLAG"   'bundle exec rubocop --autocorrect-all'
deny "$R_FLAG"   'bundle exec rubocop --autocorrect'
deny "rubocop -x" 'bundle exec rubocop -x'
deny "$R_FLAG"   'bundle exec rubocop --auto-gen-config'
deny "$R_FLAG"   'git diff --no-index a b'
deny "$R_FLAG"   'GOPROXY=off go test -exec=/tmp/x ./...'
deny "$R_FLAG"   'GOPROXY=off go vet -vettool=/tmp/x ./...'
deny "$R_FLAG"   'GOPROXY=off go test -cpuprofile=cpu.out ./...'
deny "go test -c" 'GOPROXY=off go test -c ./pkg'
deny "$R_FLAG"   'mypy --html-report out .'
deny "$R_FLAG"   'npx --no-install tsc --noEmit --generateTrace t'
deny "$R_FLAG"   'vendor/bin/phpunit --testdox-html x.html'
deny "$R_FLAG"   'vendor/bin/psalm --init'
deny "$R_FLAG"   'dotnet test --no-restore --logger trx'
deny "$R_FLAG"   'pytest --pastebin=all'
deny "$R_FLAG"   'pytest --basetemp=src'
deny "$R_FLAG"   'ruff check --add-noqa .'
deny "$R_FLAG"   'npm audit fix'
deny "$R_FLAG"   'npx --no-install vitest run -u'
# Varian camelCase/awalan, Go dua strip, alias dotnet (audit ke-3).
deny "$R_FLAG"   'npx --no-install jest --json --outputFile=x'
deny "$R_FLAG"   'npx --no-install vitest run --outputFile=x'
deny "$R_FLAG"   'npx --no-install tsc --noEmit --generateCpuProfile x'
deny "$R_FLAG"   'npx --no-install vitest run --coverage.enabled=true'
deny "$R_FLAG"   './gradlew test --offline --write-locks'
deny "$R_FLAG"   './gradlew test --offline --init-script=x.gradle'
deny "$R_FLAG"   'vendor/bin/phpunit --migrate-configuration'
deny "$R_FLAG"   'vendor/bin/phpunit --generate-configuration'
deny "$R_FLAG"   'php artisan test --recreate-databases'
deny "$R_FLAG"   'pytest --debug'
deny "$R_FLAG"   'mix test --export-coverage x'
deny "$R_FLAG"   'GOPROXY=off go test --exec=/tmp/x ./...'
deny "$R_FLAG"   'GOPROXY=off go test --toolexec=/tmp/x ./...'
deny "$R_FLAG"   'GOPROXY=off go vet --vettool=/tmp/x ./...'
deny "$R_FLAG"   'GOPROXY=off go test --cpuprofile=x ./...'
deny "$R_FLAG"   'GOPROXY=off go test --o=x ./pkg'
deny "go test -c" 'GOPROXY=off go test --c ./pkg'
deny "$R_FLAG"   'dotnet test --no-restore -l trx'
deny "$R_FLAG"   'dotnet test --no-restore -d x.log'
deny "$R_SECRET" 'git show HEAD:config/.ENV'
deny "$R_SECRET" 'git show HEAD:.env.development'
deny "$R_SECRET" 'git show HEAD:.npmrc'
deny "$R_SECRET" 'git blame .git-credentials'
# Celah dari /kvgate full (3.2.1).
deny "rubocop"   'bundle exec rubocop -Da app'
deny "rubocop"   'bundle exec rubocop -DA app'
deny "rubocop"   'bundle exec rubocop -Do out.txt'
deny "$R_FLAG"   'mypy --install-types --non-interactive .'
deny "--env"     'php artisan test --env=production'
deny "--env"     'php artisan test --env production'
allow 'php artisan test --env=testing'
allow 'bundle exec rubocop -D app'
allow 'bundle exec rubocop --only Style/StringLiterals app'

echo "== Read/Grep ke file secret =="
tool_run() { # tool_run <agent_type> <json tool_input> <tool>
  err="$(printf '{"agent_type":"%s","tool_name":"%s","tool_input":%s}' "$1" "$3" "$2" | bash "$hook" 2>&1 >/dev/null)"
  got=$?
}
tdeny() { tool_run kvgate-auditor "$2" "$1"
  if [ "$got" = 2 ] && [[ "$err" == *"secret"* ]]; then echo "ok    deny   $1 $2"; else echo "FAIL  deny   $1 $2 (exit=$got)"; fail=1; fi; }
tallow() { tool_run kvgate-auditor "$2" "$1"
  if [ "$got" = 0 ]; then echo "ok    allow  $1 $2"; else echo "FAIL  allow  $1 $2 (exit=$got: ${err%%$'
'*})"; fail=1; fi; }
tdeny  Read '{"file_path":"/repo/.env"}'
tdeny  Read '{"file_path":"D:\\repo\\config\\.ENV.production"}'
tdeny  Read '{"file_path":"/repo/certs/server.pem"}'
tdeny  Grep '{"pattern":"KEY","path":"/repo/.env"}'
tdeny  Grep '{"pattern":"KEY","glob":".env*"}'
tdeny  Grep '{"pattern":"x","glob":"**/*.pem"}'
tallow Read '{"file_path":"/repo/.env.example"}'
tallow Read '{"file_path":"/repo/src/app.php"}'
tallow Grep '{"pattern":"TODO","path":"/repo/src"}'
tallow Glob '{"pattern":"**/.env"}'
# Celah dari /kvgate full (3.2.1).
tdenyr() { tool_run kvgate-auditor "$3" "$2"   # tdenyr <alasan> <tool> <json>
  if [ "$got" = 2 ] && [[ "$err" == *"$1"* ]]; then echo "ok    deny   $2 $3"; else echo "FAIL  deny   $2 $3 (exit=$got, ingin '$1': ${err%%$'\n'*})"; fail=1; fi; }
tdeny  Read '{"file_path":"D:\\repo\\.env::$DATA"}'
tdeny  Read '{"file_path":"/repo/.env:stream"}'
tdeny  Read '{"file_path":"/repo/.env "}'
tdeny  Read '{"file_path":"/repo/.env."}'
tdenyr "mode content" Grep '{"pattern":"PRIVATE KEY","path":"/repo","output_mode":"content"}'
tdenyr "mode content" Grep '{"pattern":"PRIVATE KEY","output_mode":"content"}'
tallow Grep '{"pattern":"PRIVATE KEY","path":"/repo"}'
tallow Grep '{"pattern":"PRIVATE KEY","path":"/repo","output_mode":"files_with_matches"}'
tallow Grep "{\"pattern\":\"TODO\",\"path\":\"$hook\",\"output_mode\":\"content\"}"
tool_run main '{"file_path":"/repo/.env"}' Read
if [ "$got" = 0 ]; then echo "ok    main   Read .env tidak diawasi"; else echo "FAIL  main   Read exit=$got"; fail=1; fi

echo "== sesi utama tidak diawasi =="
hook_run main 'npx --no-install eslint --fix .'
if [ "$got" = 0 ]; then echo "ok    main   tidak diawasi"; else echo "FAIL  main   exit=$got"; fail=1; fi

[ "$fail" = 0 ] && echo "SEMUA LULUS" || { echo "ADA YANG GAGAL"; exit 1; }
