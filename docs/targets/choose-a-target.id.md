# 2. Memilih target

[English](choose-a-target.md) · **Bahasa Indonesia**

`/kvgate` menerima satu argumen yang menentukan apa yang diaudit. Halaman ini mendaftar setiap target, perintah git yang dipakai kvgate, dan kapan target itu cocok. Aturannya diambil dari [references/scope.md](../../.agents/skills/kvgate/references/scope.md).

## Daftar target

| Perintah | Yang diaudit | Pakai saat |
|---|---|---|
| `/kvgate` | `git diff HEAD` (staged dan unstaged) ditambah file untracked | mau commit, atau sebelum membuka pull request |
| `/kvgate src/api` | `git diff HEAD -- src/api` ditambah file untracked di sana. Kalau tidak ada perubahan, seluruh isi path | mau fokus ke satu folder atau file |
| `/kvgate main` | `git diff main...HEAD` ditambah perubahan yang belum di-commit (`git diff HEAD`) | mengecek branch fitur sebelum di-merge ke `main` |
| `/kvgate main..feature` | `git diff main..feature` (`a...b` juga bisa) | mereview sekumpulan commit tanpa checkout |
| `/kvgate a1b2c3d` | `git show a1b2c3d` | mengecek satu commit, misalnya hotfix |
| `/kvgate full` | semua file dari `git ls-files` ditambah file untracked, file berisiko tinggi didahulukan | audit pertama sebuah repo, atau sebelum rilis besar |

Di repo yang belum punya commit, `/kvgate` mengaudit semua file dari `git status -uall` dan `git diff --cached`.

## Kalau argumen ambigu

Kata seperti `api` bisa berupa path sekaligus nama branch. kvgate mengeceknya dengan `git rev-parse --verify <arg>` dan `git ls-files -- <arg>`, memilih salah satu, lalu menyebut pilihannya di baris `Scope` laporan. Baca baris itu untuk memastikan yang diaudit sesuai maksud kamu.

## Diff besar dan `full`

Di atas sekitar 1.000 baris perubahan, dan selalu di mode `full`, kvgate membaca file berisiko tinggi lebih dulu: auth dan session, otorisasi dan middleware, payment, migrasi dan query, endpoint publik dan webhook, kriptografi dan token, upload dan download file, job dan queue, serta konfigurasi production (Dockerfile, CI). File yang dilewati dicatat di bagian `Keterbatasan`.

Kalau daftar itu panjang, lanjutkan dengan target yang lebih sempit, misalnya sebuah path.

## Dari kwav

Dengan [kwav](https://github.com/karsawave/kwav), tulis target yang sama setelah `gate`:

```
/kwav gate main
```

kwav meneruskan target ke kvgate, yang menjalankannya di subagent `kvgate-auditor` sendiri.

## Agent lain

Agent tanpa slash command mengambil target dari permintaan kamu. Sebut dengan jelas: "audit folder `src/payments`", "review branch ini terhadap main", "cek commit a1b2c3d".

Berikutnya: [3. Hook penjaga](../safety/guard-hook.id.md).
