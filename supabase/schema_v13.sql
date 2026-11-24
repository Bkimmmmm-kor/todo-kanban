-- 할일 보드 v13 (앱 v38): 달력의 연차 · 행사. 영업부 모두가 같이 봄. 여러 번 실행해도 안전.
-- 연차: 승인된 사람 누구나 자기 연차를 적고 고치고 지움 (달력에 '이름M 연차'로 보임)
-- 행사: 주말 세미나 · 학회 · 박람회 같은 연중 행사. 마스터만 적음
create table if not exists public.cal_events (
  id          text primary key,
  kind        text not null check (kind in ('leave', 'event')),
  start_date  date not null,
  end_date    date not null,
  title       text,                -- 연차: 연차 / 오전반차 / 오후반차, 행사: 행사 이름
  memo        text,                -- 행사 장소·메모 (선택)
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  author      text,                -- 적은 사람 이름 (서버가 프로필 이름으로 채움)
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  check (end_date >= start_date)
);
create index if not exists cal_events_end_idx on public.cal_events (end_date);
alter table public.cal_events enable row level security;

-- 이름은 서버가 프로필에서 채움 (다른 사람 이름으로 적지 못하게)
create or replace function public.cal_events_fill_author() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.author := coalesce((select nullif(trim(p.name), '') from public.profiles p where p.id = new.user_id), '이름 없음');
  return new;
end $$;

drop trigger if exists cal_events_fill_author on public.cal_events;
create trigger cal_events_fill_author before insert or update on public.cal_events
  for each row execute function public.cal_events_fill_author();
drop trigger if exists cal_events_set_updated_at on public.cal_events;
create trigger cal_events_set_updated_at before update on public.cal_events
  for each row execute function public.set_updated_at();

-- 읽기: 승인된 사람 모두 / 쓰기: 내 연차, 또는 마스터 (알림톡 동기화 계정은 제외)
drop policy if exists "cal_events select" on public.cal_events;
drop policy if exists "cal_events insert" on public.cal_events;
drop policy if exists "cal_events update" on public.cal_events;
drop policy if exists "cal_events delete" on public.cal_events;
create policy "cal_events select" on public.cal_events for select to authenticated
  using ((select public.is_approved()) and not (select public.is_sync()));
create policy "cal_events insert" on public.cal_events for insert to authenticated
  with check ((select public.is_approved()) and not (select public.is_sync())
    and ((kind = 'leave' and user_id = (select auth.uid())) or (select public.is_master())));
create policy "cal_events update" on public.cal_events for update to authenticated
  using ((select public.is_approved()) and not (select public.is_sync())
    and ((kind = 'leave' and user_id = (select auth.uid())) or (select public.is_master())))
  with check ((kind = 'leave' and user_id = (select auth.uid())) or (select public.is_master()));
create policy "cal_events delete" on public.cal_events for delete to authenticated
  using ((select public.is_approved()) and not (select public.is_sync())
    and ((kind = 'leave' and user_id = (select auth.uid())) or (select public.is_master())));

-- 실시간: 누가 연차·행사를 적으면 다른 사람 달력에도 바로 보임
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'cal_events'
  ) then
    alter publication supabase_realtime add table public.cal_events;
  end if;
end $$;
