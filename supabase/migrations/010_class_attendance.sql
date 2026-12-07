-- 업데이트 010: 내 달력 「출결」 (학급 출결 확인)
-- 학생 명단과 출결 기록은 만든 사람(선생님) 본인만 보고 고칠 수 있어요. 가족 채팅·가족 달력에서는 안 보여요.
-- 학생 이름은 저장소(공개)에 넣지 않고 DB 에만 둡니다.
-- SQL Editor 로 한 번만 실행하세요. (여러 번 실행해도 괜찮아요)

-- 1) 학생 명단
create table if not exists public.class_students (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  num         smallint not null,             -- 번호
  name        text not null,
  active      boolean not null default true, -- 전학 등으로 빠지면 false (기록은 남김)
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists class_students_user on public.class_students (user_id, num);

-- 2) 출결 기록: 기록이 없는 날은 "출석"으로 봄
create table if not exists public.class_attendance (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  student_id  uuid not null references public.class_students(id) on delete cascade,
  date        date not null,
  status      text not null check (status in ('absent','late','early','result')),  -- 결석·지각·조퇴·결과
  kind        text check (kind in ('sick','unexcused','other','approved')),         -- 질병·미인정·기타·출석인정 (선택)
  reason      text,                                                                  -- 사유 메모
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (student_id, date)
);
create index if not exists class_attendance_user on public.class_attendance (user_id, date);

-- 3) 보안: 본인 것만. 출결 기록은 본인 명단의 학생에게만 쓸 수 있음
alter table public.class_students enable row level security;
alter table public.class_attendance enable row level security;
drop policy if exists "own students" on public.class_students;
create policy "own students" on public.class_students for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "own attendance" on public.class_attendance;
create policy "own attendance" on public.class_attendance for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and exists (
    select 1 from public.class_students s where s.id = student_id and s.user_id = (select auth.uid())));

-- 4) 권한 (2026-10-30 부터 새 표는 직접 줘야 함). 비로그인(anon)은 보안 규칙이 없어 0줄만 보임
revoke all on public.class_students, public.class_attendance from anon, authenticated;
grant select on public.class_students, public.class_attendance to anon;
grant select, insert, update, delete on public.class_students, public.class_attendance to authenticated;
grant select, insert, update, delete on public.class_students, public.class_attendance to service_role;
