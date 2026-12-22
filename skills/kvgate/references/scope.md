# Menentukan scope

| Argumen | Cara mengambil perubahan |
|---|---|
| Kosong | `git diff HEAD` (staged + unstaged) + file *untracked* dari `git status -uall`. Jika `git rev-parse --verify HEAD` gagal (belum ada commit), audit semua file dari `git status -uall` dan `git diff --cached`. |
| `full` | Seluruh repo (`git ls-files` + file *untracked*). Prioritaskan file berisiko tinggi (lihat di bawah). |
| Path file/folder (`git ls-files -- <path>` tidak kosong, atau path *untracked*) | `git diff HEAD -- <path>` + file *untracked* di path itu. Jika tidak ada perubahan, audit seluruh isi path. |
| Range `a..b` / `a...b` | `git diff <a>..<b>` / `git diff <a>...<b>` |
| Satu commit (hash/tag yang bukan branch) | `git show <commit>` |
| Nama branch (mis. `main`) | `git diff <branch>...HEAD` + perubahan kerja yang belum di-commit (`git diff HEAD`). |

- Argumen ambigu (bisa path dan ref): putuskan dengan `git rev-parse --verify <arg>` dan `git ls-files -- <arg>`, lalu sebutkan pilihanmu di laporan.
- Fokuskan temuan pada baris yang berubah/baru, tetapi WAJIB membaca konteks terkait untuk verifikasi.

## Diff besar (> ±1.000 baris) atau mode `full`
Prioritaskan: auth/session, otorisasi/middleware/policy, payment/billing, migrasi & query DB, endpoint publik/API/webhook, kriptografi/token, file upload/download, job/queue, konfigurasi production (Dockerfile, CI, config). Catat file yang dilewati di Keterbatasan.

## Manifest untuk deteksi stack
`composer.json`, `package.json`, `pubspec.yaml`, `go.mod`, `Cargo.toml`, `pom.xml`, `build.gradle*`, `*.csproj`, `pyproject.toml`, `requirements*.txt`, `Gemfile`, `Package.swift`, `mix.exs`.
