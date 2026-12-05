-- Rancangan 2.0. MENGHAPUS tabel lama. Jangan diterapkan ke remote tanpa persetujuan tim.
-- Sumber: docs/handoff-assets/nutricare-2.1/NutriCare_ERD.dbml (4 Des 2026).
-- Hanya untuk Supabase LOKAL. Penyimpangan dari DBML dicatat di supabase/README.md.

-- Fungsi helper di bawah dibuat sebelum tabelnya; jangan validasi body saat CREATE.
set check_function_bodies = false;

-- ============================================================
-- 0. Hapus skema lama hasil migration 20261121000000
--    (semua tabel aplikasi lama, termasuk public.users dan
--    public.email_verifications yang digantikan Supabase Auth)
-- ============================================================
drop table if exists public.email_verifications cascade;
drop table if exists public.user_penyakit cascade;
drop table if exists public.user_alergi cascade;
drop table if exists public.food_diary cascade;
drop table if exists public.menu_ratings cascade;
drop table if exists public.menu_alergen cascade;
drop table if exists public.menus cascade;
drop table if exists public.notifikasi cascade;
drop table if exists public.reservasi cascade;
drop table if exists public.jadwal_ahli_gizi cascade;
drop table if exists public.profiles cascade;
drop table if exists public.users cascade;

-- ============================================================
-- 1. Ekstensi & helper (security definer agar policy tidak rekursif)
-- ============================================================
create extension if not exists pgcrypto with schema extensions;

-- Peran profil pengguna saat ini (bypass RLS supaya policy profiles tidak rekursif)
create or replace function public.peran_saya() returns text
language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid();
$$;

-- Apakah slot jadwal milik ahli gizi tertentu
create or replace function public.jadwal_milik(p_jadwal bigint, p_ahli uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.jadwal_ahli_gizi j
    where j.id = p_jadwal and j.ahli_gizi_id = p_ahli
  );
$$;

-- Apakah mahasiswa tertentu pernah reservasi dengan pengguna saat ini (ahli gizi)
create or replace function public.pasien_saya(p_mahasiswa uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1
    from public.reservasi r
    join public.jadwal_ahli_gizi j on j.id = r.jadwal_id
    where r.mahasiswa_id = p_mahasiswa and j.ahli_gizi_id = auth.uid()
  );
$$;

-- Pemilik (mahasiswa) sebuah reservasi
create or replace function public.reservasi_mahasiswa(p_reservasi bigint) returns uuid
language sql stable security definer set search_path = public as $$
  select r.mahasiswa_id from public.reservasi r where r.id = p_reservasi;
$$;

-- Ahli gizi pemilik slot dari sebuah reservasi
create or replace function public.reservasi_ahli(p_reservasi bigint) returns uuid
language sql stable security definer set search_path = public as $$
  select j.ahli_gizi_id
  from public.reservasi r
  join public.jadwal_ahli_gizi j on j.id = r.jadwal_id
  where r.id = p_reservasi;
$$;

-- updated_at otomatis
create or replace function public.set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ============================================================
-- 2. Akun & profil
-- ============================================================
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'mahasiswa' check (role in ('mahasiswa','ahli_gizi','admin')),
  nama_lengkap text not null,
  foto_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.mahasiswa (
  id uuid primary key references public.profiles(id) on delete cascade,
  nrp text not null unique,
  prodi text,
  angkatan smallint,
  tanggal_lahir date,
  jenis_kelamin char(1) check (jenis_kelamin in ('L','P')),
  tinggi_cm numeric(5,1) check (tinggi_cm between 100 and 250),
  berat_kg numeric(5,1) check (berat_kg between 20 and 300),
  bmi numeric(4,1) generated always as (
    case when tinggi_cm is null or berat_kg is null then null
         else round(berat_kg / power(tinggi_cm / 100.0, 2), 1) end
  ) stored,
  tingkat_aktivitas text not null default 'sedang'
    check (tingkat_aktivitas in ('ringan','sedang','aktif','sangat_aktif')),
  faktor_aktivitas numeric(4,3) not null default 1.375,
  target_kalori integer,
  target_karbo_g integer,
  target_protein_g integer,
  target_lemak_g integer,
  pengingat_aktif boolean not null default true,
  persetujuan_data_at timestamptz,
  data_tubuh_updated_at timestamptz
);

