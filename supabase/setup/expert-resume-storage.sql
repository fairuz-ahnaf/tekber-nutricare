-- Additive setup for schema 2.0. Run as database owner, not anon.
-- PDF public URLs follow the group's agreed delivery model.
-- Does not reset tables, seed patients, or change existing application policies.
begin;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('resume-konsultasi', 'resume-konsultasi', true, 5242880, array['application/pdf'])
on conflict (id) do nothing;

do $$ begin
  if not exists(select 1 from storage.buckets where id = 'resume-konsultasi' and public) then
    raise exception 'Bucket resume-konsultasi already exists as private. Review its configuration before proceeding.';
  end if;
end $$;

-- Fresh immutable object paths: <expert uuid>/<reservation id>/<unique filename>.pdf.
drop policy if exists expert_resume_upload on storage.objects;
create policy expert_resume_upload on storage.objects for insert to authenticated
with check (
  bucket_id = 'resume-konsultasi'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (
    select 1 from public.reservasi r
    join public.jadwal_ahli_gizi j on j.id = r.jadwal_id
    join public.profiles p on p.id = j.ahli_gizi_id
    where r.id::text = (storage.foldername(name))[2]
      and j.ahli_gizi_id = (select auth.uid()) and r.status = 'selesai'
      and p.role = 'ahli_gizi' and p.is_active
  )
);

drop policy if exists expert_resume_select on storage.objects;
create policy expert_resume_select on storage.objects for select to authenticated
using (bucket_id = 'resume-konsultasi' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists expert_resume_cleanup on storage.objects;
create policy expert_resume_cleanup on storage.objects for delete to authenticated
using (bucket_id = 'resume-konsultasi' and (storage.foldername(name))[1] = (select auth.uid())::text);
commit;

-- Read-only verification after setup:
select id, public, allowed_mime_types from storage.buckets where id = 'resume-konsultasi';
select policyname, cmd from pg_policies where schemaname = 'storage'
  and policyname in ('expert_resume_upload', 'expert_resume_select', 'expert_resume_cleanup');
