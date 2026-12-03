-- Schema đã được áp dụng cho Supabase project "Diamond Project".
-- File này để lưu lại / chạy lại trên project khác (SQL Editor).

create table public.leave_members (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.leave_admins (
  email text primary key
);

create table public.leave_requests (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.leave_members(id) on delete cascade,
  start_date date not null,
  end_date date not null,
  note text,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  source text not null default 'request' check (source in ('request','admin')),
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  constraint leave_range_ok check (end_date >= start_date and end_date - start_date <= 30),
  constraint leave_note_len check (note is null or char_length(note) <= 300)
);
create index leave_requests_dates_idx on public.leave_requests (start_date, end_date);
create index leave_requests_member_idx on public.leave_requests (member_id);

create or replace function public.leave_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.leave_admins
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;
revoke all on function public.leave_is_admin() from public;
grant execute on function public.leave_is_admin() to anon, authenticated;

alter table public.leave_members enable row level security;
alter table public.leave_admins enable row level security;
alter table public.leave_requests enable row level security;

create policy members_read on public.leave_members for select to anon, authenticated using (true);
create policy members_admin_ins on public.leave_members for insert to authenticated with check (public.leave_is_admin());
create policy members_admin_upd on public.leave_members for update to authenticated using (public.leave_is_admin()) with check (public.leave_is_admin());
create policy members_admin_del on public.leave_members for delete to authenticated using (public.leave_is_admin());

create policy admins_read on public.leave_admins for select to authenticated using (public.leave_is_admin());

create policy requests_read_approved on public.leave_requests for select to anon, authenticated using (status = 'approved' or public.leave_is_admin());
create policy requests_submit on public.leave_requests for insert to anon, authenticated
  with check (status = 'pending' and source = 'request' and decided_at is null);
create policy requests_admin_ins on public.leave_requests for insert to authenticated with check (public.leave_is_admin());
create policy requests_admin_upd on public.leave_requests for update to authenticated using (public.leave_is_admin()) with check (public.leave_is_admin());
create policy requests_admin_del on public.leave_requests for delete to authenticated using (public.leave_is_admin());

grant select, insert on public.leave_members, public.leave_requests to anon;
grant select, insert, update, delete on public.leave_members, public.leave_requests to authenticated;
grant select on public.leave_admins to authenticated;

-- THÊM ADMIN (thay email bằng email của admin, đã tạo ở Authentication > Users):
-- insert into public.leave_admins (email) values ('admin@congty.com');

-- ===== Cập nhật 03/12/2026: chọn từng ngày, không tính thứ 7 / chủ nhật =====
alter table public.leave_requests add column dates date[];
-- (chạy backfill nếu đã có dữ liệu cũ)
update public.leave_requests r
set dates = coalesce((
  select array_agg(d::date order by d)
  from generate_series(r.start_date, r.end_date, interval '1 day') d
  where extract(isodow from d) < 6
), array[r.start_date]);
alter table public.leave_requests alter column dates set not null;
alter table public.leave_requests drop constraint leave_range_ok;

create or replace function public.leave_dates_valid(d date[], s date, e date)
returns boolean
language sql
immutable
set search_path = public
as $$
  select cardinality(d) between 1 and 62
    and e - s <= 92
    and s = (select min(x) from unnest(d) x)
    and e = (select max(x) from unnest(d) x)
    and not exists (select 1 from unnest(d) x where extract(isodow from x) in (6, 7))
    and (select count(distinct x) from unnest(d) x) = cardinality(d);
$$;

alter table public.leave_requests
  add constraint leave_dates_ok check (public.leave_dates_valid(dates, start_date, end_date));
