-- 할일 보드 v14 (앱 v39): 백업 기록 + 실험트랙 종료 보고서. 여러 번 실행해도 안전.

-- 1) 마지막 전체 백업 시각을 서버에 기록 (어느 기기에서 백업해도 '30일 경과' 알림이 같이 꺼지게)
--    board 표에 kind = 'backup' 한 줄: data = {at: 백업 시각, by: 백업한 사람}. 쓰기는 기존 규칙대로 마스터만
alter table public.board drop constraint if exists board_kind_check;
alter table public.board add constraint board_kind_check check (kind in ('notice', 'promo', 'backup'));

-- 2) 실험트랙 종료 보고서: {type: 신규전환/판매독려/기타, typeName: 기타일 때 이름, comment: 총평, at: 저장 시각}
--    치과별 내용은 기존 clinics 칸 안 (clinics[].report)
alter table public.tracks add column if not exists report jsonb;
