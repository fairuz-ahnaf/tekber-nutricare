-- ============================================================
-- Seed NutriCare 2.0 — HANYA untuk Supabase lokal (Docker).
-- Semua tanggal relatif terhadap current_date.
-- Kata sandi semua akun demo: demo-nutricare-123
-- UUID tetap (deterministik):
--   raka  : 11111111-1111-1111-1111-111111111111 (mahasiswa)
--   lain  : 22222222-2222-2222-2222-222222222222 (mahasiswa kedua)
--   sari  : 33333333-3333-3333-3333-333333333333 (ahli gizi)
--   dimas : 44444444-4444-4444-4444-444444444444 (ahli gizi)
-- ============================================================

begin;

create extension if not exists pgcrypto with schema extensions;

-- ------------------------------------------------------------
-- 1. Akun auth (trigger on_auth_user_created otomatis membuat
--    profiles + mahasiswa / ahli_gizi)
-- ------------------------------------------------------------
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, created_at, updated_at,
  raw_app_meta_data, raw_user_meta_data,
  confirmation_token, recovery_token, email_change_token_new, email_change
) values
  ('00000000-0000-0000-0000-000000000000', '11111111-1111-1111-1111-111111111111',
   'authenticated', 'authenticated', 'raka@demo.local',
   extensions.crypt('demo-nutricare-123', extensions.gen_salt('bf')),
   now(), now() - interval '30 days', now(),
   '{"provider": "email", "providers": ["email"]}',
   '{"role": "mahasiswa", "nama_lengkap": "Raka Adiputra", "nrp": "21106001"}',
   '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', '22222222-2222-2222-2222-222222222222',
   'authenticated', 'authenticated', 'lain@demo.local',
   extensions.crypt('demo-nutricare-123', extensions.gen_salt('bf')),
   now(), now() - interval '28 days', now(),
   '{"provider": "email", "providers": ["email"]}',
   '{"role": "mahasiswa", "nama_lengkap": "Nadia Rahma", "nrp": "21106002"}',
   '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', '33333333-3333-3333-3333-333333333333',
   'authenticated', 'authenticated', 'sari@demo.local',
   extensions.crypt('demo-nutricare-123', extensions.gen_salt('bf')),
   now(), now() - interval '90 days', now(),
   '{"provider": "email", "providers": ["email"]}',
   '{"role": "ahli_gizi", "nama_lengkap": "dr. Sari Wulandari"}',
   '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', '44444444-4444-4444-4444-444444444444',
   'authenticated', 'authenticated', 'dimas@demo.local',
   extensions.crypt('demo-nutricare-123', extensions.gen_salt('bf')),
   now(), now() - interval '80 days', now(),
   '{"provider": "email", "providers": ["email"]}',
   '{"role": "ahli_gizi", "nama_lengkap": "Dimas Pratama"}',
   '', '', '', '');

-- Identitas email untuk GoTrue (wajib supaya bisa login)
insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at) values
  (gen_random_uuid(), '11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111',
   '{"sub": "11111111-1111-1111-1111-111111111111", "email": "raka@demo.local", "email_verified": true, "phone_verified": false}',
   'email', now(), now(), now()),
  (gen_random_uuid(), '22222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222',
   '{"sub": "22222222-2222-2222-2222-222222222222", "email": "lain@demo.local", "email_verified": true, "phone_verified": false}',
   'email', now(), now(), now()),
  (gen_random_uuid(), '33333333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333',
   '{"sub": "33333333-3333-3333-3333-333333333333", "email": "sari@demo.local", "email_verified": true, "phone_verified": false}',
   'email', now(), now(), now()),
  (gen_random_uuid(), '44444444-4444-4444-4444-444444444444', '44444444-4444-4444-4444-444444444444',
   '{"sub": "44444444-4444-4444-4444-444444444444", "email": "dimas@demo.local", "email_verified": true, "phone_verified": false}',
   'email', now(), now(), now());

-- ------------------------------------------------------------
-- 2. Lengkapi profil (dibuat oleh trigger)
-- ------------------------------------------------------------
update public.mahasiswa set
  prodi = 'S1 Sistem Informasi', angkatan = 2021, tanggal_lahir = date '2003-04-12',
  jenis_kelamin = 'L', tinggi_cm = 172.0, berat_kg = 65.0,
  tingkat_aktivitas = 'sedang', faktor_aktivitas = 1.375,
  target_kalori = 2300, target_karbo_g = 316, target_protein_g = 86, target_lemak_g = 77,
  pengingat_aktif = true,
  persetujuan_data_at = now() - interval '30 days',
  data_tubuh_updated_at = now() - interval '3 days'
