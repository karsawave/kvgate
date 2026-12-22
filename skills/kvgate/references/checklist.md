# Checklist audit

## Daftar isi
- [7 dimensi](#7-dimensi)
- [Pemeriksaan khusus bahasa](#pemeriksaan-khusus-bahasa)

## 7 dimensi
1. **Logic & Edge Cases:** null/nil/undefined, collection kosong, pembagian nol, off-by-one, overflow, race condition/double submit, idempotensi, retry, error handling, timeout, timezone/DST, encoding/Unicode, state machine yang bisa dilompati.
2. **Data Integrity:** operasi multi-tabel tanpa transaction, migrasi yang merusak/mengunci data lama, rollback migrasi, perubahan kontrak API tidak backward-compatible, presisi uang (float untuk currency), constraint/unique index hilang, soft-delete bocor ke query.
3. **Security (OWASP Top 10 + API):** validasi input, injection (SQL/NoSQL/command/template/LDAP/path traversal), XSS, CSRF, IDOR/BOLA, mass assignment, autentikasi & session (fixation, expiry, logout), rate limiting/brute force, deserialisasi tidak aman, SSRF, open redirect, file upload (tipe, ukuran, lokasi), CORS, secret hardcoded, kriptografi lemah/random tidak aman, data sensitif di log/response/error page.
4. **Performance:** N+1 query, index hilang, query tanpa limit/paginasi, loop berat di memori, alokasi berlebihan, blocking I/O di jalur async, API eksternal tanpa timeout/retry/circuit breaker, cache tanpa invalidasi.
5. **Test Quality:** skenario gagal/ekstrem/unauthorized diuji, atau hanya happy path dengan mocking berlebihan? Assertion lemah? Perubahan logika tanpa test = [WARNING]; [CRITICAL] jika menyentuh auth, otorisasi, payment, atau migrasi data.
6. **Dependency & Supply Chain:** dependency baru/naik versi (perlu? terawat? ada advisory?), lockfile tidak ikut berubah, versi tanpa pin, typosquatting, script `postinstall` mencurigakan.
7. **Kesiapan Production:** debug mode/verbose error aktif, config/feature flag hardcoded per environment, logging & error reporting tanpa data sensitif, health check, graceful shutdown, migrasi aman untuk zero-downtime deploy, Dockerfile/CI (root, secret di image/log, `curl | sh`, image tanpa pin).

## Pemeriksaan khusus bahasa
- **PHP/Laravel/CodeIgniter:** `==` longgar, mass assignment (`$guarded = []`, `$request->all()`), `DB::raw`/query mentah tanpa binding, `unserialize` input user, `{!! !!}` di Blade, route tanpa middleware `auth`/policy, `validated()` vs `all()`, CSRF dikecualikan, `APP_DEBUG`.
- **JS/TS/Node:** promise tidak di-`await`/unhandled rejection, `any` yang menyembunyikan bug, prototype pollution, `innerHTML`/`dangerouslySetInnerHTML`, `eval`/`new Function`, regex ReDoS, `JSON.parse` tanpa try, env var bocor ke bundle client.
- **Python:** mutable default argument, `except` kosong, `pickle`/`eval`/`yaml.load` tidak aman, `subprocess` dengan `shell=True`, f-string ke SQL, `DEBUG=True`.
- **Dart/Flutter:** null assertion `!`, `setState` setelah `dispose`, `BuildContext` setelah `await`, controller/stream tidak di-dispose, secret di kode client.
- **Go:** error diabaikan, goroutine leak, data race pada map, `defer` di dalam loop, context tidak diteruskan, `http.Client` tanpa timeout.
- **Rust:** `unwrap`/`expect` di jalur produksi, blok `unsafe`, panic di library, deadlock pada `Mutex`.
- **Java/Kotlin:** NPE, resource tidak ditutup, `!!` di Kotlin, `@Transactional` pada self-invocation, serialisasi tidak aman.
- **C#:** `async void`, `.Result`/`.Wait()` (deadlock), `IDisposable` tidak di-dispose, SQL string concatenation.
- **Ruby:** strong params, `send`/`eval`/`constantize` dengan input user, N+1 ActiveRecord, `html_safe`/`raw`.
- **Swift:** force unwrap `!`, retain cycle pada closure, akses UI di luar main thread.
- **SQL/migrasi:** NOT NULL tanpa default di tabel berisi data, drop/rename kolom yang masih dipakai kode lama, lock tabel besar, index tanpa `CONCURRENTLY`/online.
- **Shell/Docker/CI:** variabel tanpa quote, `curl | sh`, secret di image/log, container sebagai root, permission token CI terlalu luas, action pihak ketiga tanpa pin SHA.
