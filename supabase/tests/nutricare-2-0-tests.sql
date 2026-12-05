-- ============================================================
-- Test verifikasi NutriCare 2.0 (jalankan dengan psql, LOkal saja)
-- Pola simulasi user:
--   begin; set local role authenticated;
--   set local request.jwt.claims = '{"sub":"<uuid>","role":"authenticated"}';
--   ...query...; rollback;
-- Setiap kasus dibungkus savepoint supaya error 23505 tidak menggugurkan transaksi.
-- ============================================================

\set VERBOSITY verbose

\set raka '11111111-1111-1111-1111-111111111111'
\set lain '22222222-2222-2222-2222-222222222222'
\set sari '33333333-3333-3333-3333-333333333333'
\set dimas '44444444-4444-4444-4444-444444444444'

\echo '=== Sanity: auth.uid() terbaca dari request.jwt.claims ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
select auth.uid() as uid_terbaca, public.peran_saya() as peran;
rollback;

-- ---------- Setup data uji (sebagai postgres) ----------
\echo '=== Setup: jadwal & reservasi uji ==='
-- bersihkan sisa run sebelumnya supaya test bisa diulang
delete from public.reservasi where topik in ('uji H-1', 'uji reschedule', 'uji batal');
delete from public.jadwal_ahli_gizi j
where j.ahli_gizi_id = :'sari'
  and j.tanggal in (current_date + 3, current_date + 4)
  and not exists (select 1 from public.reservasi r where r.jadwal_id = j.id);

insert into public.jadwal_ahli_gizi (ahli_gizi_id, tanggal, sesi, jam_mulai, jam_selesai, platform)
values (:'sari', current_date + 3, 1, '09:00', '09:45', 'google_meet') returning id as jadwal_a \gset
insert into public.jadwal_ahli_gizi (ahli_gizi_id, tanggal, sesi, jam_mulai, jam_selesai, platform)
values (:'sari', current_date + 3, 3, '16:00', '16:45', 'google_meet') returning id as jadwal_c \gset
insert into public.jadwal_ahli_gizi (ahli_gizi_id, tanggal, sesi, jam_mulai, jam_selesai, platform)
values (:'sari', current_date + 4, 1, '09:00', '09:45', 'google_meet') returning id as jadwal_e \gset

-- reservasi milik lain pada slot besok sesi 2 sudah dibuat oleh seed (terkonfirmasi)
select jadwal_id as jadwal_b, id as res_lain from public.reservasi
where mahasiswa_id = :'lain' and status = 'terkonfirmasi' limit 1 \gset

-- reservasi milik raka: slot HARI INI sesi 2 (untuk uji H-1, pasti < 24 jam),
-- slot +3 hari (reschedule), +4 hari (batal)
insert into public.reservasi (mahasiswa_id, jadwal_id, status, topik)
values (:'raka', (select id from public.jadwal_ahli_gizi where ahli_gizi_id = :'sari' and tanggal = current_date and sesi = 2), 'menunggu', 'uji H-1') returning id as res_h1 \gset
insert into public.reservasi (mahasiswa_id, jadwal_id, status, topik)
values (:'raka', :jadwal_a, 'menunggu', 'uji reschedule') returning id as res_raka \gset
insert into public.reservasi (mahasiswa_id, jadwal_id, status, topik)
values (:'raka', :jadwal_e, 'menunggu', 'uji batal') returning id as res_batal \gset

-- ============================================================
\echo ''
\echo '=== P1: jadwal_dengan_status terisi walau reservasi milik orang lain ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
\echo '-- dilihat RAKA: sesi 2 besok harus terisi, reservasi_id NULL:'
select jadwal_id, tanggal, sesi, status_slot, reservasi_id
from public.jadwal_dengan_status
where tanggal = current_date + 1 and sesi = 2;
rollback;

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "22222222-2222-2222-2222-222222222222", "role": "authenticated"}';
\echo '-- dilihat LAIN (pemiliknya): sesi 2 besok terisi, reservasi_id TERISI:'
select jadwal_id, tanggal, sesi, status_slot, reservasi_id
from public.jadwal_dengan_status
where tanggal = current_date + 1 and sesi = 2;
rollback;

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}';
\echo '-- dilihat SARI (ahli gizinya): reservasi_id TERISI:'
select jadwal_id, tanggal, sesi, status_slot, reservasi_id
from public.jadwal_dengan_status
where tanggal = current_date + 1 and sesi = 2;
rollback;

-- ============================================================
\echo ''
\echo '=== P2: memesan slot terisi -> error 23505 ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
savepoint sp_p2;
insert into public.reservasi (mahasiswa_id, jadwal_id, status, topik)
values (:'raka', :jadwal_b, 'menunggu', 'harus gagal 23505');
rollback to savepoint sp_p2;
rollback;

-- ============================================================
\echo ''
\echo '=== P3a: raka mengubah reservasi milik lain -> UPDATE 0 / ditolak ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
update public.reservasi set status = 'dibatalkan' where id = :res_lain;
rollback;

\echo '-- baris milik lain dilihat sebagai postgres (harus tetap terkonfirmasi):'
select id, mahasiswa_id, status from public.reservasi where id = :res_lain;

