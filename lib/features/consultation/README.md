# Halaman ahli gizi — tugas Bagus

Implementasi lokal mengikuti enam screen Redesign NutriCare: Daftar Pasien,
Detail Pasien, Ruang Sesi Konsultasi, Tulis Resume, Lihat Resume, Profil.
Tidak ada migrasi/reset atau perubahan data cloud yang dijalankan oleh pekerjaan ini.

## Struktur fitur

Kode halaman ahli gizi digabungkan ke `lib/features/consultation/`, mengikuti
struktur fitur kelompok. Halaman berada di `pages/`, komponen tampilan khusus
konsultasi di `widgets/`, repository di `data/`, model di `models/`, dan utilitas
PDF di `services/`. Komponen `lib/shared/` tetap untuk penggunaan lintas fitur.
Pintu masuk halaman ahli gizi adalah `pages/expert_portal_page.dart`.
Pengujiannya berada di `test/features/consultation/`.

## Menjalankan

Pratinjau langsung dengan data contoh terisolasi:

```powershell
flutter run -d chrome --dart-define=EXPERT_PREVIEW=true
```

Memakai Supabase kelompok dari konfigurasi `.env` yang sudah ada:

```powershell
flutter run -d chrome --dart-define=DATA_SOURCE=supabase
```

Di halaman login pilih **Masuk sebagai Ahli Gizi**, lalu gunakan akun Auth yang
sudah memiliki `profiles.role = 'ahli_gizi'`, `is_active = true`, dan baris
`ahli_gizi` dengan ID yang sama. Tidak ada akun demo otomatis dibuat di cloud.
Mode preview diabaikan jika `DATA_SOURCE=supabase`.

Route `/ahli-gizi/pasien` tersedia untuk integrasi halaman tim lain.
Home (`/ahli-gizi/home`) dan Jadwal (`/ahli-gizi/jadwal`) tetap milik anggota tim
lain; saat ini mengikuti halaman route belum tersedia yang sudah ada di aplikasi.
Login ahli gizi memakai ulang komponen login tim, dengan pemeriksaan peran dari
tabel `profiles`. Tidak mengubah alur login mahasiswa.

## Data dan aturan

- Daftar pasien berasal dari reservasi yang jadwalnya dimiliki ahli gizi yang
  login. Reservasi ditolak/dibatalkan tidak ditampilkan. Satu pasien ditampilkan
  sekali; sesi diurutkan menurut tanggal/jam jadwal. Semua sesi tersedia di detail.
- “Perlu resume” hanya untuk sesi selesai yang belum memiliki resume terbit.
- Food Diary mencakup hari ini dan enam hari sebelumnya, dengan hari tanpa
  catatan dihitung nol. Nilai kalori/makro memakai snapshot tersimpan pada diary,
  tanpa mengalikan porsi lagi. Persentase makro dihitung dari energi 4/4/9.
- Sesi hanya dapat mulai/selesai saat reservasi terkonfirmasi. Waktu mulai
  dipertahankan saat membuka kembali sesi. Timer merupakan tampilan waktu,
  bukan indikator bahwa koneksi video telah terbentuk.
- Resume disimpan sesudah sesi selesai. Evaluasi dan diet wajib diisi, evaluasi
  lanjutan 1–90 hari. Satu resume per reservasi memakai unique constraint yang ada.
- Publikasi membuat PDF dengan font Manrope yang sudah dibundel, mengunggahnya,
  lalu menyimpan URL dan status terbit. Kegagalan upload tidak menerbitkan resume;
  kegagalan simpan DB mencoba membersihkan file baru. PDF lama tidak ditimpa.
- Resume terbit tidak dapat diubah menjadi draf melalui UI. Memperbarui resume
  terbit harus menghasilkan PDF baru melalui tombol Terbitkan.
- Profil membaca identitas/SIP dari server, menambah keahlian dan menyimpan
  preferensi notifikasi. Jumlah sesi dihitung dari reservasi selesai. Tidak ada
  perubahan role, status verifikasi SIP, atau pembuatan akun ahli gizi dari UI ini.
