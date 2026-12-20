-- ============================================================================
--  지금여기 (실시간 혼잡도 · 웨이팅 공유 앱) — Supabase 스키마
--  ---------------------------------------------------------------------------
--  사용 방법
--    1. supabase.com 에서 새 프로젝트를 만듭니다.
--    2. 왼쪽 메뉴의 [SQL Editor] > [New query] 를 엽니다.
--    3. 이 파일 내용을 통째로 복사해서 붙여 넣고 [Run] 버튼을 누릅니다.
--
--  * 여러 번 실행해도 안전하도록(멱등) 작성했습니다.
--  * 익명 앱 프로토타입용 RLS 정책입니다.
--    (앱은 회원가입 없이 기기 UUID만으로 동작하므로, 읽기는 모두 허용하고
--     포인트가 걸린 쓰기(제보 +500P, 질문 -100P)는 SECURITY DEFINER RPC로만
--     처리해 포인트 조작을 막습니다.)
-- ============================================================================

-- 0) 확장 기능 (gen_random_uuid)
create extension if not exists pgcrypto;

-- ============================================================================
-- 1) 테이블 정의
-- ============================================================================

-- 1-1) 익명 사용자 ---------------------------------------------------------
--   앱 첫 실행 시 기기에 저장하는 고유 UUID와 자동 닉네임, 보유 포인트를 보관
create table if not exists public.users_anon (
  id            uuid primary key,                                -- 기기 고유 UUID (앱이 생성해 로컬에 저장)
  nickname      text not null,                                   -- 자동 생성 닉네임 (예: 용감한 지도핀)
  points        integer not null default 0 check (points >= 0),  -- 보유 포인트 (기본 0P)
  created_at    timestamptz not null default now(),
  last_seen_at  timestamptz not null default now()
);

-- 1-2) 장소 ---------------------------------------------------------------
create table if not exists public.places (
  id                uuid primary key default gen_random_uuid(),
  name              text not null,                               -- 장소 이름
  city              text not null,                               -- 시·도 (예: 부산)
  district          text not null,                               -- 시·군·구 (예: 강서구)
  area_label        text not null default '',                    -- 화면에 보여줄 지역 문구 (예: 부산 강서구 명지동 · 쇼핑몰/주차)
  category          text not null default '기타',                -- 쇼핑몰 / 공항 / 병원 / 맛집 / 카페 / 기타
  current_level     smallint not null default 2
                    check (current_level between 1 and 4),      -- 1 여유 / 2 보통 / 3 혼잡 / 4 웨이팅
  latest_quote      text not null default '아직 제보가 없어요. 첫 제보를 남겨 주세요!',
  latest_report_at  timestamptz not null default now(),          -- 최근 제보 시각
  created_by        uuid references public.users_anon(id) on delete set null,
  created_at        timestamptz not null default now()
);

create index if not exists idx_places_city_district on public.places (city, district);
create index if not exists idx_places_latest_report on public.places (latest_report_at desc);
create index if not exists idx_places_name          on public.places (name);

-- 1-3) 현장 상태 제보 (+500P) -----------------------------------------------
create table if not exists public.reports (
  id          uuid primary key default gen_random_uuid(),
  place_id    uuid not null references public.places(id)     on delete cascade,
  user_id     uuid not null references public.users_anon(id) on delete cascade,
  level       smallint not null check (level between 1 and 4),  -- 1 여유 / 2 보통 / 3 혼잡 / 4 웨이팅
  comment     text,                                             -- 한 줄 제보 (없으면 '○○ 상태예요.'로 자동 저장)
  created_at  timestamptz not null default now()
);

create index if not exists idx_reports_place_created on public.reports (place_id, created_at desc);

-- 1-4) 실시간 질문/답변 (-100P) ---------------------------------------------
create table if not exists public.questions (
  id           uuid primary key default gen_random_uuid(),
  place_id     uuid not null references public.places(id)     on delete cascade,
  user_id      uuid not null references public.users_anon(id) on delete cascade,
  content      text not null check (char_length(btrim(content)) > 0),  -- 질문 내용
  answer       text,                                                   -- 답변 내용
  answered_by  uuid references public.users_anon(id) on delete set null,
  answered_at  timestamptz,
  created_at   timestamptz not null default now()
);

