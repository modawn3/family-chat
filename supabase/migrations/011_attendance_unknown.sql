-- 업데이트 011: 출결에 「미확인」(unknown) 추가 — 외부 활동 등으로 출결을 확인하지 못한 날
-- SQL Editor 로 한 번만 실행하세요. (여러 번 실행해도 괜찮아요)
alter table public.class_attendance drop constraint if exists class_attendance_status_check;
alter table public.class_attendance add constraint class_attendance_status_check
  check (status in ('absent','late','early','result','unknown'));
