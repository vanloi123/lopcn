-- =====================================================================
--  SỔ CHỦ NHIỆM — cơ sở dữ liệu Supabase
--  Cách dùng: Supabase Dashboard → SQL Editor → New query → dán toàn bộ
--  file này → Run. Chạy lại nhiều lần vẫn an toàn.
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------
-- 1. Bảng
-- ---------------------------------------------------------------------
-- Giáo viên quản trị (có thể có nhiều giáo viên).
create table if not exists public.teachers (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- Toàn bộ dữ liệu lớp, mỗi dòng là một "tài liệu":
--   col = loại dữ liệu (students, tasks, attendance, funds, ...)
--   id  = mã tài liệu, data = nội dung JSON.
create table if not exists public.docs (
  col        text not null,
  id         text not null,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid default auth.uid(),
  primary key (col, id)
);
create index if not exists docs_students_uid on public.docs ((data->>'uid')) where col = 'students';
create index if not exists docs_rooms_leader on public.docs ((data->>'leader')) where col = 'rooms';

create or replace function public.docs_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  new.updated_by := auth.uid();
  return new;
end $$;
drop trigger if exists docs_touch on public.docs;
create trigger docs_touch before insert or update on public.docs
  for each row execute function public.docs_touch();

-- ---------------------------------------------------------------------
-- 2. Hàm kiểm tra quyền
-- ---------------------------------------------------------------------
create or replace function public.is_teacher() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.teachers where user_id = auth.uid());
$$;

-- Mã học sinh (sid) mà tài khoản đang đăng nhập đã được giáo viên xác nhận.
create or replace function public.my_sid() returns text
language sql stable security definer set search_path = public as $$
  select id from public.docs
   where col = 'students' and data->>'uid' = auth.uid()::text
   limit 1;
$$;

create or replace function public.my_role() returns text
language sql stable security definer set search_path = public as $$
  select lower(coalesce(data->>'role', '')) from public.docs
   where col = 'students' and data->>'uid' = auth.uid()::text
   limit 1;
$$;

create or replace function public.is_member() returns boolean
language sql stable security definer set search_path = public as $$
  select public.my_sid() is not null;
$$;

create or replace function public.is_leader() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(public.my_role() ~ '(lớp trưởng|lớp phó|bí thư)', false);
$$;

create or replace function public.leads_room(room_id text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.docs
                  where col = 'rooms' and id = room_id
                    and data->>'leader' = public.my_sid());
$$;

-- Ai được ghi (thêm/sửa) tài liệu nào.
create or replace function public.can_write(c text, rec jsonb, rid text) returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  if public.is_teacher() then return true; end if;
  if c = 'links' then return rid = auth.uid()::text; end if;      -- học sinh chọn tên của mình
  if not public.is_member() then return false; end if;           -- chưa được xác nhận: chỉ đọc danh sách
  if c in ('config', 'students', 'rooms', 'private') then return false; end if;
  if c in ('attendance', 'points') then return public.is_leader(); end if;
  if c = 'funds' then return coalesce(public.my_role() ~ 'thủ quỹ', false); end if;
  if c = 'dorm' then return public.leads_room(rec->>'room'); end if;
  if c = 'roomchecks' then
    return public.is_leader() or exists (select 1 from public.docs
      where col = 'rooms' and data->>'leader' = public.my_sid());
  end if;
  if c = 'tasks' then return coalesce(rec->>'status', '') <> 'approved'; end if;  -- chỉ GV được duyệt
  if c = 'messages' then return coalesce((rec->>'pin')::boolean, false) = false; end if;
  return false;
end $$;

-- Ai được xóa.
create or replace function public.can_delete(c text, rec jsonb, rid text) returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  if public.is_teacher() then return true; end if;
  if c = 'links' then return rid = auth.uid()::text; end if;
  if not public.is_member() then return false; end if;
  if c in ('messages', 'config', 'students', 'rooms', 'private') then return false; end if;
  if c = 'tasks' then return public.is_leader() and coalesce(rec->>'status', '') <> 'approved'; end if;
  return public.can_write(c, rec, rid);
end $$;

-- ---------------------------------------------------------------------
-- 3. Bảo mật theo dòng (RLS)
-- ---------------------------------------------------------------------
alter table public.teachers enable row level security;
alter table public.docs     enable row level security;

