# SKENARIO PERCOBAAN APLIKASI "LAPORAN & TINDAKAN RS" (Lapor Permata)

Dokumen penyusun skenario presentasi / pengujian fungsional.
Disusun dari pembacaan detail logika **controller** di `lib/app/modules/**` dan `lib/app/data/services/**`.

---

## 0. GAMBANAN UMUM APLIKASI

**Stack:** Flutter + GetX (view / controller / binding), backend REST (Dio), JWT, PostgreSQL.
**Base URL:** `ApiService.baseUrl` → `https://updates-phil-noted-surprise.trycloudflare.com/api` (sama untuk semua platform).

### 0.1 Peta Rute & Halaman (`lib/app/routes/app_routes.dart`)

| Rute | Halaman | Binding |
|---|---|---|
| `/login` | LoginView | AuthBinding |
| `/dashboard` | DashboardView | DashboardBinding |
| `/pelaporan` (Laporan) | LaporanView | LaporanBinding |
| `/tindakan` | TindakanView | TindakanBinding |
| `/report` | ReportView | ReportBinding |
| `/master-unit`, `/master-karyawan`, `/master-kategori`, `/master-template-tindakan`, `/master-role` | Master*View | masing-masing |

**Semua rute** dipasangi `AuthMiddleware`:
- Belum ada `jwt_token` di SharedPreferences → dialihkan paksa ke `/login` (tidak bisa loncat rute).
- Sudah login dan membuka `/login` → dialihkan ke `/dashboard`.

### 0.2 Lifecycle Status Laporan

```
Open ──PIC isi tindak lanjut──► On Progress ──seluruh checklist selesai (otomatis oleh backend)──► PENDING_APPROVAL (Menunggu Approval)
                                                                 │
                                            ┌────────────────────┴────────────────────┐
                          Pelapor klik "Setujui (Approve)"            Pelapor klik "Tolak & Kembalikan"
                          status = COMPLETED (Done)                    status = RETURNED + approval_note (wajib)
                                        │                                        │
                                        └── "Buka Kembali" (wajib catatan) ──────► kembali ke alur PIC
```

Endpoint pemanggilan:
- `POST /laporan` — buat laporan; `POST /evidence` — upload bukti
- `PUT /laporan/:id` — edit detail; `PUT /laporan/:id/pics` — ganti PIC
- `PUT /laporan/:id/status` — approve/return/buka kembali `{status, approval_note}`
- `PUT /laporan/:id/tindak-lanjut` — simpan keterangan + bukti tindak lanjut
- `DELETE /laporan/:id` — hapus laporan
- `POST /tindakan` (tambah langkah), `PUT /tindakan/:id/toggle` (checklist), `DELETE /tindakan/:id`
- `POST /tindakan/apply-template` (terapkan template)
- `GET /laporan`, `GET /tindakan/laporan/:id`, `GET /master/*`, `GET /notifications?limit=30`

### 0.3 Katalog Permission (`MasterDataStore.permissionGroups`)

| Grup | Key |
|---|---|
| Laporan | `laporan.lihat`, `laporan.buat`, `laporan.ubah`, `laporan.hapus`, `laporan.validasi`, `laporan.buka_kembali` |
| Tindakan | `tindakan.lihat`, `tindakan.ubah` |
| Report | `report.lihat`, `report.export` |
| Master Data | `master.unit`, `master.karyawan`, `master.kategori`, `master.template`, `master.role` |
| Wildcard | `*` (semua akses) |

**Penting:** `permissionsForRole()` → bila `permissions` role **belum pernah di-set (null)**, default: `R-01/Admin/Superadmin` = semua, lainnya = `laporan.lihat, laporan.buat, laporan.ubah, laporan.validasi, laporan.buka_kembali, tindakan.lihat, tindakan.ubah, report.lihat` (TANPA `laporan.hapus` dan `report.export`). Bila **sudah pernah di-set**, hanya yang dicentang yang berlaku (irisan dengan `allPermissions`).

### 0.4 Akun Demo (`AuthController.demoAccounts`, sandi semua `123456`)

| NIK | Nama | Unit | Peran dalam skenario |
|---|---|---|---|
| NIK-001 | Admin IT | U-IT | Admin (R-01, wildcard) |
| NIK-002 | Siti Aminah | U-PENDAFTARAN | Pelapor / validator |
| NIK-003 | Budi Teknisi | U-UMUM | PIC |
| NIK-004 | Andi IT | U-IT | PIC |

> Catatan: tombol "akun demo" pada layar login sudah **dikomentari**, jadi NIK harus diketik manual.

### 0.5 Aturan Non-permission yang berlaku di banyak skenario

1. **Laporan Done terkunci total** — tidak bisa diedit (`laporan_view`), semua kontrol Tindakan mati, `TindakanController.addActionItem/toggle/remove/applyTemplate/saveAction` menolak dengan pesan *"Laporan yang sudah Done tidak dapat diubah lagi."*
2. **PIC tidak boleh mengedit laporan** — pesan *"PIC yang ditugaskan tidak dapat mengedit laporan."*
3. **Hanya pelapor** yang boleh Approve / Tolak / Buka Kembali.
4. **Hapus laporan** — hanya Admin (R-01 / role mengandung "admin" / punya `laporan.hapus`) atau Pelapor.
5. **Daftar Tindakan** hanya menampilkan laporan tempat akun aktif menjadi PIC (`_isPicOfCurrentUser`: cek `penugasan_pic[]` → `id_nik_pic` koma → role admin → fallback unit).
6. **Bukti wajib** maksimal **5 MB** pada form laporan dan bukti tindak lanjut.

---

## DAFTAR SKENARIO

| Kode | Skenario | Prioritas |
|---|---|---|
| S1 | Autentikasi: login, validasi, guard rute | Tinggi |
| S2 | Autentikasi: lupa / reset kata sandi | Sedang |
| S3 | Hak akses menu (sidebar) berdasarkan permission role | Tinggi |
| S4 | Pembuatan laporan baru + seluruh rantai validasi form | Tinggi |
| S5 | Edit laporan (pelapor vs PIC vs status Done) | Tinggi |
| S6 | Filter, pencarian, dan tampilan daftar laporan | Sedang |
| S7 | Alur PIC: Berikan Tindakan → checklist → template | Tinggi |
| S8 | Simpan tindak lanjut (validasi bukti, ukuran, PIC, permission) | Tinggi |
| S9 | Approval pelapor: Setujui / Tolak & Kembalikan | Tinggi |
| S10 | Buka kembali laporan Done | Tinggi |
| S11 | Hapus laporan | Sedang |
| S12 | Dashboard: metrik, filter prioritas, navigasi | Sedang |
| S13 | Halaman Report: filter gabungan + Export PDF/Excel | Tinggi |
| S14 | Master Data (Unit, Kategori, Karyawan, Role, Template) + efek silang | Sedang |
| S15 | Notifikasi & deep link laporan | Sedang |
| S16 | Sesi: logout, pengaturan notifikasi perangkat | Sedang |
| S17 | Responsivitas desktop ≥900px vs mobile <900px | Rendah |
| S18 | End-to-end lintas akun (happy path utama presentasi) | Tinggi |