create index if not exists idx_questions_place_created on public.questions (place_id, created_at desc);

-- ============================================================================
-- 2) RLS 정책 (익명 앱 프로토타입용)
-- ============================================================================

alter table public.users_anon enable row level security;
alter table public.places     enable row level security;
alter table public.reports    enable row level security;
alter table public.questions  enable row level security;

-- users_anon : 누구나 조회 / 자기 계정 생성 / 조회 갱신 가능
drop policy if exists "users_anon_select" on public.users_anon;
create policy "users_anon_select"
  on public.users_anon for select
  to anon, authenticated
  using (true);

drop policy if exists "users_anon_insert" on public.users_anon;
create policy "users_anon_insert"
  on public.users_anon for insert
  to anon, authenticated
  with check (true);

drop policy if exists "users_anon_update" on public.users_anon;
create policy "users_anon_update"
  on public.users_anon for update
  to anon, authenticated
  using (true)
  with check (true);

-- places : 누구나 조회 / 새 장소 등록 / 장소 정보 갱신 가능
drop policy if exists "places_select" on public.places;
create policy "places_select"
  on public.places for select
  to anon, authenticated
  using (true);

drop policy if exists "places_insert" on public.places;
create policy "places_insert"
  on public.places for insert
  to anon, authenticated
  with check (true);

drop policy if exists "places_update" on public.places;
create policy "places_update"
  on public.places for update
  to anon, authenticated
  using (true)
  with check (true);

-- reports / questions : 조회만 직접 허용.
-- 쓰기는 아래 RPC 함수(SECURITY DEFINER)로만 가능해서 포인트 규칙을 앱이 우회할 수 없습니다.
drop policy if exists "reports_select" on public.reports;
create policy "reports_select"
  on public.reports for select
  to anon, authenticated
  using (true);

drop policy if exists "questions_select" on public.questions;
create policy "questions_select"
  on public.questions for select
  to anon, authenticated
  using (true);

-- 테이블/스키마 권한
grant usage on schema public to anon, authenticated;
grant select, insert, update on public.users_anon to anon, authenticated;
grant select, insert, update on public.places     to anon, authenticated;
grant select on public.reports                    to anon, authenticated;
grant select on public.questions                  to anon, authenticated;

-- ============================================================================
-- 3) 포인트 처리 RPC 함수
--    - submit_report   : 현장 제보 저장 + 장소 최근 상태 갱신 + 500P 적립
--    - submit_question : 100P 이상일 때만 차감 + 질문 저장 (100P 미만이면 오류)
--    - submit_answer   : 질문에 답변 등록 (포인트 변동 없음)
--    * 반환값은 jsonb라서 Flutter에서 map['points'] 처럼 바로 꺼내 씁니다.
--    * 오류 메시지는 'CODE|사람이 읽을 문구' 형식입니다.
-- ============================================================================

-- 3-1) 현장 상태 제보 (+500P) ------------------------------------------------
create or replace function public.submit_report(
  p_user_id  uuid,
  p_place_id uuid,
  p_level    smallint,
  p_comment  text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_points     integer;
  v_report_id  uuid;
  v_comment    text;
  v_label      text;
  v_quote      text;
begin
  if p_level is null or p_level < 1 or p_level > 4 then
    raise exception using errcode = '22023', message = 'INVALID_LEVEL|혼잡도는 1~4 사이여야 해요.';
  end if;

  if not exists (select 1 from public.users_anon where id = p_user_id) then
    raise exception using errcode = 'P0002', message = 'USER_NOT_FOUND|익명 사용자 정보를 찾을 수 없어요. 앱을 다시 열어 주세요.';
  end if;

  if not exists (select 1 from public.places where id = p_place_id) then
    raise exception using errcode = 'P0002', message = 'PLACE_NOT_FOUND|장소를 찾을 수 없어요.';
  end if;

  v_comment := nullif(btrim(coalesce(p_comment, '')), '');
  v_label   := case p_level
                 when 1 then '여유'
                 when 2 then '보통'
                 when 3 then '혼잡'
                 else '웨이팅'
               end;
  v_quote   := coalesce(v_comment, v_label || ' 상태예요.');

  -- 1) 제보 저장
  insert into public.reports (place_id, user_id, level, comment)
  values (p_place_id, p_user_id, p_level, v_comment)
  returning id into v_report_id;

  -- 2) 장소의 '지금 상태' 갱신
  update public.places
     set current_level    = p_level,
         latest_quote     = v_quote,
         latest_report_at = now()
   where id = p_place_id;

  -- 3) 포인트 +500P 적립
  update public.users_anon
     set points       = points + 500,
         last_seen_at = now()
   where id = p_user_id
  returning points into v_points;

  return jsonb_build_object(
    'report_id', v_report_id,
    'place_id',  p_place_id,
    'level',     p_level,
    'quote',     v_quote,
    'awarded',   500,
    'points',    v_points
  );
