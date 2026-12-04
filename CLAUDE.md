# 할일 보드 (영업사원용 업무 앱)

㈜리얼라이너 국내영업팀 업무 앱. 빌드 도구 없이 순수 HTML/CSS/JS로 만든 PWA이고, GitHub Pages로 배포한다.

- 배포 주소: https://bkimmmmm-kor.github.io/todo-kanban/
- 서버: Supabase (주소와 공개 키는 app.js 위쪽에 있음)
- 메뉴: 왼쪽 서랍(☰). 업무(할일 칸반/달력 · 영업일지(일지 / 재방리스트 / 영업지도) · 협업일지 · 실험트랙 · 알림톡 내역 · 월별 매출 목표(마스터만)) · 치과(현황판 / 미납·미수 / 진단 승인율 / 거래명세서(공사 중)) · 세일즈가이드(패키지 계산기 / 날짜계산기 / 자주쓰는멘트) · 보고(주간보고 PPT, 주간 엑셀은 마스터만)
- 진단 승인율(v36): 영업채널(사내 서버 Clinic dashboard) views/dx_page.py + dx_followup.py(board.py 진단 단계 재사용) + dx_notes.py(상태·비고, data/dx_notes.db SQLite). 할일보드는 치과 탭 'dx'에서 사내 서버 /dx 를 여는 버튼만 있음 (환자 정보는 Supabase에 안 올림). 상태·비고는 st.data_editor를 쓰지 말 것(칸에 바로 치면 한글 첫 글자가 영문으로 들어감) → 줄마다 selectbox + text_input 폼(2026-11-24)
- 달력 연차·행사(v38, schema_v13 `cal_events`): 영업부 공용. 연차 = 누구나 자기 것(연차/오전반차/오후반차, 달력에 '이름M 연차' 빨강, 이름은 서버 트리거가 프로필에서 채움), 행사 = 마스터만(세미나·학회·박람회, 진한 바탕 + 라임 줄). 날짜 고른 뒤 '연차'/'행사' 버튼 → 서버에 바로 저장(오프라인 저장 없음). 남의 연차는 마스터만 고침
- 디자인(v36 unslop): 이모지 대신 index.html 맨 위 lucide 선 아이콘 심볼(<svg class="i"><use href="#i-이름"/></svg>, JS는 iconEl·tagEl(text, cls, icon)), 녹회색 중립 + 라임 강조(v37: 글자 --accent #4d7c0f, 바탕 --accent-fill #a3e635 + 진한 글자). 급한 것(지남·D-day 빨강, D-1 호박, 감도 상·중)은 꽉 찬 색, Pretendard, 굵기 600까지. 새 화면도 이 규칙을 따를 것
- 공지 강도(v37): 공지 작성 시 약/중/강 → board 표 notice 행의 data.level(1~3, SQL 없음). 약=작은 NEW 점, 중=라임 테두리+NEW 배지, 강=진한 카드+무지개로 바뀌는 NEW(psy 애니메이션)
- 주간보고 자동 저장(v35): 미니PC 작업 스케줄러 'Realigner Weekly Report'가 매주 일요일 23:59에 `auto/weekly_download.ps1` 실행 → 전용 크롬 프로필(`%LOCALAPPDATA%\RealignerWeekly`, 마스터 로그인 유지)로 앱을 `#auto-weekly`로 열면 app.js `runAutoWeekly`가 주간보고 PPT + 주간 엑셀(오늘 또는 그 전 일요일로 끝나는 주)을 `Desktop\Realigner_sales\weekend sales report`에 받음. 결과는 그 폴더 `자동다운로드_기록.txt`. v39부터 마스터 전체 백업(할일보드_전체백업_날짜.xlsx)도 같이 받아 `Clinic dashboard\할일보드백업`으로 옮김. 마지막 백업 시각은 서버 board 'backup' 줄(data.at)에 남아 어느 기기든 '30일 경과' 알림이 같이 꺼짐. 로그인이 풀리면 `auto/setup_weekly.ps1` 다시 실행(다운로드 폴더 설정 + 작업 등록 + 로그인 창)
- 영업지도(v30부터 보류·공사 중, app.js MAP_READY=false): `map/capital.json`(수도권 시·구 경계 + 동 이름 사전, vuski/admdongkor 행정동 2026-10을 시·구로 합쳐 만든 것). 일지 지역 → 직접 고른 연결(`region_map`, 공용) → 시·구 이름 → 동 이름 순으로 찾음. 색: 마지막 방문 3개월 안 파랑 / 3개월+ 초록 / 6개월+ 노랑 / 12개월+·없음 빨강
- 월별 매출(sales_monthly)은 사내 미니PC `Clinic dashboard/sales_sync.py`가 30분마다 월 합계만 올림(마스터만 읽기). 목표는 sales_targets(마스터가 앱에서 수정)
- 실험트랙 종료 보고서(v39, schema_v14 `tracks.report`): 기간이 끝난 트랙 카드에 '보고서 작성' → 유형(신규전환/판매독려/기타+이름)별 양식 `REPORT_TYPES`, 치과별 내용은 clinics[].report {source, promo, note}, 자동 요약 `trackReportSummary`(신규전환: 진단 0건 치과는 '추후 거래 희망 예상'). 마스터는 '종료 보고서 PPT'로 모든 사람의 끝난 트랙을 한 파일로. 새 유형은 REPORT_TYPES + 요약 문장만 추가
- 실험트랙: 1인 1~2개가 보통(제한 없음). 치과 줄을 누르면 특이사항 기록 시트(clinics[].notes = [{date, text, at}]), 위 '✏️ 수정'으로 치과 수정. PPT 트랙 장 표 아래에 치과별 최근 특이사항
- 주간보고 PPT: 마스터 = 월별 매출 → 영업사원별 실험트랙 → 영업사원별 주간보고 / 영업사원 = 본인 실험트랙 → 본인 주간보고 (세로 A4)

## 치과 메뉴 (영업채널)
- 마스터가 승인 화면에서 '영업채널'을 켠 사람(profiles.sales_access)만 쓴다. 담당자 코드(profiles.emp_ids)는 사내 서버의 '담당자 연결' 화면에서 마스터가 연결한다.
- 현황판·미납·미수: 회사 DB를 보는 사내 서버(회사 미니PC, `OFFICE_URL`)를 새 탭으로 연다. 로그인 토큰을 `?t=` 로 넘김. 사내 와이파이에서만 열린다. 서버 코드는 `Desktop\Realigner_sales\Clinic dashboard`. app.py는 로그인 화면보다 st.navigation(페이지 등록)을 먼저 하고 토큰은 그 뒤에 지움 → /dx 등 주소 유지, 'Page not found' 방지. 첫 화면(/)은 숨은 페이지가 /board로 넘김
- 알림톡: 미니PC가 30분마다 최근 7일 발송 기록을 `alim_log` 표에 올리고(전용 계정 alim-sync@realigner.co.kr), 앱은 그 표를 읽는다. 서버 규칙(RLS)이 본인 담당 치과 행만 내려준다. 전화번호·문자 내용은 올리지 않는다.

## 사용자
- 사용자는 영업팀장이고 개발자가 아니다. 한국어로, 쉬운 말로, 단계별로 설명한다.
- SQL은 Supabase SQL Editor에서 사용자가 직접 실행한다. 실행할 SQL은 클립보드에 복사해서 준다 (`Get-Content 파일 | Set-Clipboard`).
- 이 앱은 집 PC와 회사 미니PC 두 곳에서 개발한다. 작업 시작 전에 `git pull`, 끝나면 commit 후 push.

## 파일
- `index.html` 화면 구조 · `style.css` 디자인 · `app.js` 앱 로직 전체
- `calc.js` 수가 계산 규칙 (`realignerQuote`)
- `sw.js` 서비스 워커 (오프라인 캐시)
- `supabase/schema*.sql` 서버 표 정의 (v1부터 순서대로 적용됨)

## 배포 규칙 (꼭 지킬 것)
1. 수정할 때마다 버전을 올린다. 세 곳을 같은 숫자로 바꾼다.
   - `index.html`의 `?v=N` (style.css, calc.js, app.js)
   - `index.html`의 "앱 버전 N"
   - `sw.js`의 `VERSION = 'vN'`
2. 서버에 새 칸(열)이 필요하면 순서를 지킨다: 새 `supabase/schemaN.sql` 작성 → 사용자가 SQL 실행 → 서버에 칸이 생겼는지 확인 → push.
   순서가 바뀌면 동기화가 오프라인으로 멈춘다.
3. push하면 GitHub Pages에 1~2분 뒤 반영된다. 사용자는 폰에서 "앱 버전 N"으로 확인한다.

## 대외비
- **수가 금액은 절대 저장소에 넣지 않는다** (공개 저장소). 금액은 서버의 price_table에만 있고, 앱은 로그인한 뒤 받아온다.
- 금액 입력용 SQL은 저장소 밖(`어플개발\수가표_입력.sql`)에만 둔다.

## 주요 동작
- 할일: 할 일 → 완료 두 칸 (v23에 '진행 중' 없앰, 예전 카드는 할 일로 옮겨짐). 날짜는 꼭 넣어야 함(기본 오늘). 칸반/달력 전환, 달력은 날짜 칸 아래에 그날 할 일을 적은 순서대로 표시하고 완료는 가로줄 (아카이브된 완료도 표시).
  - 달력 순서 끌기(v40, schema_v15 `tasks.cal_order`): 그날 목록 카드 오른쪽 손잡이(점 6개)로만 끎(탭=완료·길게 누르기=메뉴와 안 부딪히게). 정렬 `calKey = calOrder ?? createdAt`, 놓은 카드 하나만 앞뒤 중간값으로 저장. taskToRow는 calOrder가 있을 때만 cal_order를 보냄
  - 연차·행사 켜기/끄기(v40): 달력 위 [연차][행사] 버튼, 기기별 기억(localStorage 'cal-show'). 끄면 칸 칩과 아래 일정 목록 둘 다 숨김. 그 종류를 새로 적으면 자동으로 켜짐
- 가입하면 마스터가 승인해야 쓸 수 있다 (profiles.status, 서버 RLS의 is_approved()). 마스터 계정은 app.js의 MASTER_EMAILS와 SQL의 is_master()에 있다.
- 계산기: 등급(Family/Gold/Platinum) + 상·하악 stage → 패키지와 청구액. 프로모션 할인 자동 반영.
- 날짜계산기: 진단은 접수 후 4영업일에 업로드, 제작은 4영업일에 출고하고 택배로 1~2일 뒤 도착(토요일 배송 포함). 당일/익일 카운팅을 고를 수 있다 (11시 전이면 당일이 기본).
  - **공휴일 목록(app.js의 HOLIDAYS)은 해마다 다음 해 날짜를 추가해야 한다.** 토요일과 겹친 공휴일도 적는다.

## 테스트
- 앱 폴더에 `_test.html`을 임시로 만든다. index.html에서 supabase 스크립트를 빼고 테스트용 스크립트를 넣은 뒤 헤드리스 크롬으로 연다 (`--screenshot`, `--dump-dom`, `--virtual-time-budget`).
- 테스트가 끝나면 `_test.html`을 반드시 지운다 (올리지 않음).