---

## S1 — AUTENTIKASI: LOGIN, VALIDASI, GUARD RUTE

**Prasyarat:** Aplikasi terbuka di halaman awal (`AppPages.INITIAL = /login`), belum ada sesi.

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 1.1 | Buka aplikasi | Berada di halaman Login; input NIK dan Kata Sandi kosong |
| 1.2 | Klik **Masuk** tanpa mengisi apa pun | Snackbar merah **"NIK dan Password tidak boleh kosong"** (`AuthController.login`, urutan validasi pertama) |
| 1.3 | Isi NIK `nik-002` (huruf kecil), kosongkan sandi, tekan Enter | NIK otomatis di-`trim().toUpperCase()`; tetap ditolak karena sandi kosong |
| 1.4 | Isi NIK `NIK-002` + sandi salah, tekan **Enter** | Enter pada field memicu `login()`; tombol Masuk menjadi spinner + disabled (`isLoading=true`) |
| 1.5 | Cek hasil 1.4 | Snackbar **"Login Gagal"** + pesan dari backend (`e.response.data['message']`) atau "Gagal menghubungi server: ..." untuk `DioException` |
| 1.6 | Isi NIK `NIK-002` + sandi `123456`, klik **Masuk** | Snackbar hijau **"Login Berhasil — Selamat datang, Siti Aminah (…unit…)"**, lalu `Get.offAllNamed(DASHBOARD)` |
| 1.7 | Verifikasi sesi (console/prefs) | Tersimpan: `jwt_token`, `id_nik`, `nama_karyawan`, `id_unit`, `unit_name`, `id_role`, `nama_role`; `MasterDataStore.fetchFromBackend()` + `fetchLaporanData()` + `fetchPrioritas()` + `NotificationService.fetchNotifications()` berjalan |
| 1.8 | Setelah login, ketik ulang `/login` (atau navigasi ke rute login) | `AuthMiddleware` mengarahkan ke `/dashboard` |
| 1.9 | Logout dulu, lalu coba buka `/pelaporan` (atau rute lain) tanpa token | Dipaksa kembali ke `/login` — **tidak bisa loncat rute** |
| 1.10 | Toggle ikon mata pada kolom sandi | `isPasswordHidden` berubah, sandi tampil/tersembunyi |

**Kriteria lulus:** tidak ada rute yang bisa dibuka tanpa `jwt_token`; pesan validasi persis seperti tertulis di kode.

---

## S2 — LUPA / RESET KATA SANDI

**Prasyarat:** Berada di halaman Login (bisa juga dari Menu akun → "Lupa / Reset kata sandi" setelah login).

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 2.1 | Klik **"Lupa kata sandi?"** | Dialog reset terbuka dengan NIK yang sedang diketik sudah terisi (`initialNik`) |
| 2.2 | Kosongkan NIK, isi sandi baru valid, klik simpan | Validator: **NIK wajib diisi** |
| 2.3 | Isi NIK, sandi baru `abc` | Ditolak — syarat keamanan: **min. 8 karakter + ada angka + ada simbol**; checklist keamanan tidak terpenuhi semua |
| 2.4 | Sandi valid (mis. `Rahasia123!`), konfirmasi berbeda | Snackbar **"Konfirmasi kata sandi tidak cocok."** |
| 2.5 | Sandi valid + konfirmasi sama, simpan | `POST /auth/reset-password {id_nik: UPPERCASE, new_password}` → 200: dialog tertutup (`pop(true)`), kolom sandi di layar login dikosongkan, snackbar hijau **"Kata sandi berhasil diubah…"** |
| 2.6 | (Negatif) Backend menolak / offline | Snackbar merah dengan pesan backend / "Gagal mereset kata sandi: …" |
| 2.7 | Indikator kekuatan sandi | Skor 0–4 → label *Belum diisi / Sangat Lemah / Lemah / Sedang / Kuat* |

---

## S3 — HAK AKSES MENU (SIDEBAR) BERDASARKAN PERMISSION

**Prasyarat:** Punya akses Master Role untuk membuat/mengubah role, atau gunakan role bawaan.

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 3.1 | Login dengan **R-01 / Admin (NIK-001)** | Sidebar: Dashboard, Laporan, Tindakan, Report, grup **PENGELOLAAN → Master Data** (Unit, Karyawan, Kategori, Template, Role) semuanya tampil (wildcard `*`) |
| 3.2 | Buat role **hanya** berisi `laporan.lihat` (di Master Role), assign ke karyawan, login ulang | Sidebar hanya menampilkan **Dashboard + Laporan**. Tindakan, Report, dan grup Master Data **hilang** |
| 3.3 | Role hanya `tindakan.lihat` | Menu Tindakan tampil; pada halaman Tindakan tombol **"Simpan & Sinkron"** `onPressed = null`; jika dipanggil → *"Akun Anda tidak memiliki akses untuk menyimpan tindak lanjut."* |
| 3.4 | Role hanya `report.lihat` | Menu Report tampil, tetapi tombol **Export PDF** dan **Export Excel** disabled |
| 3.5 | Role dengan `laporan.buat` tetapi **tanpa** `laporan.ubah` | Form laporan bisa dikirim (Kirim aktif), tetapi ikon **Edit** tidak tampil di kartu/detail |
| 3.6 | Role **tanpa** `laporan.buka_kembali` | Laporan Done: **tidak ada** tooltip/ikon "Buka kembali laporan" (bahkan jika akun adalah pelapor) |
| 3.7 | Role default `raw == null` (permission belum pernah di-set) selain R-01 | Punya `laporan.validasi` & `laporan.buka_kembali`, tetapi **tidak** punya `laporan.hapus` dan `report.export` → tombol Export disabled, hapus tidak tampil kecuali sebagai pelapor |
| 3.8 | Centang **seluruh** permission di Master Role lalu simpan | Tersimpan sebagai wildcard `*` (`_cleanPermissions`); role tetap mendapat fitur baru otomatis |
| 3.9 | Saat NIK belum termuat (`activeNik` kosong) | Semua menu sementara ditampilkan (anti "berkedip"), lalu menyusut setelah prefs terbaca |

---

## S4 — PEMBUATAN LAPORAN BARU + RANTAI VALIDASI FORM

**Prasyarat:** Login `NIK-002` (Siti Aminah, punya `laporan.buat`), buka menu **Laporan**.

**Kondisi awal form:** Tanggal laporan = hari ini (read-only, ikon gembok), Pelapor = "Nama · Unit" sesi login (read-only), Deadline = besok, Prioritas terisi otomatis (P-04 Rendah karena sisa hari > 3).

