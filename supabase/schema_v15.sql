-- v40: 달력 그날 목록에서 끌어서 바꾼 할 일 순서
-- 비어 있으면(예전 할 일) 적은 시각 순서 그대로. Supabase SQL Editor에서 실행
alter table public.tasks add column if not exists cal_order double precision;
