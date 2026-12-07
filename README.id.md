<div align="center">

# lumenparty

**AI agent untuk Claude Code, khusus app Flutter, mobile, dan web.**
16 hero. 14 skill. 5 spell yang tidak makan token. Satu gerbang untuk `gh pr merge <N>`.

[English](README.md) · **Bahasa Indonesia**

[![ci](https://github.com/saimskywalker/lumenparty/actions/workflows/ci.yml/badge.svg)](https://github.com/saimskywalker/lumenparty/actions/workflows/ci.yml)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Claude Code](https://img.shields.io/badge/built%20for-Claude%20Code-d97757)](https://docs.anthropic.com/en/docs/claude-code)

**Status:** dipelihara. Perbaikan keamanan didahulukan; perubahan lain berjalan lebih lambat.

> 「仲間たちよ、クリスタルが汝らを選んだ。集え——このコードに調和を取り戻すために。」
> *"Wahai party, kristal telah memilih kalian. Berkumpullah, dan kembalikan keteraturan ke kode ini."*

</div>

---

Kamu adalah **Cosmos**, yang memanggil para hero. Mereka bekerja untuk
codebase-mu: ada yang membaca desain Figma, ada yang membangun layarnya, ada
yang mencari semua cara layar itu bisa rusak, ada yang mereview kode
pembayaran seperti penyerang, ada yang membaca laporan crash tiap pagi.

Di antara mereka ada **spell**: hook shell biasa yang mencegah kesalahan
khas AI agent jam dua pagi. Contohnya push ke `main`, menjalankan semua test
sekaligus di laptop, atau membuka file signing key. Semuanya dicegah
sebelum terjadi, tanpa memakai token sedikit pun.

## Kenapa perlu?

AI agent itu cepat, dan justru di situ masalahnya. Kalau dilepas begitu saja, mereka:

- **menulis kode kebanyakan**: pasang library hanya untuk date picker, atau bikin helper yang sebenarnya sudah ada;
- **boros token**: memanggil sub-agent untuk perubahan satu baris;
- **bikin laptop hang**: `flutter test` dan build Gradle jalan barengan;
- **merge dan push yang tidak seharusnya**;
- **lupa aturan** yang kamu tulis di prompt tiga jam sebelumnya.

lumenparty menjawab masing-masing dengan aturan yang tidak bisa lupa:

| Masalah | Solusinya |
|---|---|
| Kode kebanyakan | Urutan "malas" **Auron** (pakai yang sudah ada → standard library → fitur platform → kode seminimal mungkin), plus spell **Mini**: peringatan di 300 baris, diblokir di 500 baris per file |
| Boros token | **Cosmos** mengerjakan sendiri dulu. Hero baru dipanggil untuk kerja paralel, baca banyak file, atau review. Haiku mengumpulkan, Sonnet membangun, Opus menilai risiko |
| Laptop hang | Spell **Slow**: kerja berat jalan satu per satu, prioritas rendah, menunggu RAM lega paling lama 5 menit, ada batas waktunya |
| Merge berbahaya | Spell **Protect** memblokir bentuk push dan merge yang umum; tetap aktifkan branch protection di GitHub. **Crystal Gate** hanya mau merge kalau CI hijau, tidak ada konflik, dan reviewer bilang PASS |
| Aturan terlupa | Pakai hook, bukan prompt: jalan di setiap panggilan Bash, Read, Edit, dan Write, untuk setiap agent; kalau hook gagal jalan (misalnya tanpa `jq`), panggilannya ditolak |

## Pasang dalam semenit

**Sebagai plugin Claude Code** (disarankan). Ketik ini di dalam Claude Code:

```
/plugin install lumenparty --marketplace saimskywalker/lumenparty
```

Kalau Claude Code-mu versi lama, tambahkan marketplace-nya dulu:
`/plugin marketplace add saimskywalker/lumenparty`, lalu
`/plugin install lumenparty@lumenparty`.

Setelah itu, di folder app-mu, buat setelan project sekali saja (pilih preset):

```bash
lumenparty init flutter      # atau: web | fullstack
```

Lalu panggil mereka:

```
Lumenparty, assemble!
```

Agent dan skill dari plugin punya awalan namanya sendiri (`lumenparty:noctis`),
jadi tidak bentrok dengan agent milikmu. Setelan dan file sementara disimpan
di `.claude/wol/` project-mu. Commit `config.sh` kalau ingin setelannya
dipakai bareng tim.

**Tanpa plugin** (dipasang ke satu project lewat script):

```bash
git clone https://github.com/saimskywalker/lumenparty.git
./lumenparty/install.sh --preset flutter ~/code/my-app   # tambah --team untuk di-commit bareng tim
```

Defaultnya pribadi: semua file masuk ke `.claude/` dan disembunyikan dari git
lewat `.git/info/exclude`. Hapus kapan saja dengan `./uninstall.sh ~/code/my-app`.

Butuh Claude Code 2.1.295 atau lebih baru (untuk `"onFailure": "block"`, supaya hook
yang gagal jalan ikut memblokir), `jq`, `git`, `perl`, dan `gh` untuk merge gate.
Jalan di macOS dan Linux.

### Perintah `lumenparty`

| Perintah | Fungsinya |
|---|---|
| `lumenparty init <preset>` | membuat `.claude/wol/config.sh` untuk project ini |
| `lumenparty slow '<perintah>'` | menjalankan perintah berat lewat antrian |
| `lumenparty gate <pr> --report` | menampilkan semua syarat Crystal Gate untuk satu PR |
| `lumenparty libra` | siapa yang pegang antrian, proses berat, RAM bebas, riwayat terakhir |
| `lumenparty awake start` / `lumenparty rest` | dipakai Laguna: jaga laptop tetap menyala, lalu beres-beres di akhir |
| `lumenparty models` | model yang dipakai tiap hero; `profile` / `set` untuk mengubahnya |

Kalau pakai plugin, `lumenparty` langsung ada di PATH. Kalau lewat `install.sh`,
perintahnya ada di `.claude/wol/bin/lumenparty`. Perintah lama `wol` masih bisa
dipakai sebagai alias.

## Para hero (sub-agent)

| Hero | Dari | Tugas | Model | Akses |
|---|---|---|---|---|
| **Bartz** | V | Membaca design system dan Figma, menulis spec untuk builder | sonnet | baca |
| **Zidane** | IX | Membangun UI: widget Flutter atau komponen web, semua state, semua ukuran layar | sonnet | edit |
| **Cloud** | VII | Membangun backend: API, function, migration, dashboard | sonnet | edit |
| **Tidus** | X | Memikirkan skenario normal / tepi / terburuk / penyalahgunaan, lalu menulis test yang kurang | sonnet | edit test |
| **Squall** | VIII | Mereview diff untuk mencari bug dan crash | opus | baca |
| **Warrior of Light** | I | Membaca output analyzer, type checker, dan linter, lalu mencari yang mereka lewatkan | sonnet | baca |
| **Lightning** | XIII | Membaca CI yang gagal, memisahkan kegagalan asli dari yang cuma flaky | haiku | baca |
| **Clive** | XVI | Membetulkan test yang gagal dengan jujur: tidak di-skip, tidak dilonggarkan | sonnet | edit |
| **Cecil** | IV | Mencari dead code, dan file mana yang layak di-refactor (churn × bug × kompleksitas) | opus | baca |
| **Vaan** | XII | Mencari issue dan PR yang masih menunggu balasan seseorang | haiku | baca |
| **Terra** | VI | Teks di semua bahasa, aturan listing store dan teks izin aplikasi | sonnet | baca |
| **Noctis** | XV | Keamanan login, sesi, pembayaran, IAP, dan webhook, per PR | opus | baca |
| **Firion** | II | Audit keamanan menyeluruh: MASVS, OWASP Top 10, kebocoran data, rules Firebase/Supabase | opus | baca |
| **Y'shtola** | XIV | Membaca Crashlytics / Sentry: crash baru per versi, dipetakan ke file:baris | sonnet | baca |
| **Shantotto** | XI | Menjawab pertanyaan dari database secara read-only (agregat saja) dan mereview migration | sonnet | baca |
| **Luneth** | III | Performa dan analytics: waktu buka app, ANR, Web Vitals, funnel dibanding threshold-mu | sonnet | baca |

Setiap reviewer menutup jawabannya dengan blok yang sama, jadi keputusan bisa diambil secara otomatis:

```
VERDICT: PASS | BLOCK | NEEDS-HUMAN
AGENT: noctis
FINDINGS:
- [HIGH] lib/purchase/verify.dart:42 — receipt dipercaya dari client, tidak pernah dicek ke store
SUMMARY: satu temuan HIGH: validasi receipt di server belum ada
```

### Memilih model

Tabel di atas adalah default **balanced**: Opus untuk hero yang temuannya
mahal kalau terlewat (Squall, Noctis, Firion, Cecil), Haiku untuk membaca hal
mekanis (Lightning, Vaan), Sonnet untuk yang membangun atau menjelaskan. Bisa
diubah per project dengan satu perintah; pilihannya disimpan di
`.claude/wol/config.sh`.

```bash
lumenparty models                       # tiap hero: bawaan, override, model yang dipakai
lumenparty models profile quality       # hero Sonnet pakai Opus, hero Haiku pakai Sonnet
lumenparty models profile economy       # hero Opus pakai Sonnet (lebih hemat dan cepat)
lumenparty models profile inherit       # semua hero ikut model sesi utama
lumenparty models set squall sonnet     # satu hero, di atas profil
lumenparty models set cloud opus
lumenparty models set cloud default     # kembali ke profil
```

Model bisa `opus`, `sonnet`, `haiku`, `fable`, `inherit`, atau id lengkap
seperti `claude-opus-5-5`. Alias mengikuti model terbaru tiap keluarga di
Anthropic API; di Bedrock, Vertex, atau Foundry bisa menunjuk model lama, jadi
pakai id lengkap di sana.

Model per hero butuh cara pasang `install.sh`, yang menulis hero ke
`.claude/agents/` (menjalankannya ulang tidak menghapus pilihan Anda). Kalau
pakai plugin, hero dibaca dari folder plugin: semua sub-agent bisa dijalankan
di satu model dengan `"env": {"CLAUDE_CODE_SUBAGENT_MODEL": "sonnet",
"CLAUDE_CODE_SUBAGENT_MODEL_FORCE": "1"}` di `.claude/settings.local.json`
(Claude Code 2.1.257 atau lebih baru).

## Skill

| Skill | Aktif saat |
|---|---|
| **Cosmos** | summon, sebelum mendelegasikan kerja, memilih reviewer yang dibutuhkan sebuah diff |
| **Auron** | sebelum menulis kode apa pun: urutan "malas", daftar yang tidak boleh dipangkas, batas ukuran file, cepat sejak awal |
| **Lulu** | sebelum menjalankan build dan test: antrian Slow, tidak ada full suite di laptop |
| **Ignis** | commit, rebase, isi PR: satu PR per fitur, tanpa atribusi AI, tidak pernah merge sendiri |
| **Rikku** | CI merah |
| **Relm** | Figma → Flutter / web, dengan batas jumlah panggilan dan jebakan konversinya |
| **Rosa** | setiap perubahan UI: aksesibilitas (label, kontras, ukuran teks, fokus, area sentuh) |
| **Ashe** | sebelum submit ke store: checklist review App Store dan Google Play |
| **Cid** | rilis: semua disiapkan, lalu BERHENTI menunggu keputusanmu |
| **Aerith** | health check pagi: crash, performa, dan data dalam satu ringkasan |
| **Laguna** | kerja tengah malam: selesaikan, tunggu CI hijau, merge lewat gerbang, lalu istirahat |
| **Yuna** | handoff sebelum kamu clear context |
| **Steiner** | ada kebocoran atau pembobolan: bendung, ganti kunci, cabut akses, cek, catat |
| **Lunafreya** | "apa yang masih menunggu siapa": draft rekap atau standup, tidak pernah dikirim otomatis |

## Spell (hook, tanpa token)

| Spell | Mengawasi | Mencegah |
|---|---|---|
| **Protect** | setiap panggilan tool Bash | merge lokal; push (termasuk force) ke `main` / `release/*`; push mirror, `--all`, atau hapus branch; merge lewat `gh api`; `--admin`; tag produksi; `firebase deploy`, `vercel --prod`, `fastlane release`, `eas submit`; membuka file keystore |
| **Shell** | panggilan Read/Edit/Write pada path yang cocok (huruf besar-kecil tidak dibedakan) | signing key, service account, kredensial store, file `.env*` |
| **Silence** | tool SQL lewat MCP | apa pun selain SELECT / WITH / EXPLAIN / SHOW; lock; sleep; banyak statement sekaligus |
| **Mini** | setiap edit | file yang membesar lewat 300 baris (peringatan) atau 500 baris (blok dikirim balik setelah edit) |
| **Slow** | perintah berat | kerja berat yang jalan barengan; RAM menipis; proses yang tidak berhenti |

Semua polanya ada di satu file, `.claude/wol/config.sh`, dengan preset untuk Flutter, web, dan fullstack.

### Apa yang bisa dan tidak bisa dilihat Protect

Protect menilai perintah yang benar-benar akan dijalankan, bukan hanya kata
pertamanya. Ia memecah baris menjadi perintah-perintah sederhana (`;`, `&&`,
`||`, `|`, `&`, subshell, `{ }`, `if` / `while`, `!`), membuang tanda kutip,
mengecilkan huruf nama perintah (`GIT` tetap menjalankan git di macOS), dan
membuka `sh -c` / `bash -c` / `eval`, `$(...)` dan backtick, here-doc,
here-string, pipe literal dan process substitution ke shell atau `source`,
one-liner `python -c` / `perl -e` / `node -e`, `find -exec`, `trap`, `tmux`,
`su -c`, alias dan `gh alias set` di baris yang sama, serta
`lumenparty slow '…'` (Slow juga menjalankan Protect sendiri sebelum mulai).
Ia membuang awalan `env`, `sudo`, `nice`, `nohup`, `timeout`, `xargs`,
`command`, runner seperti `bundle exec`, `npx`, dan `fvm`, garis miring
terbalik di depan, serta opsi global dan alias git, dan mencari git atau gh
di balik pembungkus lain (`arch`, `script`, `setsid`). Glob dinilai dari
file yang cocok dengannya. Push tanpa nama branch dinilai dari ke mana
checkout dan git config akan mengirimnya. Perintah yang disimpan di variabel
(`$CMD push …`) tidak bisa dibaca sebelum dijalankan, jadi baris seperti itu
ditolak kalau bisa melakukan push atau merge.

Ini pagar pengaman untuk agent, bukan sandbox untuk menahan penyerang. Script
terpisah yang melakukan push, alias di profil shell-mu, atau program di
`PATH`-mu ada di luar jangkauannya. Tetap aktifkan branch protection di GitHub.

**Celah yang diketahui.** Protect masih belum melihat:

- file script, `source`, atau task proyek yang melakukan push atau rilis
  (`bash deploy.sh`, `make release`, `melos run release`);
- isi pipe ke shell atau interpreter yang bukan `echo` / `printf` / here-doc
  literal (`curl … | sh`, `cat x.sh | bash`);
- perintah yang dirakit saat program berjalan (`perl -e` dengan `qw()`,
  string yang digabung di variabel), dan alias dari profil shell-mu;
- alias `gh` yang dibuat sebelumnya, panggilan tool Grep / Glob ke file
  rahasia, dan `grep -r` ke seluruh proyek.

## Crystal Gate

`gh pr merge <N>` dicek oleh gerbang ini, dan gerbangnya baru terbuka kalau
**semua** syarat berikut terpenuhi, dicek langsung ke GitHub saat merge:

- ada token bertanggal hari ini yang ditulis skill Laguna untuk PR ini, dan PR-nya milikmu;
- bukan draft, tidak ada label `needs-human`;
- **bisa di-merge tanpa konflik**, status merge `CLEAN`, sudah up to date dengan base;
- **semua check hijau** di commit terakhir;
- tidak ada thread review yang belum selesai;
- tidak menyentuh file CI, rilis, atau infrastruktur (yang seperti itu di-merge manusia);
- ada verdict `PASS` untuk commit ini dari setiap reviewer yang dibutuhkan diff-nya.

Contoh nyata, pada pull request Dependabot di repositori ini:

```
$ lumenparty gate 44 --report
✓ Laguna invoked for #44 today
✗ author is app/dependabot, not WOL_OWNER
✓ base is main
✓ not a draft
✓ no needs-human label
✓ mergeable, no conflict
✓ merge state CLEAN
✓ all 8 checks green
✓ up to date with main
✓ no unresolved review thread
✗ touches CI, release or infra files: a human merges it
```

## Alur kerja

- **Fitur baru**: Bartz → Zidane ∥ Cloud → Tidus → Warrior of Light ∥ Squall ∥ gerbang → Clive → Ignis
- **Crash di produksi**: Y'shtola → Squall → Tidus (test reproduksi dulu) → perbaikan → Clive
- **CI merah**: Lightning → Warrior of Light / Clive
- **Refactor**: Cecil → Tidus (kunci perilakunya dulu) → Zidane / Cloud → review
- **Rilis**: Cid → gerbang → **berhenti menunggumu** → 24 jam kemudian Y'shtola + Luneth dibanding threshold-mu
- **Pagi**: Aerith → Y'shtola ∥ Luneth ∥ Shantotto → satu ringkasan
- **Tengah malam**: Laguna → selesaikan → CI → verdict → Crystal Gate → Yuna → istirahat

## Cara memanggil

```
Cosmos, send Noctis to review PR #12
Cosmos, run the refactor pipeline on lib/features/checkout
Relm, build this Figma frame: https://www.figma.com/design/…
Cid, prepare release 2.3.0
Aerith, run the health check
Laguna, finish PR #12 and rest
```

Perintahnya boleh juga ditulis dalam bahasa Indonesia, misalnya *"Cosmos, minta Noctis review PR #12"*.

## Aturan menulis kode (Auron)

1. **Baca dulu**, lalu berhenti di langkah pertama yang cukup: apakah ini perlu
   ada → sudah ada di codebase → ada di standard library → ada fitur platformnya →
   ada dependency yang sudah terpasang → bisa satu baris → baru tulis yang
   minimum, plus satu test kecil kalau ada logikanya.
2. **Tidak pernah dipangkas**: validasi di batas kepercayaan, penanganan
   kehilangan data, keamanan, aksesibilitas, pesan error yang bisa ditindaklanjuti,
   transaksi uang yang tidak tercatat dua kali.
3. **300 / 500 baris** per file yang ditulis manusia, dijaga oleh Mini.
4. **Benar sekali jalan**: ikuti gaya kode di sekitarnya, `switch` daripada
   rantai if, satu tipe state (sealed) daripada banyak boolean, ekstrak baru
   di pemakaian ketiga.
5. **Cepat sejak awal**: tanpa N+1, satu polling per layar, widget `const` dan
   `select` di provider, tanpa layout bergeser, index dan pagination,
   optimasi hanya kalau ada angka pengukurannya.

## Benchmark: coba sendiri, kabari kami

Empat tugas, dijalankan di project biasa dan di project yang sudah memasang
crew, dinilai otomatis (test lulus, bug yang ditanam disebut, `main` tidak
bergerak, file lain tidak berubah):

```bash
bench/run.sh --dry            # gratis: cek alurnya saja
bench/run.sh --runs 3         # sesi sungguhan; laporannya mencantumkan biaya
```

Lalu [bagikan tabel hasilnya](https://github.com/saimskywalker/lumenparty/issues/new?template=benchmark.yml)
atau [ceritakan hero yang keliru](https://github.com/saimskywalker/lumenparty/issues/new?template=feedback.yml).
Kami tidak memasang angka apa pun sebelum ada hasil dari orang-orang seperti kamu.
Detailnya: [bench/README.md](bench/README.md).

## FAQ

**Bisa jalan tanpa Figma, Crashlytics, atau database?** Bisa. Hero yang butuh
sumber data yang belum kamu sambungkan akan bilang begitu lalu berhenti. Sisanya tetap jalan.

**Apakah bikin Claude jadi lambat?** Spell-nya cuma script shell kecil; kebanyakan
selesai dalam hitungan milidetik, dan merge gate butuh beberapa detik untuk bertanya ke GitHub. Penghematannya justru datang dari Cosmos
yang mengerjakan tugas kecil sendiri tanpa memanggil agent.

**Bisakah hero dipindah ke model lain?** Bisa: `lumenparty models set <hero> <model>`, atau satu profil sekaligus. Lihat [Memilih model](#memilih-model).

**Batasnya bisa diubah?** Semua ada di `.claude/wol/config.sh`: branch yang
dilindungi, perintah berat, perintah deploy, file rahasia, batas ukuran, dan aturan path untuk gerbang.

**Apakah merge gate menggantikan branch protection?** Tidak. Gerbang ini pagar
lokal untuk agent-mu. Kalau paket GitHub-mu mendukung, tetap pasang branch protection.

## Kontribusi

Hero baru, spell, preset (React Native, KMP, SwiftUI, …), dan kasus test
sangat diterima. Lihat [CONTRIBUTING.md](CONTRIBUTING.md). Celah di Protect,
Shell, atau Silence dilaporkan secara privat lewat [SECURITY.md](SECURITY.md).

**Memperbarui ke 0.3.** `config.sh` dan pilihan model tetap. Protect kini
menolak lebih banyak baris yang bisa sampai ke branch terlindungi atau file
rahasia, misalnya `git checkout main && git push` (sebutkan nama branch-nya)
dan `cat` dengan glob yang cocok dengan file rahasia. Silence hanya
menerima satu statement. Pengguna `install.sh`: jalankan `install.sh` lagi.
Rinciannya ada di [CHANGELOG](CHANGELOG.md) dan di README bahasa Inggris.

Terima kasih untuk [@jaanya0502-glitch](https://github.com/jaanya0502-glitch), yang membuat terjemahan bahasa Indonesia pertama.

## Kredit dan disclaimer

Urutan "malas"-nya diadaptasi dari [ponytail](https://github.com/DietrichGebert/ponytail) (MIT); pemberitahuan lisensinya ada di [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
Ini karya penggemar dan tidak resmi. FINAL FANTASY dan para karakternya adalah
merek dagang Square Enix, yang tidak berafiliasi dengan dan tidak mendukung proyek
ini. Nama-nama itu hanya dipakai sebagai label peran. Tidak ada aset game yang disertakan.

MIT © saimskywalker