| # | Langkah | Hasil yang diharapkan (urutan persis seperti `_submitReport`) |
|---|---|---|
| 4.1 | Klik **Kirim** tanpa isi apa pun | **"Perihal wajib diisi."** |
| 4.2 | Isi Perihal saja → Kirim | **"Pilih kategori laporan terlebih dahulu."** |
| 4.3 | Pilih Kategori → Kirim | **"Pilih minimal satu orang PIC lain (bukan pelapor)."** — NIK pelapor sudah dikeluarkan dari opsi PIC |
| 4.4 | Cek dropdown PIC | Opsi = karyawan **aktif** saja, **tanpa NIK pelapor** dan tanpa PIC yang sudah dipilih; label "Nama - Unit"; chip bisa dihapus |
| 4.5 | Pilih 1 PIC → Kirim | **"Pilih prioritas laporan terlebih dahulu."** (hanya bila prioritas dikosongkan manual) |
| 4.6 | Ubah **Deadline** ke tanggal sebelum hari ini | 2 efek: (a) prioritas **berubah otomatis** — sisa ≤0 → Kritis, ≤1 → Tinggi, ≤3 → Sedang, >3 → Rendah; (b) saat Kirim → **"Deadline tidak boleh lebih awal dari tanggal laporan."** |
| 4.7 | Pilih tanggal kejadian lewat `date picker` (range 2010–2035) | Tersimpan; format dikirim ke backend **ISO `YYYY-MM-DD`** (`_toIsoDate` juga menerima input `dd/MM/yyyy`) |
| 4.8 | Semua terisi, **tanpa upload bukti** → Kirim | **"Bukti laporan (gambar/dokumen) wajib diunggah."** |
| 4.9 | Upload file **> 5 MB** | Ditolak: **"Ukuran file bukti (…) melebihi batas maksimal 5 MB. Silakan sesuaikan atau kompres file Anda."** |
| 4.10 | Klik "Pilih file" | Bottom-sheet sumber: **Galeri / Kamera / Dokumen**; pratinjau + nama file; tombol "Ganti file" & "Hapus file" |
| 4.11 | Lengkapi semua + bukti ≤5 MB → **Kirim** | `POST /laporan` (201/200) → `POST /evidence` (multipart, `id_laporan` + `file`) → `fetchLaporanData()` → refresh notifikasi → snackbar hijau **"Laporan berhasil dikirim."**, form di-reset, kartu baru muncul di daftar |
| 4.12 | Klik **Reset** di tengah pengisian | Seluruh field kembali ke kondisi awal |
| 4.13 | Login dengan role tanpa `laporan.buat` | Tombol **Kirim** disabled + teks merah **"Akun Anda tidak memiliki akses untuk menyimpan laporan."** |
| 4.14 | (Negatif) Backend tolak / offline | Snackbar merah "Gagal" + pesan backend (default "Gagal membuat laporan") |

**Data prioritas:** `id_prioritas` yang dikirim hasil resolusi nama→ID dari `listPrioritas` (`'Tinggi'` → `P-02`), diambil dari `GET /master/prioritas`.

---

## S5 — EDIT LAPORAN (PELAPOR vs PIC vs DONE)

| # | Akun | Kondisi | Langkah | Hasil yang diharapkan |
|---|---|---|---|---|
| 5.1 | NIK-002 (pelapor) | status ≠ Done | Klik ikon **Edit** pada kartu/detail | Form terisi dengan data lama; tombol berubah menjadi **"Perbarui"**; tanggal laporan tetap read-only |
| 5.2 | NIK-002 | status ≠ Done | Ubah perihal + tambah bukti baru → **Perbarui** | `PUT /laporan/:id` (200) → opsional `POST /evidence` → refresh → **"Laporan berhasil diperbarui."** |
| 5.3 | NIK-002 | status ≠ Done | Hapus PIC → simpan | Kirim `id_nik_pics` terbaru; bila kosong → **"Pilih minimal satu orang PIC lain (bukan pelapor)."** |
| 5.4 | NIK-003/NIK-004 (**PIC**) | status apa pun | Klik Edit | Ikon Edit tidak tampil; bila dipaksa submit → **"PIC yang ditugaskan tidak dapat mengedit laporan."** |
| 5.5 | siapa pun | **Done** | Klik Edit / submit | Ikon Edit tidak tampil; guard di `_submitReport` → **"Laporan yang sudah Done tidak dapat diubah lagi."** |
| 5.6 | role tanpa `laporan.ubah` | — | Lihat kartu laporan | Tombol/ikon Edit tidak tampil |
| 5.7 | Admin/PIC | — | Ganti PIC melalui dialog PIC | `PUT /laporan/:id/pics {id_nik_pics}` → daftar laporan & riwayat diperbarui (riwayat menampilkan "Penugasan PIC diperbarui: Nama") |

---

## S6 — FILTER, PENCARIAN, TAMPILAN DAFTAR LAPORAN

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 6.1 | Buka menu **Laporan** | Judul "Daftar Laporan RS"; daftar termuat dari `GET /laporan`; saat loading → spinner; kosong → ikon inbox **"Belum ada daftar laporan."** |
| 6.2 | Klik tombol filter | Bottom sheet: pencarian hint **"Cari judul/perihal atau nomor laporan..."**, chip "Semua", grup **Prioritas** (Tinggi/Sedang/Rendah), grup **Status** (Open/On Progress/Done), tombol **Reset** & **Terapkan** |
| 6.3 | Pilih 1 prioritas + 1 status → Terapkan | Daftar terfilter (AND antar grup); label trigger berubah jadi `"Tinggi · Open"` + badge angka jumlah filter |
| 6.4 | Tambahkan kata kunci perihal / nomor laporan | Filter `q:` diterapkan AND — hanya yang cocok tampil |
| 6.5 | Klik **Reset** / chip "Semua" | Semua filter dan pencarian dibersihkan, daftar kembali penuh |
| 6.6 | Pilih kombinasi tanpa data | Empty state |
| 6.7 | **Cek celah** — daftar status filter | Opsi **"Menunggu Approval"** dan **"Dikembalikan" TIDAK tersedia** di filter daftar laporan (berbeda dengan halaman Report yang lengkap) — catat sebagai temuan |
| 6.8 | Klik salah satu kartu | Membuka **detail laporan**: field lengkap (tanggal kejadian, pelapor, kategori, PIC, prioritas, deadline, bukti, last update by) format **DD-MM-YYYY**, blok approval, blok tindak lanjut, **Riwayat Laporan** (DESC, waktu WIB `DD-MM-YYYY HH:mm:ss WIB`, actor "Nama · Unit") |
| 6.9 | Klik **"Kembali ke Daftar"** | Kembali ke tampilan form + daftar |
| 6.10 | Detail tanpa data | **"Belum ada tindakan yang dicatat."** / **"Belum ada aktivitas riwayat yang dicatat."** |