where id = '11111111-1111-1111-1111-111111111111';

update public.mahasiswa set
  prodi = 'S1 Sistem Informasi', angkatan = 2021, tanggal_lahir = date '2003-09-21',
  jenis_kelamin = 'P', tinggi_cm = 160.0, berat_kg = 52.0,
  tingkat_aktivitas = 'ringan', faktor_aktivitas = 1.2,
  target_kalori = 2000, target_karbo_g = 275, target_protein_g = 75, target_lemak_g = 67,
  pengingat_aktif = true,
  persetujuan_data_at = now() - interval '28 days',
  data_tubuh_updated_at = now() - interval '10 days'
where id = '22222222-2222-2222-2222-222222222222';

update public.ahli_gizi set
  gelar = 'Sp.GK', bidang_utama = 'Klinis & dietetik',
  instansi = 'RS Pendidikan Unair / Mitra gizi ITS',
  no_sip = 'SIP-5083-ITS-2024', sip_terverifikasi = true,
  pengalaman_tahun = 8, rating = 4.9
where id = '33333333-3333-3333-3333-333333333333';

update public.ahli_gizi set
  gelar = 'S.Gz, M.Gizi', bidang_utama = 'Manajemen alergi',
  instansi = 'Mitra gizi ITS',
  no_sip = 'SIP-5122-ITS-2025', sip_terverifikasi = true,
  pengalaman_tahun = 5, rating = 4.8
where id = '44444444-4444-4444-4444-444444444444';

insert into public.keahlian_ahli_gizi (ahli_gizi_id, nama) values
  ('33333333-3333-3333-3333-333333333333', 'Gizi klinik'),
  ('33333333-3333-3333-3333-333333333333', 'Manajemen alergi'),
  ('44444444-4444-4444-4444-444444444444', 'Gizi olahraga'),
  ('44444444-4444-4444-4444-444444444444', 'Manajemen berat badan');

-- ------------------------------------------------------------
-- 3. Alergen & alergi mahasiswa
-- ------------------------------------------------------------
insert into public.alergen (nama, tampil_di_biodata) values
  ('Kacang tanah', true),
  ('Kacang pohon (mete)', true),
  ('Susu / laktosa', true),
  ('Seafood', true),
  ('Gluten', true),
  ('Telur', true);

insert into public.user_alergi (mahasiswa_id, alergen_id)
select '11111111-1111-1111-1111-111111111111', a.id
from public.alergen a where a.nama = 'Kacang tanah';

insert into public.pengingat_gizi (mahasiswa_id, jenis, judul, jam, is_aktif) values
  ('11111111-1111-1111-1111-111111111111', 'sarapan', 'Sarapan & energi pagi', '10:00', true),
  ('11111111-1111-1111-1111-111111111111', 'makan_siang', 'Jangan lewat makan siang', '13:00', true),
  ('11111111-1111-1111-1111-111111111111', 'evaluasi_malam', 'Evaluasi makan hari ini', '20:00', false);

-- ------------------------------------------------------------
-- 4. Stan & menu (angka dari spec BACKLOG-FARUQ §5)
-- ------------------------------------------------------------
insert into public.stan (nama, nama_penjual, lokasi_kantin, blok, nomor_stan, jam_buka, jam_tutup) values
  ('Depot Bu Nanik', 'Bu Nanik', 'Kantin Pusat', 'Blok A', '12', '07:00', '16:00'),
  ('Depot Bu Siti', 'Bu Siti', 'Kantin Pusat', 'Blok A', '14', '07:00', '15:00'),
  ('Warung Cak Har', 'Cak Har', 'Kantin Elektro', 'Blok B', '03', '07:30', '15:00'),
  ('Depot Bu Tin', 'Bu Tin', 'Kantin Informatika', 'Blok C', '07', '06:30', '14:00'),
  ('Depot Mantap', 'Bang Mantap', 'Kantin Pusat', 'Blok B', '21', '07:00', '15:00');