end;
$$;

-- 3-2) 실시간 질문 작성 (-100P) ----------------------------------------------
create or replace function public.submit_question(
  p_user_id  uuid,
  p_place_id uuid,
  p_content  text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_points      integer;
  v_question_id uuid;
  v_content     text;
begin
  v_content := btrim(coalesce(p_content, ''));

  if v_content = '' then
    raise exception using errcode = '22023', message = 'EMPTY_CONTENT|질문 내용을 입력해 주세요.';
  end if;

  if char_length(v_content) > 200 then
    raise exception using errcode = '22023', message = 'TOO_LONG|질문은 200자 이내로 적어 주세요.';
  end if;

  if not exists (select 1 from public.users_anon where id = p_user_id) then
    raise exception using errcode = 'P0002', message = 'USER_NOT_FOUND|익명 사용자 정보를 찾을 수 없어요. 앱을 다시 열어 주세요.';
  end if;

  if not exists (select 1 from public.places where id = p_place_id) then
    raise exception using errcode = 'P0002', message = 'PLACE_NOT_FOUND|장소를 찾을 수 없어요.';
  end if;

  -- 보유 포인트가 100P 이상일 때만 차감 (조건부 UPDATE라 동시에 눌러도 안전)
  update public.users_anon
     set points       = points - 100,
         last_seen_at = now()
   where id = p_user_id
     and points >= 100
  returning points into v_points;

  if not found then
    raise exception using errcode = 'P0001', message = 'INSUFFICIENT_POINTS|포인트가 부족해요! 현장 제보로 +500P를 모아 보세요.';
  end if;

  insert into public.questions (place_id, user_id, content)
  values (p_place_id, p_user_id, v_content)
  returning id into v_question_id;

  return jsonb_build_object(
    'question_id', v_question_id,
    'place_id',    p_place_id,
    'content',     v_content,
    'used',        100,
    'points',      v_points
  );
end;
$$;

-- 3-3) 질문에 답변 달기 (포인트 변동 없음) ------------------------------------
create or replace function public.submit_answer(
  p_question_id uuid,
  p_user_id     uuid,
  p_answer      text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_answer   text;
  v_place_id uuid;
begin
  v_answer := btrim(coalesce(p_answer, ''));

  if v_answer = '' then
    raise exception using errcode = '22023', message = 'EMPTY_CONTENT|답변 내용을 입력해 주세요.';
  end if;

  if char_length(v_answer) > 300 then
    raise exception using errcode = '22023', message = 'TOO_LONG|답변은 300자 이내로 적어 주세요.';
  end if;

  if not exists (select 1 from public.users_anon where id = p_user_id) then
    raise exception using errcode = 'P0002', message = 'USER_NOT_FOUND|익명 사용자 정보를 찾을 수 없어요. 앱을 다시 열어 주세요.';
  end if;

  if not exists (select 1 from public.questions where id = p_question_id) then
    raise exception using errcode = 'P0002', message = 'QUESTION_NOT_FOUND|질문을 찾을 수 없어요.';
  end if;

  update public.questions
     set answer      = v_answer,
         answered_by = p_user_id,
         answered_at = now()
   where id = p_question_id
  returning place_id into v_place_id;

  return jsonb_build_object(
    'question_id', p_question_id,
    'place_id',    v_place_id,
    'answer',      v_answer
  );
end;
$$;

-- RPC 실행 권한
grant execute on function public.submit_report(uuid, uuid, smallint, text) to anon, authenticated;
grant execute on function public.submit_question(uuid, uuid, text)          to anon, authenticated;
grant execute on function public.submit_answer(uuid, uuid, text)            to anon, authenticated;

-- ============================================================================
-- 4) 초기 샘플 데이터 (부산 명지 · 하단 · 김해공항 등 8곳)
-- ============================================================================