---

## S7 — ALUR PIC: BERIKAN TINDAKAN → CHECKLIST → TEMPLATE

**Prasyarat:** Ada laporan dengan PIC = NIK-003 (Budi Teknisi), status Open.

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 7.1 | Login NIK-002, buka detail laporan yang PIC-nya NIK-003 | Tombol **"Berikan Tindakan"** tampil (atas & bawah) — hanya untuk PIC dan status ≠ Done |
| 7.2 | Klik tombol tersebut | Navigasi ke `Routes.TINDAKAN` + `TindakanController.selectReport(report)` → laporan langsung terpilih |
| 7.3 | Login NIK-003, buka menu **Tindakan** | Daftar hanya berisi laporan tempat NIK-003 menjadi PIC (fallback admin R-01 melihat semua, fallback unit bila `id_nik_pic` kosong) |
| 7.4 | Buka Tindakan tanpa memilih laporan | **"Pilih laporan pada daftar untuk mengisi tindak lanjut."** |
| 7.5 | Pilih laporan | Blok **Informasi Laporan** terisi (ID laporan, tgl laporan, tgl kejadian, deadline, perihal, pelapor "Nama · Unit", kategori, PIC, prioritas) — kosong → `-`; tanggal `DD-MM-YYYY`; checklist diambil dari `GET /tindakan/laporan/:id` |
| 7.6 | Blok **Template**: pilih template → klik **Terapkan** | Tombol Terapkan disabled bila belum memilih template; sukses → semua langkah template masuk checklist + snackbar hijau **"Langkah dari template ditambahkan ke daftar tindak lanjut."** (`POST /tindakan/apply-template {id_laporan, id_template}`) |
| 7.7 | Backend template tidak tersedia | Banner kuning **"Server belum terhubung, template contoh ditampilkan."** (TPL-01 4 langkah, TPL-02 3 langkah) |
| 7.8 | Kolom tulis kosong → **Tambah** | Snackbar **"Isi tindak lanjut terlebih dahulu."** |
| 7.9 | Isi langkah valid → **Tambah** (atau Enter) | `POST /tindakan {id_laporan, nama_tindakan}` → checklist ter-refresh; **status laporan berubah menjadi On Progress** |
| 7.10 | Centang 1 item | Optimistik lokal → `PUT /tindakan/:id/toggle {is_completed:true}`; item lain tidak ikut tercentang; setelah refresh, `GET /laporan` memperbarui status |
| 7.11 | (Negatif) Toggle gagal (server error) | Nilai checkbox **dikembalikan** (rollback) + snackbar merah **"Gagal memperbarui checklist"** |
| 7.12 | Klik hapus pada 1 langkah | `DELETE /tindakan/:id` → item hilang dari daftar dan backend |
| 7.13 | Centang **seluruh** checklist | Seluruh checklist selesai → status laporan otomatis menjadi **Menunggu Approval** (dijelaskan teks bantuan: *"Status otomatis menjadi 'Menunggu Approval' saat seluruh checklist selesai. Approval dilakukan oleh Pelapor."*) |
| 7.14 | Buka Tindakan sebagai akun **bukan PIC** | Laporan tersebut tidak ada di daftar |
| 7.15 | Role tanpa `tindakan.lihat` | `reportsForCurrentUser = []` → **"Belum ada pesan tindakan untuk akun ini."** |
| 7.16 | Filter prioritas/status/pencarian di daftar Tindakan | Berlaku pada `reportsForCurrentUser`; hasil kosong → empty state |

---

## S8 — SIMPAN TINDAK LANJUT (VALIDASI `saveAction()`)

**Prasyarat:** Halaman Tindakan, laporan terpilih, akun = PIC, status belum Done.

**Urutan validasi yang diharapkan (persis seperti kode):**

| # | Kondisi | Hasil |
|---|---|---|
| 8.1 | Tidak ada laporan terpilih | **"Pilih laporan yang akan ditindaklanjuti."** |
| 8.2 | Status laporan Done | **"Laporan yang sudah Done tidak dapat diubah lagi."** |
| 8.3 | Role tanpa `tindakan.ubah` | **"Akun Anda tidak memiliki akses untuk menyimpan tindak lanjut."** (tombol Simpan juga disabled) |
| 8.4 | Akun bukan PIC laporan | **"Laporan ini bukan tanggung jawab PIC akun Anda."** |
| 8.5 | `id_laporan` null | **"ID laporan tidak valid."** |
| 8.6 | **Tanpa bukti** (tidak ada bytes, tidak ada URL, `bukti_tindakan` kosong) | **"Bukti dokumen/foto tindak lanjut wajib diunggah sebelum menyimpan."** |
| 8.7 | File bukti **> 5 MB** | **"Ukuran file bukti tindak lanjut (X) melebihi batas maksimal 5 MB. Silakan sesuaikan ukuran file Anda."** |
| 8.8 | Lengkapi keterangan + bukti valid → **Simpan & Sinkron** | (a) `POST /evidence` multipart; (b) `PUT /laporan/:id/tindak-lanjut {keterangan_tindakan, bukti_tindakan}`; (c) refresh laporan + notifikasi → snackbar hijau **"Tindak lanjut berhasil disimpan."** |
| 8.9 | Isi keterangan saja, bukti sudah pernah ada di laporan | Diizinkan (bukti lama dianggap memenuhi syarat) |
| 8.10 | Laporan **Done** | Banner hijau **"Laporan ini sudah Done / disetujui oleh Pelapor. Data tindak lanjut tidak dapat diubah lagi."**; dropdown template, Terapkan, Tambah, checkbox, hapus, keterangan, area upload, tombol Simpan **semua nonaktif** |
| 8.11 | Status PENDING_APPROVAL | Banner ungu: *"…menunggu review dan persetujuan (approval) dari Pelapor."* |
| 8.12 | Status RETURNED / ada `approval_note` | Banner merah **"Catatan Pelapor (Laporan Dikembalikan untuk Perbaikan):"** + isi catatan |

---

## S9 — APPROVAL PELAPOR (SETUJUI / TOLAK & KEMBALIKAN)

**Prasyarat:** Laporan dengan status **Menunggu Approval** (hasil seluruh checklist selesai).