insert into public.menus (stan_id, nama, deskripsi, kategori, harga, porsi,
  kalori, karbo_g, protein_g, lemak_g, serat_g, komposisi, created_by)
select s.id,
  'Ayam Bakar Madu Bu Siti',
  'Ayam bakar bumbu madu dengan nasi hangat dan lalapan.',
  'makan_siang', 18000, 'Porsi normal', 480.0, 45.0, 32.0, 14.0, 3.0,
  E'Nasi putih\nAyam bakar bumbu madu\nLalapan timun & kubis',
  '33333333-3333-3333-3333-333333333333'
from public.stan s where s.nama = 'Depot Bu Siti';

insert into public.menus (stan_id, nama, deskripsi, kategori, harga, porsi,
  kalori, karbo_g, protein_g, lemak_g, serat_g, komposisi, created_by)
select s.id,
  'Soto Ayam Lamongan Cak Har',
  'Soto ayam kuah bening dengan koya, telur, dan nasi.',
  'makan_siang', 16000, 'Porsi normal', 380.0, 35.0, 24.0, 12.0, 2.5,
  E'Nasi putih\nSoto ayam kuah bening\nTelur rebus\nKoya',
  '33333333-3333-3333-3333-333333333333'
from public.stan s where s.nama = 'Warung Cak Har';

insert into public.menus (stan_id, nama, deskripsi, kategori, harga, porsi,
  kalori, karbo_g, protein_g, lemak_g, serat_g, komposisi, created_by)
select s.id,
  'Nasi Pecel Madiun Bu Tin',
  'Nasi pecel sayur dengan sambal kacang kental.',
  'semua', 12000, 'Porsi normal', 460.0, 62.0, 14.0, 16.0, 5.0,
  E'Nasi putih\nSayur pecel\nSambal kacang\nRempeyek',
  '33333333-3333-3333-3333-333333333333'
from public.stan s where s.nama = 'Depot Bu Tin';

insert into public.menus (stan_id, nama, deskripsi, kategori, harga, porsi,
  kalori, karbo_g, protein_g, lemak_g, serat_g, komposisi, created_by)
select s.id,
  'Bandeng Sambal Matah',
  'Ikan bandeng goreng dengan sambal matah dan nasi.',
  'makan_malam', 20000, 'Porsi normal', 410.0, 30.0, 28.0, 16.0, 2.0,
  E'Nasi putih\nIkan bandeng goreng\nSambal matah',
  '33333333-3333-3333-3333-333333333333'
from public.stan s where s.nama = 'Depot Mantap';

insert into public.menus (stan_id, nama, deskripsi, kategori, harga, porsi,
  kalori, karbo_g, protein_g, lemak_g, serat_g, komposisi, created_by)
select s.id,
  'Gado-Gado Telur & Tahu Mantap',
  'Gado-gado dengan telur, tahu, dan saus kacang.',
  'semua', 13000, 'Porsi normal', 385.0, 42.0, 18.0, 16.0, 6.2,
  E'Lontong\nSayur rebus\nTelur rebus\nTahu\nSaus kacang',
  '33333333-3333-3333-3333-333333333333'
from public.stan s where s.nama = 'Depot Mantap';

-- Kandungan alergen
insert into public.menu_alergen (menu_id, alergen_id, keterangan)
select m.id, a.id, 'Bumbu sambal kacang kental'
from public.menus m, public.alergen a
where m.nama = 'Nasi Pecel Madiun Bu Tin' and a.nama = 'Kacang tanah';

insert into public.menu_alergen (menu_id, alergen_id, keterangan)
select m.id, a.id, 'Saus kacang'
from public.menus m, public.alergen a
where m.nama = 'Gado-Gado Telur & Tahu Mantap' and a.nama = 'Kacang tanah';

insert into public.menu_alergen (menu_id, alergen_id, keterangan)
select m.id, a.id, 'Telur rebus'
from public.menus m, public.alergen a
where m.nama = 'Gado-Gado Telur & Tahu Mantap' and a.nama = 'Telur';

insert into public.menu_alergen (menu_id, alergen_id, keterangan)
select m.id, a.id, 'Ikan bandeng'
from public.menus m, public.alergen a
where m.nama = 'Bandeng Sambal Matah' and a.nama = 'Seafood';