\echo ''
\echo '=== P3b: reschedule < H-1 (slot hari ini) -> harus GAGAL ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
savepoint sp_p3b;
update public.reservasi set status = 'reschedule', jadwal_id = :jadwal_c where id = :res_h1;
rollback to savepoint sp_p3b;
rollback;

\echo ''
\echo '=== P3c: raka reschedule reservasinya sendiri (> H-1) -> BERHASIL ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
update public.reservasi set status = 'reschedule', jadwal_id = :jadwal_c, alasan = 'bentuk jadwal kuliah'
where id = :res_raka;
\echo '-- reservasi setelah reschedule (jadwal_id_lama harus terisi):'
select id, jadwal_id, jadwal_id_lama, status, alasan from public.reservasi where id = :res_raka;
\echo '-- slot lama (jadwal A) harus bebas lagi (tersedia, tanpa reservasi_id):'
select jadwal_id, tanggal, sesi, status_slot, reservasi_id
from public.jadwal_dengan_status where jadwal_id = :jadwal_a;
rollback;

\echo ''
\echo '=== P3d: raka batal reservasinya sendiri (> H-1) -> slot bebas lagi ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
update public.reservasi set status = 'dibatalkan', alasan = 'berubah rencana' where id = :res_batal;
select id, status, jadwal_id_lama from public.reservasi where id = :res_batal;
\echo '-- slot E setelah batal (harus tersedia):'
select jadwal_id, status_slot, reservasi_id
from public.jadwal_dengan_status where jadwal_id = :jadwal_e;
rollback;

-- ============================================================
\echo ''
\echo '=== P4: mahasiswa hanya membaca resume terbit ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
\echo '-- dilihat RAKA (harus hanya baris terbit):'
select rk.id, rk.status, left(rk.evaluasi_food_diary, 40) as evaluasi
from public.resume_konsultasi rk;
rollback;

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "33333333-3333-3333-3333-333333333333", "role": "authenticated"}';
\echo '-- dilihat SARI (harus terbit + draf):'
select rk.id, rk.status from public.resume_konsultasi rk;
rollback;

-- ============================================================
\echo ''
\echo '=== P5: RLS menu_ratings, agregat, ulasan unik, nama depan via view ==='
select id as menu_soto from public.menus where nama like 'Soto Ayam%' \gset
select id as menu_ayam from public.menus where nama like 'Ayam Bakar Madu%' \gset

-- Rating Raka pada menu yang juga diulas Lain. Dipakai untuk membuktikan
-- ringkasan agregat menghitung baris yang tidak terlihat lewat tabel langsung.
insert into public.menu_ratings (menu_id, mahasiswa_id, rating, ulasan)
values (:menu_ayam, :'raka', 2, 'Porsi kurang, tapi bumbu enak')
on conflict (menu_id, mahasiswa_id) do update
  set rating = excluded.rating, ulasan = excluded.ulasan;

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
\echo '-- insert ulasan kedua untuk menu yang sama (path non-upsert, harus 23505):'
savepoint sp_p5;
insert into public.menu_ratings (menu_id, mahasiswa_id, rating, ulasan)
values (:menu_soto, :'raka', 2, 'duplikat, harus ditolak');
rollback to savepoint sp_p5;
\echo '-- upsert (on conflict) harus berhasil dan TIDAK menambah baris:'
insert into public.menu_ratings (menu_id, mahasiswa_id, rating, ulasan)
values (:menu_soto, :'raka', 4, 'Kuahnya bener banget, update dari 5')
on conflict (menu_id, mahasiswa_id) do update set rating = excluded.rating, ulasan = excluded.ulasan;
select count(*) as jumlah_baris_soto_raka, max(rating) as rating_terakhir
from public.menu_ratings where menu_id = :menu_soto and mahasiswa_id = :'raka';
rollback;

begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "22222222-2222-2222-2222-222222222222", "role": "authenticated"}';
\echo '-- tabel mentah menu_ratings dilihat LAIN (hanya baris miliknya, bukan baris Raka):'
select id, menu_id, mahasiswa_id, rating, ulasan
from public.menu_ratings order by id;
\echo '-- ringkasan_rating_menu menu Ayam Bakar dilihat LAIN (rata-rata 3.00 dari 2 ulasan, termasuk rating Raka):'
select * from public.ringkasan_rating_menu where menu_id = :menu_ayam;
\echo '-- view ulasan_menu dilihat LAIN (nama depan saja, milik_saya benar):'
select u.id, u.menu_id, u.nama_tampil, u.rating, u.milik_saya
from public.ulasan_menu u where u.menu_id = :menu_ayam order by u.id;
rollback;

-- bersihkan rating tambahan agar test bisa diulang
delete from public.menu_ratings where menu_id = :menu_ayam and mahasiswa_id = :'raka';

-- ============================================================
\echo ''
\echo '=== Bonus: ringkasan_harian & food_diary milik sendiri ==='
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';
select * from public.ringkasan_harian where mahasiswa_id = :'raka' and tanggal = current_date;
rollback;

-- ---------- Bersihkan data uji ----------
delete from public.reservasi where topik in ('uji H-1', 'uji reschedule', 'uji batal');
delete from public.jadwal_ahli_gizi j
where j.ahli_gizi_id = :'sari'
  and j.tanggal in (current_date + 3, current_date + 4)
  and not exists (select 1 from public.reservasi r where r.jadwal_id = j.id);
\echo '=== Selesai; data uji dibersihkan ==='