| # | Akun | Langkah | Hasil yang diharapkan |
|---|---|---|---|
| 9.1 | Bukan pelapor (NIK-003/NIK-001) | Buka detail laporan | Panel ungu + chip "Pending Approval", **tanpa** tombol Approve/Tolak; teks menyebut menunggu pelapor |
| 9.2 | **Pelapor (NIK-002)** | Buka detail (juga di kartu daftar) | Tombol **"Setujui (Approve)"** (hijau) dan **"Tolak & Kembalikan"** (merah) tampil |
| 9.3 | Pelapor → **Setujui** → dialog muncul → klik **Batal** | Tidak ada perubahan status |
| 9.4 | Pelapor → **Setujui** → **Setujui (Approve)** | `PUT /laporan/:id/status {status:'COMPLETED'}` → snackbar hijau **"Laporan berhasil disetujui dan dinyatakan selesai."** → chip **"Laporan Selesai & Disetujui"**, info **"Disetujui oleh …"**, `tgl_selesai` terisi (dihitung dari `approved_at`), panel hijau "Laporan Telah Disetujui (Done)" |
| 9.5 | Pelapor → **Tolak & Kembalikan** → klik tombol **tanpa catatan** | Dialog **tidak tertutup**; validasi **"Catatan penolakan wajib diisi"** |
| 9.6 | Isi catatan → **Tolak & Kembalikan** | `PUT /laporan/:id/status {status:'RETURNED', approval_note:…}` → snackbar **"Laporan berhasil dikembalikan kepada PIC dengan catatan."** → kartu menampilkan **"Dikembalikan: <catatan>"**, panel merah + kotak oranye "Catatan Pelapor" |
| 9.7 | Non-pelapor memaksa aksi (panggilan langsung) | **"Hanya pelapor yang dapat menyetujui laporan."** / **"Hanya pelapor yang dapat menolak approval laporan."** |
| 9.8 | Setelah status berubah | Notifikasi di-refresh (`fetchNotifications(silent:true)`), riwayat laporan bertambah baris baru |
| 9.9 | Status RETURNED di halaman Tindakan | Banner merah catatan pelapor; PIC bisa memperbaiki dan mengulang alur |

---

## S10 — BUKA KEMBALI LAPORAN DONE

| # | Akun / kondisi | Langkah | Hasil yang diharapkan |
|---|---|---|---|
| 10.1 | Pelapor + izin `laporan.buka_kembali` | Lihat kartu laporan Done | Tombol **"Buka kembali"** tampil (juga ikon di detail) |
| 10.2 | Klik → dialog → klik tombol **tanpa catatan** | Dialog tidak tertutup; validator **"Catatan atau alasan buka kembali wajib diisi"** |
| 10.3 | Isi catatan → **Buka kembali** | `PUT /laporan/:id/status {status:'RETURNED', approval_note}` → snackbar **"Laporan berhasil dibuka kembali untuk perbaikan."** → status tidak lagi Done, **tombol "Perbarui"/Edit kembali tersedia** |
| 10.4 | Pelapor **tanpa** izin `laporan.buka_kembali` | Tombol/tooltip "Buka kembali laporan" **tidak tampil**; status tetap Done |
| 10.5 | Non-pelapor (memaksa) | **"Hanya pelapor yang dapat membuka kembali laporan ini."** |
| 10.6 | Setelah dibuka kembali → perbaiki perihal → **Perbarui** | Tersimpan; laporan kembali ke alur perbaikan PIC |

> **Temuan untuk presentasi:** `test/report_reopen_test.dart` mengharapkan status hasil buka kembali = **`On Progress`** dan judul dialog **"Buka kembali laporan?"** (huruf kecil), sedangkan view mengirim **`RETURNED`** dengan judul **"Buka Kembali Laporan?"** — perlu disesuaikan/diwaspadai saat demonstrasi.

---

## S11 — HAPUS LAPORAN

| # | Akun | Langkah | Hasil yang diharapkan |
|---|---|---|---|
| 11.1 | Pelapor / Admin | Menu "⋮" → **Hapus** | Dialog **"Hapus laporan?"** / "Laporan <nomor> akan dihapus." → **Batal** tidak menghapus |
| 11.2 | Pelapor / Admin | Konfirmasi **Hapus** | `DELETE /laporan/:id` (200) → daftar diperbarui → snackbar **"Laporan berhasil dihapus."**, detail tertutup |
| 11.3 | Bukan pelapor & bukan admin | Lihat kartu | Tombol Hapus tidak tampil; bila dipanggil → **"Hanya Admin atau Pelapor yang dapat menghapus laporan ini."** |
| 11.4 | Setelah dihapus, klik notifikasi laporan tsb | `openLaporanDetail` → id tidak ada | Snackbar **"Laporan Tidak Tersedia — Laporan ini telah dihapus atau Anda tidak memiliki akses ke laporan tersebut."** (atau "Laporan Telah Dihapus…" untuk tipe REPORT_DELETED) |

---

## S12 — DASHBOARD: METRIK, FILTER PRIORITAS, NAVIGASI

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 12.1 | Login → Dashboard | Sapaan **"Selamat datang, {nama_karyawan}"**; data diambil dari `GET /laporan` + `GET /master/*` (sumber sama dengan halaman lain) |
| 12.2 | Baca 3 kartu metrik | **Laporan Terkirim** = seluruh laporan; **Pesan Tindakan** = laporan dengan status ≠ Done; **Tindakan Selesai** = status Done |
| 12.3 | Klik **Laporan Terkirim** | `Get.offNamed(LAPORAN)` |
| 12.4 | Klik **Pesan Tindakan** | `Get.offNamed(TINDAKAN)` |
| 12.5 | Klik **Tindakan Selesai** | Tidak ada navigasi (memang tanpa aksi) |
| 12.6 | Bagian **"Prioritas tindak lanjut"** → filter chip **Tinggi** | Hanya laporan prioritas Tinggi; chip **Semua** mengembalikan; multi **Tinggi + Sedang** menampilkan keduanya; kombinasi status menyaring lagi |
| 12.7 | Tambahkan kata kunci pada filter | Filter `q:` (perihal ATAU nomor laporan) diterapkan |
| 12.8 | Klik **Reset** pada bottom sheet | `priorityFilters.clear()` + refresh |
| 12.9 | Cek urutan kartu | Tinggi → Sedang → Rendah → lainnya; tie-break status Open → On Progress → Done |
| 12.10 | Tidak ada data | **"Tidak ada tindak lanjut yang perlu diprioritaskan."**; saat loading list kosong → spinner |
| 12.11 | Klik menu sidebar **Dashboard** (saat sudah di Dashboard) | Hanya `resetToInitialView()` (tanpa navigasi) |
| 12.12 | Klik menu sidebar dari halaman lain | `Get.offNamed(route)` + reset view terkait (filter & form dibersihkan) |

---

## S13 — HALAMAN REPORT: FILTER GABUNGAN + EXPORT

**Prasyarat:** Akun dengan `report.lihat` (+ `report.export` untuk export).