-- Opsi pesan (Gado-Gado 3 opsi)
insert into public.menu_opsi_pesan (menu_id, label, alergen_id)
select m.id, 'Saus Kacang Dipisah Sendiri', a.id
from public.menus m, public.alergen a
where m.nama = 'Gado-Gado Telur & Tahu Mantap' and a.nama = 'Kacang tanah';

insert into public.menu_opsi_pesan (menu_id, label, alergen_id)
select m.id, 'Tanpa Telur', a.id
from public.menus m, public.alergen a
where m.nama = 'Gado-Gado Telur & Tahu Mantap' and a.nama = 'Telur';

insert into public.menu_opsi_pesan (menu_id, label, alergen_id)
select m.id, 'Kuah Bening Dipisah', null
from public.menus m
where m.nama = 'Gado-Gado Telur & Tahu Mantap';

insert into public.menu_opsi_pesan (menu_id, label, alergen_id)
select m.id, 'Sambal Kacang Dipisah Sendiri', a.id
from public.menus m, public.alergen a
where m.nama = 'Nasi Pecel Madiun Bu Tin' and a.nama = 'Kacang tanah';

-- Ulasan seed
insert into public.menu_ratings (menu_id, mahasiswa_id, rating, ulasan)
select m.id, '22222222-2222-2222-2222-222222222222', 4, 'Ayamnya empuk, bumbu meresap.'
from public.menus m where m.nama = 'Ayam Bakar Madu Bu Siti';

insert into public.menu_ratings (menu_id, mahasiswa_id, rating, ulasan)
select m.id, '11111111-1111-1111-1111-111111111111', 5, 'Kuahnya bener, porsi pas.'
from public.menus m where m.nama = 'Soto Ayam Lamongan Cak Har';

-- ------------------------------------------------------------
-- 5. Food diary hari ini (untuk ringkasan_harian)
-- ------------------------------------------------------------
insert into public.food_diary
  (mahasiswa_id, tanggal, jam, waktu_makan, sumber, menu_id, nama_makanan, porsi,
   kalori, karbo_g, protein_g, lemak_g, catatan)
values
  ('11111111-1111-1111-1111-111111111111', current_date, '07:30', 'sarapan',
   'manual', null, 'Oatmeal susu', 1, 320.0, 48.0, 12.0, 8.0, null);

insert into public.food_diary
  (mahasiswa_id, tanggal, jam, waktu_makan, sumber, menu_id, nama_makanan, porsi,
   kalori, karbo_g, protein_g, lemak_g, catatan)
select '11111111-1111-1111-1111-111111111111', current_date, '12:15', 'makan_siang',
  'nutriplate', m.id, m.nama, 1, 380.0, 35.0, 24.0, 12.0, 'Tanpa koya'
from public.menus m where m.nama = 'Soto Ayam Lamongan Cak Har';

-- ------------------------------------------------------------
-- 6. Jadwal ahli gizi (relatif current_date)
-- ------------------------------------------------------------
insert into public.jadwal_ahli_gizi (ahli_gizi_id, tanggal, sesi, jam_mulai, jam_selesai, platform)
values
  -- sari: hari ini
  ('33333333-3333-3333-3333-333333333333', current_date,     1, '09:00', '09:45', 'google_meet'),
  ('33333333-3333-3333-3333-333333333333', current_date,     2, '13:00', '13:45', 'google_meet'),
  ('33333333-3333-3333-3333-333333333333', current_date,     3, '16:00', '16:45', 'zoom'),
  -- sari: besok
  ('33333333-3333-3333-3333-333333333333', current_date + 1, 1, '09:00', '09:45', 'google_meet'),
  ('33333333-3333-3333-3333-333333333333', current_date + 1, 2, '13:00', '13:45', 'google_meet'),
  ('33333333-3333-3333-3333-333333333333', current_date + 1, 3, '16:00', '16:45', 'zoom'),
  -- sari: masa lalu (untuk riwayat & resume)
  ('33333333-3333-3333-3333-333333333333', current_date - 7, 1, '09:00', '09:45', 'google_meet'),
  ('33333333-3333-3333-3333-333333333333', current_date - 1, 2, '13:00', '13:45', 'google_meet'),
  -- dimas: hari ini
  ('44444444-4444-4444-4444-444444444444', current_date,     1, '09:00', '09:45', 'google_meet'),
  ('44444444-4444-4444-4444-444444444444', current_date,     2, '13:00', '13:45', 'google_meet'),
  ('44444444-4444-4444-4444-444444444444', current_date,     3, '16:00', '16:45', 'google_meet');