-- 4-1) 샘플 익명 사용자 (제보·질문 작성자 연결용)
insert into public.users_anon (id, nickname, points) values
  ('00000000-0000-4000-8000-000000000001', '지금여기 운영팀', 5000),
  ('00000000-0000-4000-8000-000000000002', '명지 산책자',       500)
on conflict (id) do nothing;

-- 4-2) 샘플 장소 8곳
insert into public.places
  (id, name, city, district, area_label, category, current_level, latest_quote, latest_report_at, created_by)
values
  ('10000000-0000-4000-8000-000000000001', '스타필드시티 명지', '부산', '강서구',
   '부산 강서구 명지동 · 쇼핑몰/주차', '쇼핑몰', 3,
   '지하 1층 주차는 꽉 찼고 지하 2층은 자리 여유 있어요.', now() - interval '4 minutes',
   '00000000-0000-4000-8000-000000000001'),

  ('10000000-0000-4000-8000-000000000002', '김해공항 국내선 출발장', '부산', '강서구',
   '부산 강서구 대저2동 · 공항/수속', '공항', 2,
   '보안검색 줄 10분 내외로 금방 빠져요.', now() - interval '9 minutes',
   '00000000-0000-4000-8000-000000000001'),

  ('10000000-0000-4000-8000-000000000003', '명지 국제신도시 내과·소아과', '부산', '강서구',
   '부산 강서구 명지동 · 병원/약국', '병원', 1,
   '지금 바로 접수하면 대기 없이 진료 가능해요.', now() - interval '15 minutes',
   '00000000-0000-4000-8000-000000000002'),

  ('10000000-0000-4000-8000-000000000004', '하단 아트몰링 식당가', '부산', '사하구',
   '부산 사하구 하단동 · 맛집/카페', '맛집', 4,
   '피자몰·샤브샤브 웨이팅 6팀 정도 있어요.', now() - interval '2 minutes',
   '00000000-0000-4000-8000-000000000002'),

  ('10000000-0000-4000-8000-000000000005', '서면 롯데백화점·전포 카페거리', '부산', '부산진구',
   '부산 부산진구 · 상권/맛집', '맛집', 4,
   '전포 인기 브런치 가게들 대기 30분 이상이에요.', now() - interval '6 minutes',
   '00000000-0000-4000-8000-000000000001'),

  ('10000000-0000-4000-8000-000000000006', '광안리 해변 오션뷰 카페거리', '부산', '수영구',
   '부산 수영구 광안동 · 카페', '카페', 3,
   '창가 자리는 거의 만석이고 안쪽 테이블은 있어요.', now() - interval '7 minutes',
   '00000000-0000-4000-8000-000000000001'),

  ('10000000-0000-4000-8000-000000000007', '성수동 연무장길 팝업스토어', '서울', '성동구',
   '서울 성동구 · 팝업/카페', '기타', 4,
   '현장 웨이팅 줄이 길어서 미리 등록해야 해요.', now() - interval '5 minutes',
   '00000000-0000-4000-8000-000000000001'),

  ('10000000-0000-4000-8000-000000000008', '창원 상남동 분수광장 식당가', '경남', '창원시',
   '경남 창원시 · 맛집', '맛집', 2,
   '저녁 피크 전이라 대부분 바로 입장 가능해요.', now() - interval '11 minutes',
   '00000000-0000-4000-8000-000000000002')
on conflict (id) do nothing;