### Filter
| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 13.1 | Buka menu **Report** | Default: Periode "Semua periode", Jenis/Status/Unit = "Semua", teks **"N data ditemukan"**; tabel diurut **tanggal laporan DESC** |
| 13.2 | Klik Periode → `showDateRangePicker` (2020–2035) | Label berubah jadi `"DD-MM-YYYY - DD-MM-YYYY"`; laporan di luar rentang hilang (filter `tgl_laporan`, fallback `tgl_kejadian`, inklusif) |
| 13.3 | Jenis = **Laporan** | Hanya baris **tanpa** `detail_tindakan` |
| 13.4 | Jenis = **Tindakan** | Hanya baris yang **punya** `detail_tindakan` |
| 13.5 | Status = **Menunggu Approval** / **Dikembalikan** / **Done** / **On Progress** / **Open** | Hanya baris dengan status tersebut (normalisasi `COMPLETED→Done`, `PENDING_APPROVAL→Menunggu Approval`, `RETURNED→Dikembalikan`, `IN_PROGRESS→On Progress`, kosong→Open) |
| 13.6 | Unit = nama unit tertentu | Cocok terhadap **nama maupun ID** unit (case-insensitive) dari 4 sumber: unit pelapor, unit hasil NIK pelapor, unit PIC, unit hasil NIK PIC |
| 13.7 | Pencarian **"Kerusakan AC Ruang IGD"** | Hanya baris cocok; pencocokan mencakup nomor/id laporan, perihal, NIK/unit pelapor, NIK/unit PIC, kategori, **nama PIC**, **nama pelapor**; tombol X menghapus pencarian |
| 13.8 | Kombinasi filter tanpa data | **"Tidak ada data untuk filter ini."** |
| 13.9 | Ikon **Reset** (kanan atas) | Semua filter + pencarian dibersihkan |

### Tampilan
| # | Kondisi | Hasil |
|---|---|---|
| 13.10 | Desktop ≥900px | `DataTable` 10 kolom (Tanggal Laporan, Tanggal Kejadian, Kategori, Perihal, Pelapor, PIC, Tindakan, Status, Tgl Mulai Tindak Lanjut, Tgl Selesai) + scroll horizontal; kolom Tindakan menampilkan **semua** item `[x]`/`[ ]` tanpa dipotong |
| 13.11 | Mobile <900px | **Tidak ada DataTable**; kartu yang bisa dibuka/tutup (**"Detail" ↔ "Tutup"**) + progres **"x/y selesai"** + checklist (selesai dicoret) |

### Export
| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 13.12 | Klik **Export PDF** | File **`laporan_permata.pdf`**, A4 **landscape**, judul **"LAPORAN PERMATA"**, sub-judul `Rekapitulasi <jenis> • <periode> • <status> • <unit>`, header 10 kolom, footer **"Jumlah data: N"** (N = jumlah hasil filter), dibagikan via `Printing.sharePdf` |
| 13.13 | Klik **Export Excel** | File **`laporan_permata_<epoch>.xlsx`**, satu sheet **"Report"**: baris 0 "LAPORAN PERMATA", baris 1 "Rekapitulasi Laporan dan Tindak Lanjut", baris 2 "Periode: … • Jenis: … • Status: … • Unit: …", baris 4 header **ungu** (`FF8C3DD8`), data mulai baris 6, footer **"Jumlah data: N"** + **"Dicetak: DD/MM/YYYY HH:mm"** |
| 13.14 | Isi baris export | `[tanggal laporan, tanggal kejadian, kategori, perihal, pelapor, PIC, tindakan ([x]/[ ] digabung '; '), status, tgl mulai, tgl selesai]` — semua tanggal `DD-MM-YYYY` |
| 13.15 | Role **tanpa** `report.export` | Kedua tombol export **disabled** |
| 13.16 | (Negatif) Export gagal | SnackBar **"Gagal membuat PDF: …"** / **"Gagal membuat Excel: …"** |

---

## S14 — MASTER DATA + EFEK SILANG

Semua halaman master memakai `MasterDataStore` bersama (permanen), jadi data baru langsung terlihat di halaman lain. ID dibuat otomatis `MAX+1`.

### S14a Master Unit (`/master/units`)
| # | Langkah | Hasil |
|---|---|---|
| 14a.1 | Simpan dengan nama kosong | **"Nama unit wajib diisi."** |
| 14a.2 | Nama > 100 karakter | **"Nama unit maksimal 100 karakter."** |
| 14a.3 | Simpan valid | `POST /master/units {id_unit: UNIT-001/002/… (auto), nama_unit}` → tabel & store refresh |
| 14a.4 | Edit unit | `PUT /master/units/:id`; ID lama tidak tertimpa (audit trail) |
| 14a.5 | Hapus unit | `DELETE /master/units/:id` → daftar berkurang; nama lama tetap tampil di riwayat laporan lama via `_historicalUnitNames` |
| 14a.6 | Unit baru | Langsung muncul di **dropdown unit Master Karyawan** dan daftar filter unit di Report |
| 14a.7 | Pencarian | Filter pada `id_unit` & `nama_unit` |

### S14b Master Kategori (`/master/kategoris`)
| # | Langkah | Hasil |
|---|---|---|
| 14b.1 | Simpan kosong / >100 karakter | **"Jenis kategori wajib diisi."** / **"Jenis kategori maksimal 100 karakter."** |
| 14b.2 | Simpan valid | ID auto `KAT-01`, `KAT-02`, …; `POST /master/kategoris {id_kategori, nama_kategori, jenis_kategori}` |
| 14b.3 | Efek silang | Kategori baru langsung muncul di **dropdown kategori form Laporan** dan kolom Kategori di Report |

### S14c Master Karyawan (`/master/users`)
| # | Langkah | Hasil |
|---|---|---|
| 14c.1 | Tambah tanpa NIK / nama | **"NIK karyawan wajib diisi."** / **"Nama karyawan wajib diisi."** |
| 14c.2 | NIK > 50 atau nama > 150 karakter | Pesan batas karakter masing-masing |
| 14c.3 | Tambah baru tanpa sandi | **"Password wajib diisi untuk karyawan baru."** |
| 14c.4 | Sandi < 6 karakter | **"Password minimal 6 karakter."** |
| 14c.5 | NIK sudah ada (case-insensitive) | **"NIK \"…\" sudah digunakan karyawan lain."** |
| 14c.6 | Simpan valid | `POST /master/users {id_nik, nama_karyawan, id_unit, id_role, password}` → refresh store |
| 14c.7 | Edit dengan sandi kosong | Password tidak diubah (tidak dikirim) |
| 14c.8 | Hapus akun **sendiri** (NIK sama dengan sesi) | **"Tidak dapat menghapus akun yang sedang digunakan."** |
| 14c.9 | Hapus karyawan lain | `DELETE /master/users/:nik` → keluar dari daftar; nama tetap tampil di riwayat laporan lama (`_historicalEmployeeNames`) |
| 14c.10 | Efek silang | Karyawan baru langsung jadi **opsi PIC** di form Laporan dan PIC di Master Karyawan; pencarian mencakup NIK, nama, unit, role |
| 14c.11 | Karyawan soft-deleted (`deleted_at` terisi) | Tidak tampil di `listKaryawan`, tetapi namanya tetap diregistrasi untuk riwayat |