-- ------------------------------------------------------------
-- 7. Reservasi
-- ------------------------------------------------------------
-- lain: slot sari besok sesi 2 -> membuat slot itu penuh (terisi)
insert into public.reservasi (mahasiswa_id, jadwal_id, status, topik, link_meeting)
select '22222222-2222-2222-2222-222222222222', j.id, 'terkonfirmasi',
       'Kontrol pola makan & alergi', 'https://meet.google.com/nutricare-demo'
from public.jadwal_ahli_gizi j
where j.ahli_gizi_id = '33333333-3333-3333-3333-333333333333'
  and j.tanggal = current_date + 1 and j.sesi = 2;

-- raka: sesi selesai 7 hari lalu -> punya resume terbit
insert into public.reservasi
  (mahasiswa_id, jadwal_id, status, topik, link_meeting, mulai_at, selesai_at)
select '11111111-1111-1111-1111-111111111111', j.id, 'selesai',
       'Evaluasi defisit protein & alergi kacang', 'https://meet.google.com/nutricare-demo',
       (j.tanggal + j.jam_mulai) at time zone 'Asia/Jakarta',
       (j.tanggal + j.jam_selesai) at time zone 'Asia/Jakarta'
from public.jadwal_ahli_gizi j
where j.ahli_gizi_id = '33333333-3333-3333-3333-333333333333'
  and j.tanggal = current_date - 7 and j.sesi = 1;

-- raka: sesi selesai kemarin -> resume masih draf (tidak boleh dibaca mahasiswa)
insert into public.reservasi
  (mahasiswa_id, jadwal_id, status, topik, link_meeting, mulai_at, selesai_at)
select '11111111-1111-1111-1111-111111111111', j.id, 'selesai',
       'Evaluasi pola makan mingguan', 'https://meet.google.com/nutricare-demo',
       (j.tanggal + j.jam_mulai) at time zone 'Asia/Jakarta',
       (j.tanggal + j.jam_selesai) at time zone 'Asia/Jakarta'
from public.jadwal_ahli_gizi j
where j.ahli_gizi_id = '33333333-3333-3333-3333-333333333333'
  and j.tanggal = current_date - 1 and j.sesi = 2;

-- ------------------------------------------------------------
-- 8. Resume konsultasi
-- ------------------------------------------------------------
insert into public.resume_konsultasi
  (reservasi_id, evaluasi_food_diary, rencana_diet, target_air_ml,
   evaluasi_lanjutan_hari, status, pdf_url, terbit_at)
select r.id,
  E'Asupan protein rata-rata 52 g/hari (target 86 g). Sarapan rendah protein, makan siang sudah baik. Tidak ada reaksi alergi berat, tetapi makanan berbahan kacang tetap dihindari.',
  E'Tambah 1 telur atau tempe di sarapan. Pilih lauk protein hewani 1 porsi di makan malam. Air minimal 2,2 L/hari. Evaluasi lanjutan 14 hari.',
  2200, 14, 'terbit', 'resume/resume-raka-contoh.pdf', now() - interval '6 days'
from public.reservasi r
join public.jadwal_ahli_gizi j on j.id = r.jadwal_id
where r.mahasiswa_id = '11111111-1111-1111-1111-111111111111'
  and j.tanggal = current_date - 7 and j.sesi = 1;

insert into public.resume_konsultasi
  (reservasi_id, evaluasi_food_diary, rencana_diet, target_air_ml,
   evaluasi_lanjutan_hari, status, pdf_url, terbit_at)
select r.id,
  E'Draf evaluasi: pola makan mingguan membaik, protein masih di bawah target. Perlu konfirmasi ahli gizi sebelum terbit.',
  E'Draf rencana: tambah porsi protein nabati, kurangi gorengan.',
  2000, 7, 'draf', null, null
from public.reservasi r
join public.jadwal_ahli_gizi j on j.id = r.jadwal_id
where r.mahasiswa_id = '11111111-1111-1111-1111-111111111111'
  and j.tanggal = current_date - 1 and j.sesi = 2;

commit;