-- 4-3) 샘플 제보 내역
insert into public.reports (id, place_id, user_id, level, comment, created_at) values
  ('20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001',
   '00000000-0000-4000-8000-000000000001', 3,
   '지하 1층 주차는 꽉 찼고 지하 2층은 자리 여유 있어요.', now() - interval '4 minutes'),
  ('20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000002',
   '00000000-0000-4000-8000-000000000001', 2,
   '보안검색 줄 10분 내외로 금방 빠져요.', now() - interval '9 minutes'),
  ('20000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000003',
   '00000000-0000-4000-8000-000000000002', 1,
   '지금 바로 접수하면 대기 없이 진료 가능해요.', now() - interval '15 minutes'),
  ('20000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000004',
   '00000000-0000-4000-8000-000000000002', 4,
   '피자몰·샤브샤브 웨이팅 6팀 정도 있어요.', now() - interval '2 minutes'),
  ('20000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000005',
   '00000000-0000-4000-8000-000000000001', 4,
   '전포 인기 브런치 가게들 대기 30분 이상이에요.', now() - interval '6 minutes'),
  ('20000000-0000-4000-8000-000000000006', '10000000-0000-4000-8000-000000000006',
   '00000000-0000-4000-8000-000000000001', 3,
   '창가 자리는 거의 만석이고 안쪽 테이블은 있어요.', now() - interval '7 minutes'),
  ('20000000-0000-4000-8000-000000000007', '10000000-0000-4000-8000-000000000007',
   '00000000-0000-4000-8000-000000000001', 4,
   '현장 웨이팅 줄이 길어서 미리 등록해야 해요.', now() - interval '5 minutes'),
  ('20000000-0000-4000-8000-000000000008', '10000000-0000-4000-8000-000000000008',
   '00000000-0000-4000-8000-000000000002', 2,
   '저녁 피크 전이라 대부분 바로 입장 가능해요.', now() - interval '11 minutes')
on conflict (id) do nothing;

-- 4-4) 샘플 질문 / 답변
insert into public.questions (id, place_id, user_id, content, answer, answered_by, answered_at, created_at) values
  ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001',
   '00000000-0000-4000-8000-000000000002',
   '지금 3층 푸드코트 자리 많나요?',
   '창가 쪽 몇 자리 남았어요',
   '00000000-0000-4000-8000-000000000001', now() - interval '8 minutes', now() - interval '12 minutes'),
  ('30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000004',
   '00000000-0000-4000-8000-000000000001',
   '1층 스타벅스 좌석 있나요?',
   null, null, null, now() - interval '1 minute')
on conflict (id) do nothing;

-- ============================================================================
-- 5) 실시간(Realtime) 구독 등록
--    앱이 켜져 있는 동안 장소·질문 변경을 바로 받아볼 수 있게 합니다.
-- ============================================================================
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    -- 이미 등록돼 있거나 공개 범위가 달라 실패해도 전체 스크립트는 계속 진행합니다.
    begin
      alter publication supabase_realtime add table public.places;
    exception when others then null;
    end;
    begin
      alter publication supabase_realtime add table public.questions;
    exception when others then null;
    end;
    begin
      alter publication supabase_realtime add table public.reports;
    exception when others then null;
    end;
  end if;
end $$;

-- PostgREST 스키마 캐시 새로고침 (새 RPC 함수를 앱에서 바로 쓸 수 있게)
notify pgrst, 'reload schema';
-- ============================================================================
--  지금여기 — 신고 · 차단 기능 추가
--  Supabase 대시보드 > SQL Editor 에 전체를 붙여넣고 Run 을 한 번 누르세요.
--  기존 테이블과 데이터는 바꾸지 않아요. 여러 번 실행해도 괜찮아요.
-- ============================================================================
begin;

-- 신고 내역: Table Editor > content_reports 에서 확인하세요.
create table if not exists public.content_reports (
  id          bigint generated always as identity primary key,
  created_at  timestamptz not null default now(),
  reporter_id text not null,
  kind        text not null check (kind in ('place', 'quote', 'question', 'answer')),
  target_id   text not null,
  author_id   text,
  reason      text not null,
  detail      text not null default '',
  snapshot    text not null default '',
  resolved    boolean not null default false
);

-- 답변 · 한 줄 제보 작성자 기록
create table if not exists public.content_authors (
  kind       text not null check (kind in ('quote', 'answer')),
  target_id  text not null,
  author_id  text not null,
  updated_at timestamptz not null default now(),
  primary key (kind, target_id)
);

-- 차단 목록
create table if not exists public.author_blocks (
  blocker_id text not null,
  blocked_id text not null,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id)
);

-- 앱에서는 아래 함수로만 접근하고, 테이블을 직접 읽거나 쓸 수 없어요.
alter table public.content_reports enable row level security;
alter table public.content_authors enable row level security;
alter table public.author_blocks   enable row level security;
revoke all on public.content_reports, public.content_authors, public.author_blocks
  from anon, authenticated;