### S14d Master Role (`/master/roles`) — inti otorisasi
| # | Langkah | Hasil |
|---|---|---|
| 14d.1 | Nama kosong / > 50 karakter | **"Nama role wajib diisi."** / **"Nama role maksimal 50 karakter."** |
| 14d.2 | Simpan role baru | ID auto **`ROLE-01`**, `ROLE-02`, … (lanjut dari MAX) → `POST /master/roles {id_role, nama_role, deskripsi, permissions}` |
| 14d.3 | Centang permission per grup (Laporan/Tindakan/Report/Master Data) | Tersimpan sebagai list key; hanya key yang dikenal yang lolos (`_cleanPermissions`) |
| 14d.4 | Centang **semua** permission | Disimpan sebagai **wildcard `*`** |
| 14d.5 | Simpan role dengan **nol** permission | `permissions = []` (bukan null) → `permissionsForRole` mengembalikan **hanya irisan kosong** → user role ini **tidak punya akses apa pun** (beda dengan `raw==null` yang masih mendapat default) |
| 14d.6 | Assign role ke karyawan → login ulang | Sidebar, tombol, dan halaman menyesuaikan permission (lihat S3) |
| 14d.7 | Hapus role | `DELETE /master/roles/:id` → keluar dari daftar |

### S14e Master Template Tindakan (`/master/templates`)
| # | Langkah | Hasil |
|---|---|---|
| 14e.1 | Nama kosong / > 255 karakter | **"Nama template wajib diisi."** / **"Nama template maksimal 255 karakter."** |
| 14e.2 | Tanpa langkah tindakan | **"Tambahkan minimal satu tindakan pada template."** |
| 14e.3 | Simpan valid | ID auto `TPL-01`, `TPL-02`, … → `POST /master/templates {id_template, nama_template, list_tindakan:[{deskripsi_tindakan}]}` |
| 14e.4 | Efek silang | Template baru langsung muncul di **dropdown Template halaman Tindakan** dan bisa langsung diterapkan ke laporan (S7.6) |
| 14e.5 | Backend tidak terhubung | Halaman memakai data contoh (TPL-01/02/03) |
| 14e.6 | Hapus template | `DELETE /master/templates/:id`; halaman Tindakan ikut berubah setelah refresh |

---

## S15 — NOTIFIKASI & DEEP LINK

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 15.1 | Buka lonceng di header | `requestPermission()` + `GET /notifications?limit=30` lalu dialog tampil (full-width di layar <600, pojok kanan-atas ≥600) |
| 15.2 | Ada notifikasi belum dibaca | Ikon lonceng primer + **badge merah angka** (maks **"99+"**), tooltip *"$unread notifikasi baru"*, header chip *"$unread Baru"*, judul item bold + titik biru |
| 15.3 | Klik **"Tandai dibaca"** | `PUT /notifications/read-all` → `unreadCount = 0`; tombol hilang bila unread = 0 |
| 15.4 | Klik 1 item | `PUT /notifications/:id/read` (bila belum dibaca) → dialog tertutup → `openLaporanDetail(id_laporan)` → `viewingReportId` diisi → navigasi `/pelaporan` → **detail laporan langsung terbuka** |
| 15.5 | Klik notifikasi laporan yang sudah dihapus | Snackbar merah **"Laporan Tidak Tersedia…"** / **"Laporan Telah Dihapus…"** (tidak navigasi) |
| 15.6 | Klik **"Perbarui"** | Fetch ulang daftar notifikasi |
| 15.7 | Toggle **"Notifikasi perangkat"** ON | Simpan pref `device_notification_enabled`, minta izin sistem, toast **"Notifikasi Perangkat Aktif"** |
| 15.8 | Toggle OFF | Toast **"Notifikasi Dinonaktifkan"** (pref tetap tersimpan, bertahan setelah logout) |
| 15.9 | Polling 5 detik mendapat `unread_count` naik | Bunyi + snackbar TOP durasi 5 detik dengan tombol **"Lihat"** + (bila izin) notifikasi sistem |
| 15.10 | Tipe notifikasi | Ikon berbeda per tipe: `NEW_LAPORAN`, `LAPORAN_UPDATED/EDITED`, `PENDING_APPROVAL`, `RETURNED`, `COMPLETED`, `ASSIGN_PIC`, `REPORT_DELETED`, `EVIDENCE_UPLOADED/DELETED` |
| 15.11 | Daftar kosong | **"Belum ada notifikasi"** + "Pemberitahuan laporan baru atau tindak lanjut akan ditampilkan di sini." |
| 15.12 | Pembuatan/edit/approval laporan | Secara otomatis memanggil `fetchNotifications(silent:true)` — lonceng ikut bertambah |

---

## S16 — SESI: LOGOUT & PREFERSISTEN

| # | Langkah | Hasil yang diharapkan |
|---|---|---|
| 16.1 | Menu akun (tooltip **"Menu akun"**) → item tersedia | Header nama+unit (disabled), **Lihat profil**, **Lupa / Reset kata sandi**, **Keluar akun** |
| 16.2 | **Lihat profil** | Inisial avatar, Nama, Unit, NIK, Unit, Role, Status **Aktif**; tombol "Lupa / Reset Kata Sandi" dan "Tutut" |
| 16.3 | **Keluar akun** | Hapus `jwt_token, id_nik, nama_karyawan, id_unit, unit_name, id_role, nama_role`; notifikasi dibersihkan; `Get.offAllNamed(LOGIN)` |
| 16.4 | Setelah logout, coba buka rute lindung | Dialihkan ke `/login` (kembali ke S1.9) |
| 16.5 | Login lagi setelah toggle notifikasi perangkat ON sebelum logout | `device_notification_enabled` **tetap tersimpan** (sengaja tidak dihapus) |
| 16.6 | Data laporan setelah logout→login | Tidak dihapus saat logout; tersinkron ulang dari backend |

---

## S17 — RESPONSIVITAS (DESKTOP vs MOBILE)

| # | Kondisi | Halaman | Hasil yang diharapkan |
|---|---|---|---|
| 17.1 | ≥900px | Laporan | 2 kolom: form (60%) + daftar |
| 17.2 | <900px | Laporan | Form di atas, daftar di bawah (stacked) |
| 17.3 | ≥900px | Tindakan | Form kiri + daftar kanan |
| 17.4 | <900px | Report | **Tanpa DataTable** → kartu expand/collapse |
| 17.5 | <1024px | Sidebar | Otomatis **collapsed** (ikon + tooltip); klik menu saat collapsed → melebarkan sidebar |
| 17.6 | ≥900px / <900px | Login | Dua panel (brand + form) vs layout ringkas (form maks 440) |
| 17.7 | <600px / ≥600px | Lonceng notifikasi | Dialog full-width center vs pojok kanan-atas |
| 17.8 | Grid dashboard | Metrik 3/2/1 kolom (≥900/≥560/<560); kartu prioritas 3/2/1 (≥1400/≥900/<900) | Layout menyesuaikan |