create table public.ahli_gizi (
  id uuid primary key references public.profiles(id) on delete cascade,
  gelar text not null,
  bidang_utama text,
  instansi text,
  no_sip text unique,
  sip_terverifikasi boolean not null default false,
  pengalaman_tahun smallint,
  rating numeric(2,1),
  notif_reservasi_baru boolean not null default true,
  notif_pengingat_sesi boolean not null default true
);

create table public.keahlian_ahli_gizi (
  id bigint generated by default as identity primary key,
  ahli_gizi_id uuid not null references public.ahli_gizi(id) on delete cascade,
  nama text not null,
  constraint uq_keahlian unique (ahli_gizi_id, nama)
);

create table public.pengingat_gizi (
  id bigint generated by default as identity primary key,
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  jenis text not null,
  judul text not null,
  jam time not null,
  is_aktif boolean not null default true,
  constraint uq_pengingat unique (mahasiswa_id, jenis)
);

-- Trigger profil: buat profiles (+ mahasiswa / ahli_gizi) saat user baru terdaftar.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_role text;
  v_nama text;
begin
  v_role := coalesce(new.raw_user_meta_data->>'role', 'mahasiswa');
  if v_role not in ('mahasiswa','ahli_gizi','admin') then
    v_role := 'mahasiswa';
  end if;
  v_nama := coalesce(new.raw_user_meta_data->>'nama_lengkap', split_part(new.email, '@', 1));

  insert into public.profiles (id, role, nama_lengkap)
  values (new.id, v_role, v_nama);

  if v_role = 'mahasiswa' then
    insert into public.mahasiswa (id, nrp)
    values (new.id, coalesce(new.raw_user_meta_data->>'nrp', 'NRP-' || substr(new.id::text, 1, 8)));
  elsif v_role = 'ahli_gizi' then
    insert into public.ahli_gizi (id, gelar)
    values (new.id, coalesce(new.raw_user_meta_data->>'gelar', '-'));
  end if;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- role & is_active tidak boleh diubah pengguna sendiri (dibolehkan hanya untuk admin)
create or replace function public.protect_profile_columns() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then
    return new; -- seed / service_role / postgres
  end if;
  if new.id is distinct from old.id then
    raise exception 'id profiles tidak boleh diubah.';
  end if;
  if auth.uid() = old.id
     and (new.role is distinct from old.role or new.is_active is distinct from old.is_active) then
    raise exception 'role dan is_active tidak boleh diubah oleh pemilik akun.';
  end if;
  return new;
end;
$$;

create trigger protect_profile_columns
  before update on public.profiles
  for each row execute function public.protect_profile_columns();

create trigger set_updated_at_profiles
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- ============================================================
-- 3. Alergi & kesehatan
-- ============================================================
create table public.alergen (
  id smallint generated by default as identity primary key,
  nama text not null unique,
  tampil_di_biodata boolean not null default false
);