drop policy if exists teachers_self on public.teachers;
create policy teachers_self on public.teachers
  for select to authenticated using (user_id = auth.uid());

drop policy if exists docs_read   on public.docs;
drop policy if exists docs_insert on public.docs;
drop policy if exists docs_update on public.docs;
drop policy if exists docs_delete on public.docs;

-- Đọc: ai đăng nhập cũng thấy danh sách tên, tên lớp và ai đã chọn tên nào
-- (để chọn tên). Dữ liệu lớp chỉ GV và học sinh đã xác nhận thấy.
-- Thông tin riêng (private) chỉ GV thấy.
create policy docs_read on public.docs for select to authenticated using (
  case
    when col = 'private' then public.is_teacher()
    when col in ('students', 'config', 'links') then true
    else public.is_teacher() or public.is_member()
  end
);
create policy docs_insert on public.docs for insert to authenticated
  with check (public.can_write(col, data, id));
create policy docs_update on public.docs for update to authenticated
  using (public.can_write(col, data, id))
  with check (public.can_write(col, data, id));
create policy docs_delete on public.docs for delete to authenticated
  using (public.can_delete(col, data, id));

-- ---------------------------------------------------------------------
-- 4. Hàm cho giáo viên
-- ---------------------------------------------------------------------
-- Có giáo viên nào chưa? (để hiện nút "Nhận quyền giáo viên" lần đầu)
create or replace function public.teacher_exists() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.teachers);
$$;

-- Người đầu tiên bấm "Nhận quyền giáo viên" khi lớp chưa có giáo viên.
create or replace function public.claim_teacher() returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return false; end if;
  lock table public.teachers in exclusive mode;
  if exists (select 1 from public.teachers) then return false; end if;
  insert into public.teachers (user_id) values (auth.uid());
  return true;
end $$;

-- Giáo viên đặt lại mật khẩu cho học sinh quên mật khẩu.
create or replace function public.reset_password(target uuid, new_password text) returns void
language plpgsql security definer set search_path = public, extensions, auth as $$
begin
  if not public.is_teacher() then raise exception 'Chỉ giáo viên được đặt lại mật khẩu'; end if;
  if length(coalesce(new_password, '')) < 6 then raise exception 'Mật khẩu phải có ít nhất 6 ký tự'; end if;
  if exists (select 1 from public.teachers where user_id = target) then
    raise exception 'Không đặt lại mật khẩu của giáo viên tại đây';
  end if;
  if not exists (select 1 from public.docs
                  where (col = 'students' and data->>'uid' = target::text)
                     or (col = 'links' and id = target::text)) then
    raise exception 'Tài khoản này không thuộc lớp';
  end if;
  update auth.users
     set encrypted_password = extensions.crypt(new_password, extensions.gen_salt('bf')),
         updated_at = now()
   where id = target;
end $$;

revoke all on function public.claim_teacher()                from public, anon;
revoke all on function public.reset_password(uuid, text)       from public, anon;
revoke all on function public.teacher_exists()                 from public, anon;
grant execute on function public.claim_teacher()               to authenticated;
grant execute on function public.reset_password(uuid, text)    to authenticated;
grant execute on function public.teacher_exists()              to authenticated;

-- ---------------------------------------------------------------------
-- 5. Cập nhật trực tiếp (realtime)
-- ---------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_publication_tables
                  where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'docs') then
    alter publication supabase_realtime add table public.docs;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 6. Kho ảnh minh chứng
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('minhchung', 'minhchung', true, 10485760, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists minhchung_upload on storage.objects;
drop policy if exists minhchung_delete on storage.objects;
create policy minhchung_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'minhchung' and (public.is_teacher() or public.is_member()));
create policy minhchung_delete on storage.objects for delete to authenticated
  using (bucket_id = 'minhchung' and public.is_teacher());

-- ---------------------------------------------------------------------
-- 7. (Tùy chọn) Thêm giáo viên thứ hai — bỏ dấu -- ở dòng dưới, sửa email:
-- insert into public.teachers (user_id) select id from auth.users where email = 'email-giao-vien@gmail.com' on conflict do nothing;
-- =====================================================================