---

## S18 — END-TO-END LINTAS AKUN (DEMO UTAMA)

Skenario cerita lengkap untuk diputar saat presentasi (~10 menit):

| # | Akun | Langkah | Hasil |
|---|---|---|---|
| 18.1 | NIK-002 (Siti, Pelapor) | Login → menu **Laporan** → isi form: perihal "AC Ruang IGD tidak dingin", kategori "Perbaikan / Maintenance", PIC **NIK-003 Budi Teknisi**, deadline besok, unggah foto bukti → **Kirim** | "Laporan berhasil dikirim." + kartu baru status **Open** |
| 18.2 | NIK-002 | Perhatikan **Dashboard** | Metrik "Laporan Terkirim" bertambah 1; kartu laporan muncul di "Prioritas tindak lanjut" sesuai prioritas turunan deadline |
| 18.3 | NIK-003 (Budi, PIC) | Login → menu **Tindakan** | Laporan dari NIK-002 **tampil** (dia PIC) |
| 18.4 | NIK-003 | Pilih laporan → **Terapkan template** "Perbaikan Fasilitas / AC" | 4 langkah masuk checklist + "Langkah dari template ditambahkan ke daftar tindak lanjut." |
| 18.5 | NIK-003 | Centang langkah 1–2 → perhatikan status | Laporan berubah **Open → On Progress** |
| 18.6 | NIK-003 | Isi keterangan + unggah **bukti hasil perbaikan** → **Simpan & Sinkron** | (a) Tanpa bukti → ditolak "Bukti dokumen/foto tindak lanjut wajib diunggah…"; (b) dengan bukti → **"Tindak lanjut berhasil disimpan."** |
| 18.7 | NIK-003 | Centang **sisa checklist** hingga habis | Status otomatis → **Menunggu Approval**; muncul notifikasi baru |
| 18.8 | NIK-004 (bukan pelapor) | Buka detail laporan tsb | Panel ungu, **tanpa** tombol Approve |
| 18.9 | NIK-002 (Pelapor) | Buka detail → **Tolak & Kembalikan** tanpa catatan | Validasi **"Catatan penolakan wajib diisi"** |
| 18.10 | NIK-002 | Isi "Foto bukti kurang jelas" → Tolak | Status **Dikembalikan** + catatan tampil di kartu & banner Tindakan |
| 18.11 | NIK-003 | Perbaiki: unggah bukti baru, centang ulang checklist sampai habis | Kembali → **Menunggu Approval** |
| 18.12 | NIK-002 | **Setujui (Approve)** | Status **Done**, panel hijau "Laporan Telah Disetujui (Done)", "Disetujui oleh …", muncul di metrik **Tindakan Selesai** |
| 18.13 | NIK-003 | Coba edit data tindakan di laporan Done | Semua kontrol mati; pesan **"Laporan yang sudah Done tidak dapat diubah lagi."** |
| 18.14 | NIK-002 | Buka **Report** → filter status Done → **Export PDF** & **Export Excel** | `laporan_permata.pdf` dan `laporan_permata_<epoch>.xlsx` berisi baris laporan tsb dengan tanda `[x]` |
| 18.15 | NIK-002 | Kembali ke laporan → **Buka kembali** (isi catatan) | Status keluar dari Done, tombol Edit aktif kembali |
| 18.16 | NIK-001 (Admin) | **Master Role** → buat role "Staf" hanya `laporan.lihat` → **Master Karyawan** → assign ke NIK-004 → NIK-004 login ulang | Sidebar NIK-004 tinggal Dashboard + Laporan |
| 18.17 | NIK-001 | Menu akun → **Keluar akun** | Kembali ke Login; sesi bersih; notifikasi perangkat tetap |

---

## TEMUAN / TITIK RAWAN (siap disiapkan saat presentasi)

Berdasarkan pembacaan silang **kode vs test**, beberapa titik ini perlu dikonfirmasi perilakunya:

1. **Filter status daftar laporan tidak lengkap** — opsi "Menunggu Approval" & "Dikembalikan" tidak ada di `laporan_view` (ada di Report).
2. **Hasil "Buka Kembali"** — kode mengirim `RETURNED`, sedangkan `test/report_reopen_test.dart` mengharapkan `On Progress`.
3. **Perbedaan teks** — test mencari "Detail Laporan" (huruf kecil "laporan" pada dialog) yang tidak ada di `lib/`; teks banner Done di Tindakan juga berbeda dengan ekspektasi test.
4. **Tombol "Muat ulang data" di Dashboard sudah dikomentari** — `test/filter_menu_test.dart` masih mengharapkannya.
5. **Tombol "Kirim Tindakan" sudah berganti "Simpan & Sinkron"** dan dropdown status sudah dihapus dari halaman Tindakan — beberapa test lama (`tindakan_view_test`) akan gagal.
6. **Akun demo disembunyikan** dari layar login — `test/auth_demo_login_test.dart` kemungkinan gagal.
7. **`_hasPermission` mengembalikan `true` bila NIK kosong** (Tindakan) dan `_can()` menganggap semua izin ada bila `DashboardController` belum terdaftar — jendela waktu singkat di mana kontrol tampak terbuka.
8. **Gagal upload evidence hanya `debugPrint`** — laporan/tindak lanjut tetap tersimpan walaupun bukti gagal diunggah (tidak membatalkan operasi).
9. **`laporan.validasi` tidak dipakai** untuk mengunci tombol Approve; kunci utamanya adalah **identitas pelapor**.

---

### Referensi file

- `lib/app/modules/auth/controllers/auth_controller.dart` (login, reset password)
- `lib/app/modules/auth/controllers/dashboard_controller.dart` (metrik, permission, logout)
- `lib/app/modules/laporan/controllers/laporan_controller.dart` (CRUD laporan, approval, tindak lanjut)
- `lib/app/modules/tindakan/controllers/tindakan_controller.dart` (checklist, template, saveAction)
- `lib/app/modules/report/controllers/report_controller.dart` (filter, status mapping, exportRows)
- `lib/app/modules/master/controllers/master_*.dart` (validasi CRUD master)
- `lib/app/data/services/master_data_store.dart` (permission, relasi, seed)
- `lib/app/data/services/api_services.dart` (base URL, JWT header)
- `lib/app/middleware/auth_middleware.dart` (guard rute)
- `lib/app/data/services/notification_service.dart` (polling 5 detik, deep link)