create table public.user_alergi (
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  alergen_id smallint not null references public.alergen(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (mahasiswa_id, alergen_id)
);

create table public.user_penyakit (
  id bigint generated by default as identity primary key,
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  nama_penyakit text not null,
  constraint uq_user_penyakit unique (mahasiswa_id, nama_penyakit)
);

-- ============================================================
-- 4. Kantin & menu
-- ============================================================
create table public.stan (
  id bigint generated by default as identity primary key,
  nama text not null,
  nama_penjual text,
  lokasi_kantin text not null,
  blok text,
  nomor_stan text,
  jam_buka time,
  jam_tutup time,
  grade_higienitas text,
  tanggal_audit date,
  is_active boolean not null default true
);

create table public.menus (
  id bigint generated by default as identity primary key,
  stan_id bigint not null references public.stan(id) on delete restrict,
  nama text not null,
  deskripsi text,
  foto_url text,
  kategori text not null default 'semua'
    check (kategori in ('sarapan','makan_siang','makan_malam','semua')),
  harga integer not null check (harga >= 0),
  porsi text,
  kalori numeric(6,1) not null check (kalori >= 0),
  karbo_g numeric(5,1) not null default 0 check (karbo_g >= 0),
  protein_g numeric(5,1) not null default 0 check (protein_g >= 0),
  lemak_g numeric(5,1) not null default 0 check (lemak_g >= 0),
  serat_g numeric(5,1),
  natrium_mg numeric(6,1),
  zat_besi_mg numeric(4,1),
  komposisi text,
  sumber_gizi text not null default 'TKPI',
  created_by uuid not null references public.profiles(id) on delete restrict,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_menus_stan on public.menus(stan_id);

create table public.menu_alergen (
  menu_id bigint not null references public.menus(id) on delete cascade,
  alergen_id smallint not null references public.alergen(id) on delete cascade,
  keterangan text,
  primary key (menu_id, alergen_id)
);

create table public.menu_opsi_pesan (
  id bigint generated by default as identity primary key,
  menu_id bigint not null references public.menus(id) on delete cascade,
  label text not null,
  alergen_id smallint references public.alergen(id) on delete set null
);

create table public.menu_ratings (
  id bigint generated by default as identity primary key,
  menu_id bigint not null references public.menus(id) on delete restrict,
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  ulasan text,
  created_at timestamptz not null default now(),
  constraint uq_rating_menu_mahasiswa unique (menu_id, mahasiswa_id)
);
create index idx_menu_ratings_menu on public.menu_ratings(menu_id);

-- ============================================================
-- 5. Nutri Track
-- ============================================================
create table public.food_diary (
  id bigint generated by default as identity primary key,
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  tanggal date not null,
  jam time,
  waktu_makan text not null check (waktu_makan in ('sarapan','makan_siang','makan_malam')),
  sumber text not null default 'manual' check (sumber in ('manual','nutriplate','scan')),
  menu_id bigint references public.menus(id) on delete set null,
  nama_makanan text not null,
  porsi numeric(4,2) not null default 1 check (porsi > 0),
  keterangan_porsi text,
  kalori numeric(6,1) not null check (kalori >= 0),
  karbo_g numeric(5,1) not null default 0 check (karbo_g >= 0),
  protein_g numeric(5,1) not null default 0 check (protein_g >= 0),
  lemak_g numeric(5,1) not null default 0 check (lemak_g >= 0),
  catatan text,
  foto_url text,
  akurasi_scan numeric(4,1),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index idx_food_diary_mhs_tanggal on public.food_diary(mahasiswa_id, tanggal);

create trigger set_updated_at_food_diary
  before update on public.food_diary
  for each row execute function public.set_updated_at();

-- ============================================================
-- 6. Konsultasi
-- ============================================================
create table public.jadwal_ahli_gizi (
  id bigint generated by default as identity primary key,
  ahli_gizi_id uuid not null references public.ahli_gizi(id) on delete restrict,
  tanggal date not null,
  sesi smallint not null check (sesi between 1 and 3),
  jam_mulai time not null,
  jam_selesai time not null check (jam_selesai > jam_mulai),
  platform text not null default 'google_meet',
  is_aktif boolean not null default true,
  created_at timestamptz not null default now(),
  constraint uq_jadwal_slot unique (ahli_gizi_id, tanggal, sesi)
);
create index idx_jadwal_tanggal on public.jadwal_ahli_gizi(tanggal);

create table public.reservasi (
  id bigint generated by default as identity primary key,
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  jadwal_id bigint not null references public.jadwal_ahli_gizi(id) on delete restrict,
  jadwal_id_lama bigint references public.jadwal_ahli_gizi(id) on delete set null,
  status text not null default 'menunggu'
    check (status in ('menunggu','terkonfirmasi','reschedule','ditolak','dibatalkan','selesai')),
  topik text,
  link_meeting text,
  alasan text,
  mulai_at timestamptz,
  selesai_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Slot maksimal satu reservasi aktif; slot yang dibatalkan bisa dipesan lagi.
create unique index uq_reservasi_jadwal_aktif
  on public.reservasi (jadwal_id)
  where status in ('menunggu','terkonfirmasi','reschedule');
create index idx_reservasi_mhs on public.reservasi(mahasiswa_id);

create trigger set_updated_at_reservasi
  before update on public.reservasi
  for each row execute function public.set_updated_at();

-- Guard perubahan reservasi oleh mahasiswa (aturan H-1, Asia/Jakarta)
create or replace function public.guard_reservasi_mahasiswa() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_aktor uuid := auth.uid();
  v_role text;
  v_mulai timestamptz;
begin
  if v_aktor is null then
    return new; -- seed / service_role / postgres
  end if;

  select role into v_role from public.profiles where id = v_aktor;
  if v_role = 'admin' then
    return new;
  end if;

  if v_role = 'mahasiswa' then
    if new.id is distinct from old.id or new.mahasiswa_id is distinct from old.mahasiswa_id then
      raise exception 'Reservasi milik orang lain tidak boleh diubah.';
    end if;
    if new.topik is distinct from old.topik
       or new.link_meeting is distinct from old.link_meeting
       or new.mulai_at is distinct from old.mulai_at
       or new.selesai_at is distinct from old.selesai_at
       or new.created_at is distinct from old.created_at then
      raise exception 'Mahasiswa hanya boleh mengubah status, jadwal, dan alasan.';
    end if;

    if old.status in ('dibatalkan','selesai','ditolak') then
      raise exception 'Reservasi sudah berakhir dan tidak bisa diubah.';
    end if;
    if new.status not in ('dibatalkan','reschedule') then
      raise exception 'Mahasiswa hanya boleh membatalkan (dibatalkan) atau reschedule.';
    end if;

    -- Aturan H-1: tidak boleh batal/reschedule kurang dari 24 jam sebelum sesi (Asia/Jakarta)
    select (j.tanggal + j.jam_mulai) at time zone 'Asia/Jakarta' into v_mulai
    from public.jadwal_ahli_gizi j where j.id = old.jadwal_id;
    if v_mulai is not null and v_mulai < now() + interval '24 hours' then
      raise exception 'Batas H-1: tidak boleh batal/reschedule kurang dari 24 jam sebelum sesi.';
    end if;

    if new.status = 'dibatalkan' then
      if new.jadwal_id is distinct from old.jadwal_id then
        raise exception 'Membatalkan tidak boleh mengubah jadwal.';
      end if;
      if new.jadwal_id_lama is distinct from old.jadwal_id_lama then
        raise exception 'Membatalkan tidak boleh mengisi jadwal_id_lama.';
      end if;
    else -- reschedule
      if new.jadwal_id = old.jadwal_id then
        raise exception 'Reschedule harus memilih slot baru.';
      end if;
      new.jadwal_id_lama := old.jadwal_id;
    end if;
    return new;
  end if;

  if v_role = 'ahli_gizi' then
    if not public.jadwal_milik(old.jadwal_id, v_aktor) then
      raise exception 'Reservasi bukan pada slot milik Anda.';
    end if;
    if new.mahasiswa_id is distinct from old.mahasiswa_id then
      raise exception 'Pemilik reservasi tidak boleh diganti.';
    end if;
    return new;
  end if;

  raise exception 'Tidak berwenang mengubah reservasi.';
end;
$$;

create trigger guard_reservasi_mahasiswa
  before update on public.reservasi
  for each row execute function public.guard_reservasi_mahasiswa();

-- Notifikasi otomatis (DBML: dibuat trigger saat reservasi dibuat / berubah status)
create or replace function public.notif_reservasi() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_ahli uuid;
begin
  select j.ahli_gizi_id into v_ahli
  from public.jadwal_ahli_gizi j where j.id = new.jadwal_id;

  if tg_op = 'INSERT' then
    insert into public.notifikasi (user_id, jenis, judul, pesan, reservasi_id)
    values (new.mahasiswa_id, 'reservasi_baru', 'Reservasi dikirim',
            'Reservasi konsultasimu menunggu konfirmasi ahli gizi.', new.id);
    if v_ahli is not null then
      insert into public.notifikasi (user_id, jenis, judul, pesan, reservasi_id)
      values (v_ahli, 'reservasi_baru', 'Reservasi baru',
              'Ada permintaan konsultasi baru dari mahasiswa.', new.id);
    end if;
  elsif tg_op = 'UPDATE' and new.status is distinct from old.status then
    insert into public.notifikasi (user_id, jenis, judul, pesan, reservasi_id)
    values (new.mahasiswa_id, 'status_konsultasi', 'Status reservasi: ' || new.status,
            'Status reservasimu berubah menjadi ' || new.status || '.', new.id);
  end if;
  return new;
end;
$$;

create trigger notif_reservasi
  after insert or update of status on public.reservasi
  for each row execute function public.notif_reservasi();

create table public.resume_konsultasi (
  id bigint generated by default as identity primary key,
  reservasi_id bigint not null unique references public.reservasi(id) on delete cascade,
  evaluasi_food_diary text not null,
  rencana_diet text not null,
  target_air_ml integer,
  evaluasi_lanjutan_hari smallint,
  status text not null default 'draf' check (status in ('draf','terbit')),
  pdf_url text,
  terbit_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger set_updated_at_resume
  before update on public.resume_konsultasi
  for each row execute function public.set_updated_at();

-- Notifikasi saat resume diterbitkan
create or replace function public.notif_resume_terbit() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_mhs uuid;
begin
  if new.status = 'terbit' and (tg_op = 'INSERT' or old.status is distinct from 'terbit') then
    select r.mahasiswa_id into v_mhs from public.reservasi r where r.id = new.reservasi_id;
    if v_mhs is not null then
      insert into public.notifikasi (user_id, jenis, judul, pesan, reservasi_id)
      values (v_mhs, 'resume_terbit', 'Resume konsultasi terbit',
              'Resume konsultasimu sudah bisa dibaca.', new.reservasi_id);
    end if;
  end if;
  return new;
end;
$$;

create trigger notif_resume_terbit
  after insert or update of status on public.resume_konsultasi
  for each row execute function public.notif_resume_terbit();

-- ============================================================
-- 7. Nutrisight & promo
-- ============================================================
create table public.artikel (
  id bigint generated by default as identity primary key,
  judul text not null,
  kategori text not null check (kategori in ('tips_kantin','protein_hemat','alergi','olahraga')),
  ringkasan text not null,
  ringkasan_kilat text,
  isi text not null,
  gambar_url text,
  penulis_id uuid not null references public.profiles(id) on delete restrict,
  peninjau_id uuid references public.ahli_gizi(id) on delete set null,
  is_unggulan boolean not null default false,
  menit_baca smallint,
  url_sumber text,
  terbit_at timestamptz not null default now(),
  is_active boolean not null default true
);

create table public.artikel_menu (
  artikel_id bigint not null references public.artikel(id) on delete cascade,
  menu_id bigint not null references public.menus(id) on delete cascade,
  urutan smallint not null default 1,
  primary key (artikel_id, menu_id)
);

create table public.ebook (
  id bigint generated by default as identity primary key,
  judul text not null,
  penulis text,
  jumlah_halaman smallint,
  file_url text not null,
  preview_url text,
  cover_url text,
  daftar_isi jsonb,
  created_at timestamptz not null default now()
);

create table public.promo (
  id bigint generated by default as identity primary key,
  judul text not null,
  deskripsi text,
  mulai date not null,
  selesai date not null,
  ebook_id bigint references public.ebook(id) on delete set null,
  banner_url text,
  syarat text,
  is_active boolean not null default true,
  check (selesai >= mulai)
);

create table public.klaim_ebook (
  id bigint generated by default as identity primary key,
  mahasiswa_id uuid not null references public.mahasiswa(id) on delete cascade,
  promo_id bigint not null references public.promo(id) on delete restrict,
  reservasi_id bigint references public.reservasi(id) on delete set null,
  status text not null default 'menunggu' check (status in ('menunggu','aktif')),
  created_at timestamptz not null default now(),
  aktif_at timestamptz,
  constraint uq_klaim unique (mahasiswa_id, promo_id)
);

-- notifikasi dibuat setelah artikel (FK artikel_id)
create table public.notifikasi (
  id bigint generated by default as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  jenis text not null check (jenis in
    ('pengingat_makan','evaluasi_malam','reservasi_baru','status_konsultasi',
     'reschedule','pengingat_sesi','resume_terbit','artikel_baru')),
  judul text not null,
  pesan text not null,
  reservasi_id bigint references public.reservasi(id) on delete set null,
  artikel_id bigint references public.artikel(id) on delete set null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
create index idx_notifikasi_user on public.notifikasi(user_id);

-- ============================================================
-- 9. View
-- ============================================================

-- ringkasan_harian: mengikuti RLS food_diary + mahasiswa (security_invoker)
create view public.ringkasan_harian
with (security_invoker = true) as
select
  fd.mahasiswa_id,
  fd.tanggal,
  sum(fd.kalori) as total_kalori,
  sum(fd.karbo_g) as total_karbo_g,
  sum(fd.protein_g) as total_protein_g,
  sum(fd.lemak_g) as total_lemak_g,
  case when m.target_kalori > 0
       then round((sum(fd.kalori) / m.target_kalori * 100)::numeric, 1) end as capaian_persen,
  case when m.target_kalori > 0
       then round((sum(fd.kalori) / m.target_kalori * 100)::numeric, 1) >= 70 end as berhasil
from public.food_diary fd
join public.mahasiswa m on m.id = fd.mahasiswa_id
group by fd.mahasiswa_id, fd.tanggal, m.target_kalori;

-- jadwal_dengan_status: perlu melihat reservasi milik orang lain untuk status "terisi",
-- tapi tidak membocorkan reservasi_id mereka (security definer, hanya kolom terbatas).
create view public.jadwal_dengan_status as
select
  j.id as jadwal_id,
  j.ahli_gizi_id,
  j.tanggal,
  j.sesi,
  j.jam_mulai,
  j.jam_selesai,
  j.platform,
  (case
    when not j.is_aktif then 'nonaktif'
    when r.id is not null then 'terisi'
    when (j.tanggal + j.jam_selesai) at time zone 'Asia/Jakarta' < now() then 'lewat'
    else 'tersedia'
  end)::text as status_slot,
  (case
    when r.id is not null
         and (r.mahasiswa_id = auth.uid() or j.ahli_gizi_id = auth.uid())
    then r.id
  end) as reservasi_id
from public.jadwal_ahli_gizi j
left join lateral (
  select r2.id, r2.mahasiswa_id
  from public.reservasi r2
  where r2.jadwal_id = j.id
    and r2.status in ('menunggu','terkonfirmasi','reschedule')
  limit 1
) r on true;

-- ulasan_menu: hanya membuka nama depan pengulas; milik_saya dari auth.uid()
create view public.ulasan_menu as
select
  mr.id,
  mr.menu_id,
  split_part(p.nama_lengkap, ' ', 1) as nama_tampil,
  mr.rating,
  mr.ulasan,
  mr.created_at,
  (mr.mahasiswa_id = auth.uid()) as milik_saya
from public.menu_ratings mr
join public.profiles p on p.id = mr.mahasiswa_id;

-- ringkasan_rating_menu: agregat semua rating tanpa membuka identitas/ulasan.
-- Sengaja security definer (default, bukan security_invoker) supaya bisa
-- menghitung baris milik user lain tanpa meloloskan RLS tabel menu_ratings.
create view public.ringkasan_rating_menu as
select
  menu_id,
  round(avg(rating)::numeric, 2) as rata_rating,
  count(*)::bigint as jumlah_ulasan
from public.menu_ratings
group by menu_id;

-- ============================================================
-- 10. RLS: aktifkan + policy
-- ============================================================
alter table public.profiles enable row level security;
alter table public.mahasiswa enable row level security;
alter table public.ahli_gizi enable row level security;
alter table public.keahlian_ahli_gizi enable row level security;
alter table public.pengingat_gizi enable row level security;
alter table public.alergen enable row level security;
alter table public.user_alergi enable row level security;
alter table public.user_penyakit enable row level security;
alter table public.stan enable row level security;
alter table public.menus enable row level security;
alter table public.menu_alergen enable row level security;
alter table public.menu_opsi_pesan enable row level security;
alter table public.menu_ratings enable row level security;
alter table public.food_diary enable row level security;
alter table public.jadwal_ahli_gizi enable row level security;
alter table public.reservasi enable row level security;
alter table public.resume_konsultasi enable row level security;
alter table public.notifikasi enable row level security;
alter table public.artikel enable row level security;
alter table public.artikel_menu enable row level security;
alter table public.ebook enable row level security;
alter table public.promo enable row level security;
alter table public.klaim_ebook enable row level security;

-- profiles
create policy profiles_select on public.profiles for select to authenticated
  using (
    id = auth.uid()
    or role = 'ahli_gizi'
    or public.pasien_saya(id)
    or public.peran_saya() = 'admin'
  );
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid() or public.peran_saya() = 'admin')
  with check (id = auth.uid() or public.peran_saya() = 'admin');
create policy profiles_insert on public.profiles for insert to authenticated
  with check (public.peran_saya() = 'admin');
create policy profiles_delete on public.profiles for delete to authenticated
  using (public.peran_saya() = 'admin');

-- mahasiswa
create policy mahasiswa_select on public.mahasiswa for select to authenticated
  using (
    id = auth.uid()
    or public.pasien_saya(id)
    or public.peran_saya() = 'admin'
  );
create policy mahasiswa_insert on public.mahasiswa for insert to authenticated
  with check (id = auth.uid() or public.peran_saya() = 'admin');
create policy mahasiswa_update on public.mahasiswa for update to authenticated
  using (id = auth.uid() or public.peran_saya() = 'admin')
  with check (id = auth.uid() or public.peran_saya() = 'admin');
create policy mahasiswa_delete on public.mahasiswa for delete to authenticated
  using (public.peran_saya() = 'admin');

-- ahli_gizi
create policy ahli_gizi_select on public.ahli_gizi for select to authenticated
  using (true);
create policy ahli_gizi_update on public.ahli_gizi for update to authenticated
  using (id = auth.uid() or public.peran_saya() = 'admin')
  with check (id = auth.uid() or public.peran_saya() = 'admin');
create policy ahli_gizi_insert on public.ahli_gizi for insert to authenticated
  with check (public.peran_saya() = 'admin');
create policy ahli_gizi_delete on public.ahli_gizi for delete to authenticated
  using (public.peran_saya() = 'admin');

-- keahlian_ahli_gizi
create policy keahlian_select on public.keahlian_ahli_gizi for select to authenticated
  using (true);
create policy keahlian_write on public.keahlian_ahli_gizi for all to authenticated
  using (ahli_gizi_id = auth.uid() or public.peran_saya() = 'admin')
  with check (ahli_gizi_id = auth.uid() or public.peran_saya() = 'admin');

-- pengingat_gizi
create policy pengingat_all on public.pengingat_gizi for all to authenticated
  using (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin')
  with check (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin');

-- alergen
create policy alergen_select on public.alergen for select to authenticated
  using (true);
create policy alergen_write on public.alergen for all to authenticated
  using (public.peran_saya() = 'admin')
  with check (public.peran_saya() = 'admin');

-- user_alergi
create policy user_alergi_select on public.user_alergi for select to authenticated
  using (
    mahasiswa_id = auth.uid()
    or public.pasien_saya(mahasiswa_id)
    or public.peran_saya() = 'admin'
  );
create policy user_alergi_write on public.user_alergi for all to authenticated
  using (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin')
  with check (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin');

-- user_penyakit
create policy user_penyakit_select on public.user_penyakit for select to authenticated
  using (
    mahasiswa_id = auth.uid()
    or public.pasien_saya(mahasiswa_id)
    or public.peran_saya() = 'admin'
  );
create policy user_penyakit_write on public.user_penyakit for all to authenticated
  using (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin')
  with check (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin');

-- stan
create policy stan_select on public.stan for select to authenticated
  using (true);
create policy stan_write on public.stan for all to authenticated
  using (public.peran_saya() in ('admin','ahli_gizi'))
  with check (public.peran_saya() in ('admin','ahli_gizi'));

-- menus
create policy menus_select on public.menus for select to authenticated
  using (is_active or public.peran_saya() in ('admin','ahli_gizi'));
create policy menus_write on public.menus for all to authenticated
  using (public.peran_saya() in ('admin','ahli_gizi'))
  with check (public.peran_saya() in ('admin','ahli_gizi'));

-- menu_alergen
create policy menu_alergen_select on public.menu_alergen for select to authenticated
  using (true);
create policy menu_alergen_write on public.menu_alergen for all to authenticated
  using (public.peran_saya() in ('admin','ahli_gizi'))
  with check (public.peran_saya() in ('admin','ahli_gizi'));

-- menu_opsi_pesan
create policy menu_opsi_select on public.menu_opsi_pesan for select to authenticated
  using (true);
create policy menu_opsi_write on public.menu_opsi_pesan for all to authenticated
  using (public.peran_saya() in ('admin','ahli_gizi'))
  with check (public.peran_saya() in ('admin','ahli_gizi'));

-- menu_ratings
create policy menu_ratings_select on public.menu_ratings for select to authenticated
  using (mahasiswa_id = auth.uid() or public.peran_saya() in ('admin','ahli_gizi'));
create policy menu_ratings_insert on public.menu_ratings for insert to authenticated
  with check (mahasiswa_id = auth.uid());
create policy menu_ratings_update on public.menu_ratings for update to authenticated
  using (mahasiswa_id = auth.uid())
  with check (mahasiswa_id = auth.uid());
create policy menu_ratings_delete on public.menu_ratings for delete to authenticated
  using (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin');

-- food_diary
create policy food_diary_select on public.food_diary for select to authenticated
  using (
    mahasiswa_id = auth.uid()
    or public.pasien_saya(mahasiswa_id)
    or public.peran_saya() = 'admin'
  );
create policy food_diary_insert on public.food_diary for insert to authenticated
  with check (mahasiswa_id = auth.uid());
create policy food_diary_update on public.food_diary for update to authenticated
  using (
    mahasiswa_id = auth.uid() and created_at > now() - interval '7 days'
    or public.peran_saya() = 'admin'
  )
  with check (
    mahasiswa_id = auth.uid() and created_at > now() - interval '7 days'
    or public.peran_saya() = 'admin'
  );
create policy food_diary_delete on public.food_diary for delete to authenticated
  using (
    mahasiswa_id = auth.uid() and created_at > now() - interval '7 days'
    or public.peran_saya() = 'admin'
  );

-- jadwal_ahli_gizi
create policy jadwal_select on public.jadwal_ahli_gizi for select to authenticated
  using (is_aktif or ahli_gizi_id = auth.uid() or public.peran_saya() = 'admin');
create policy jadwal_write on public.jadwal_ahli_gizi for all to authenticated
  using (ahli_gizi_id = auth.uid() or public.peran_saya() = 'admin')
  with check (ahli_gizi_id = auth.uid() or public.peran_saya() = 'admin');

-- reservasi
create policy reservasi_select on public.reservasi for select to authenticated
  using (
    mahasiswa_id = auth.uid()
    or public.jadwal_milik(jadwal_id, auth.uid())
    or public.peran_saya() = 'admin'
  );
create policy reservasi_insert on public.reservasi for insert to authenticated
  with check (mahasiswa_id = auth.uid() and status = 'menunggu');
create policy reservasi_update on public.reservasi for update to authenticated
  using (
    mahasiswa_id = auth.uid()
    or public.jadwal_milik(jadwal_id, auth.uid())
    or public.peran_saya() = 'admin'
  )
  with check (
    mahasiswa_id = auth.uid()
    or public.jadwal_milik(jadwal_id, auth.uid())
    or public.peran_saya() = 'admin'
  );
create policy reservasi_delete on public.reservasi for delete to authenticated
  using (public.peran_saya() = 'admin');

-- resume_konsultasi
create policy resume_select on public.resume_konsultasi for select to authenticated
  using (
    (status = 'terbit' and public.reservasi_mahasiswa(reservasi_id) = auth.uid())
    or public.reservasi_ahli(reservasi_id) = auth.uid()
    or public.peran_saya() = 'admin'
  );
create policy resume_write on public.resume_konsultasi for all to authenticated
  using (public.reservasi_ahli(reservasi_id) = auth.uid() or public.peran_saya() = 'admin')
  with check (public.reservasi_ahli(reservasi_id) = auth.uid() or public.peran_saya() = 'admin');

-- notifikasi
create policy notifikasi_select on public.notifikasi for select to authenticated
  using (user_id = auth.uid() or public.peran_saya() = 'admin');
create policy notifikasi_update on public.notifikasi for update to authenticated
  using (user_id = auth.uid() or public.peran_saya() = 'admin')
  with check (user_id = auth.uid() or public.peran_saya() = 'admin');

-- artikel
create policy artikel_select on public.artikel for select to authenticated
  using (is_active or public.peran_saya() in ('admin','ahli_gizi'));
create policy artikel_write on public.artikel for all to authenticated
  using (public.peran_saya() = 'admin')
  with check (public.peran_saya() = 'admin');

-- artikel_menu
create policy artikel_menu_select on public.artikel_menu for select to authenticated
  using (true);
create policy artikel_menu_write on public.artikel_menu for all to authenticated
  using (public.peran_saya() = 'admin')
  with check (public.peran_saya() = 'admin');

-- ebook
create policy ebook_select on public.ebook for select to authenticated
  using (true);
create policy ebook_write on public.ebook for all to authenticated
  using (public.peran_saya() = 'admin')
  with check (public.peran_saya() = 'admin');

-- promo
create policy promo_select on public.promo for select to authenticated
  using (is_active or public.peran_saya() = 'admin');
create policy promo_write on public.promo for all to authenticated
  using (public.peran_saya() = 'admin')
  with check (public.peran_saya() = 'admin');

-- klaim_ebook
create policy klaim_select on public.klaim_ebook for select to authenticated
  using (mahasiswa_id = auth.uid() or public.peran_saya() = 'admin');
create policy klaim_insert on public.klaim_ebook for insert to authenticated
  with check (mahasiswa_id = auth.uid() and status = 'menunggu');
create policy klaim_update on public.klaim_ebook for update to authenticated
  using (public.peran_saya() = 'admin')
  with check (public.peran_saya() = 'admin');

-- ============================================================
-- 11. Hak akses (grants). RLS tetap penjaga utama.
-- ============================================================
grant usage on schema public to anon, authenticated, service_role;
grant all on all tables in schema public to anon, authenticated, service_role;
grant all on all sequences in schema public to anon, authenticated, service_role;
grant execute on all functions in schema public to anon, authenticated, service_role;

-- View security-definer hanya untuk yang login
revoke all on public.jadwal_dengan_status from anon;
revoke all on public.ulasan_menu from anon;
revoke all on public.ringkasan_harian from anon;
revoke all on public.ringkasan_rating_menu from anon;
grant select on public.jadwal_dengan_status to authenticated;
grant select on public.ulasan_menu to authenticated;
grant select on public.ringkasan_harian to authenticated;
grant select on public.ringkasan_rating_menu to authenticated;