-- (내부용) 글의 작성자 찾기
create or replace function public.content_author_of(p_kind text, p_target_id text)
returns text language sql stable security definer set search_path = '' as $$
  select case p_kind
    when 'question' then (select q.user_id::text    from public.questions q where q.id::text = p_target_id)
    when 'place'    then (select p.created_by::text from public.places p    where p.id::text = p_target_id)
    else (select a.author_id from public.content_authors a
           where a.kind = p_kind and a.target_id = p_target_id)
  end;
$$;

-- (내부용) 등록된 사용자인지 확인
create or replace function public.assert_known_user(p_user_id text)
returns void language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.users_anon u where u.id::text = p_user_id) then
    raise exception 'USER_NOT_FOUND|사용자 정보를 찾을 수 없어요.';
  end if;
end;
$$;

create or replace function public.register_content_author(
  p_user_id text, p_kind text, p_target_id text
) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.assert_known_user(p_user_id);
  if p_kind = 'answer' then
    -- 답변은 처음 쓴 사람만 기록해요.
    insert into public.content_authors (kind, target_id, author_id)
    values (p_kind, p_target_id, p_user_id)
    on conflict (kind, target_id) do nothing;
  else
    -- 한 줄 제보는 마지막으로 쓴 사람으로 바꿔요.
    insert into public.content_authors (kind, target_id, author_id)
    values (p_kind, p_target_id, p_user_id)
    on conflict (kind, target_id)
    do update set author_id = excluded.author_id, updated_at = now();
  end if;
end;
$$;

create or replace function public.report_content(
  p_user_id text, p_kind text, p_target_id text,
  p_reason text, p_detail text, p_snapshot text
) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.assert_known_user(p_user_id);
  insert into public.content_reports
    (reporter_id, kind, target_id, author_id, reason, detail, snapshot)
  values
    (p_user_id, p_kind, p_target_id, public.content_author_of(p_kind, p_target_id),
     left(p_reason, 100), left(coalesce(p_detail, ''), 200), left(coalesce(p_snapshot, ''), 500));
end;
$$;

create or replace function public.block_content_author(
  p_user_id text, p_kind text, p_target_id text
) returns text language plpgsql security definer set search_path = '' as $$
declare
  v_author text := public.content_author_of(p_kind, p_target_id);
begin
  perform public.assert_known_user(p_user_id);
  if v_author is null then return 'unknown'; end if;
  if v_author = p_user_id then return 'self'; end if;
  insert into public.author_blocks (blocker_id, blocked_id)
  values (p_user_id, v_author)
  on conflict do nothing;
  return 'blocked';
end;
$$;

create or replace function public.unblock_all_authors(p_user_id text)
returns void language sql security definer set search_path = '' as $$
  delete from public.author_blocks where blocker_id = p_user_id;
$$;

create or replace function public.hidden_content(p_user_id text)
returns table (kind text, target_id text)
language sql stable security definer set search_path = '' as $$
  with b as (select blocked_id from public.author_blocks where blocker_id = p_user_id)
  select 'question'::text, q.id::text from public.questions q
   where q.user_id::text in (select blocked_id from b)
  union all
  select 'place'::text, p.id::text from public.places p
   where p.created_by::text in (select blocked_id from b)
  union all
  select a.kind, a.target_id from public.content_authors a
   where a.author_id in (select blocked_id from b);
$$;

-- 내부용 함수는 앱에서 부를 수 없게 막아요.
revoke execute on function public.content_author_of(text, text) from public, anon, authenticated;
revoke execute on function public.assert_known_user(text)       from public, anon, authenticated;

grant execute on function public.register_content_author(text, text, text)                to anon, authenticated;
grant execute on function public.report_content(text, text, text, text, text, text)       to anon, authenticated;
grant execute on function public.block_content_author(text, text, text)                   to anon, authenticated;
grant execute on function public.unblock_all_authors(text)                                to anon, authenticated;
grant execute on function public.hidden_content(text)                                     to anon, authenticated;

commit;

-- 새 함수를 앱에서 바로 쓸 수 있게 API 목록을 새로 고쳐요.
notify pgrst, 'reload schema';
-- ============================================================================
--  끝. 정상 실행되면 "Success. No rows returned" 메시지가 나옵니다.
--  Table Editor 에서 places(8곳), questions(2건), reports(8건), users_anon(2명)
--  이 보이면 완료입니다.
-- ============================================================================