- Preferensi pengingat disimpan; pengiriman notifikasi terjadwal memerlukan
  layanan pengingat kelompok yang berada di luar keenam halaman ini.

## Storage PDF — belum diterapkan di cloud

Pemilik database perlu memeriksa dan menjalankan
`supabase/setup/expert-resume-storage.sql` lewat SQL Editor sebagai pemilik tabel.
SQL ini membuat bucket publik `resume-konsultasi`, batas 5 MB, MIME PDF, dan
policy unggah/baca/hapus file milik ahli gizi. Upload hanya untuk reservasi
selesai milik ahli gizi tersebut. Tidak ada policy UPDATE karena objek selalu
dibuat dengan nama baru. Model URL publik mengikuti keputusan kelompok.

Skema aplikasi yang digunakan adalah 2.0. RLS tabel tetap diperlukan dan harus
sesuai migrasi 2.0 yang ada; tidak ada akses service_role di klien. Pemeriksaan
SQL cloud lewat konektor masih ditolak sehingga policy/bucket cloud belum
terverifikasi. Daftar proyek dari koneksi saat ini hanya memuat discord-bot dan
neuromove, bukan Tekber FP. Koneksi perlu diotorisasi ulang dengan akun owner
dan organisasi kuliah. Jangan menjalankan ulang migrasi 2.0 yang menghapus tabel lama.

Validasi oleh pemilik proyek dengan akun pengujian:

1. Siapkan ahli gizi A dan B, mahasiswa, jadwal dan reservasi A terkonfirmasi.
2. A dapat melihat pasiennya; B tidak dapat membaca diary/resume pasien A tanpa
   reservasi sendiri. Mahasiswa tidak dapat membuka portal ahli gizi.
3. Mulai/akhiri sesi A, simpan draf, lalu terbitkan. Periksa baris resume,
   object PDF, URL publik dan tampilan Consultation Record mahasiswa.
4. Pastikan mahasiswa tidak bisa membaca draf dan tidak dapat mengunggah PDF
   ke folder A. Pastikan kegagalan unggah tidak mengubah draf menjadi terbit.
5. Ubah preferensi dan tambah keahlian, muat ulang, pastikan tersimpan.

## Zoom — ditahan sesuai arahan pengguna

Belum ada Meeting SDK atau backend signature pada repository. Dalam mode
preview lokal, ruang sesi memakai gambar referensi asli Figma dan waktu contoh
14:30. Tombol kamera/mikrofon hanya mengubah state preview; tidak mengakses
perangkat atau membuat panggilan. Mode Supabase menampilkan video belum terhubung.

Kelima halaman lain sudah disesuaikan dengan frame Figma, setelah Daftar Pasien.
Data contoh lokal memakai nama, tanggal, isi draf/resume dan statistik pada desain.
Data Supabase tetap dibaca dari repository tanpa menulis fixture contoh ke cloud.
Tombol Unduh PDF pada preview web membuat file PDF lokal, tanpa Storage.

Yang diperlukan untuk melanjutkan integrasi sebenarnya:

- Aplikasi Zoom Meeting SDK milik kelompok dan platform target (web/Android/iOS).
- Backend signature terautentikasi yang memastikan pengguna peserta reservasi.
- Sumber meeting ID/passcode dan alur host (termasuk otorisasi host jika perlu).
- Secret SDK disimpan di backend/secret manager, tidak di `.env` yang dibundel
  ke Flutter dan tidak dikirim melalui chat.

Referensi resmi: https://developers.zoom.us/docs/meeting-sdk/web/

## Pemeriksaan lokal

```powershell
flutter test test/features/consultation test/features/auth test/consultation_repository_test.dart
```

48 pengujian terkait lulus setelah revisi Figma. Screenshot pemeriksaan dihasilkan
di `build/expert-review/` oleh pengujian halaman. Pengujian menggunakan repository
memory dan belum menggantikan validasi RLS, Storage atau Zoom terhadap cloud.
