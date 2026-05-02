-- ============================================================
-- Migration 010: Package Interests (Tentative Booking)
-- CMS Module — Tour Booking System
--
-- เพิ่ม:
--   1. packages.min_participants  — จำนวนขั้นต่ำเพื่อเปิดรอบ
--   2. packages.status: เพิ่ม 'tentative'
--   3. package_interests          — บันทึกคนแจ้งความสนใจ
--   4. trg_package_interest_threshold — auto-open เมื่อครบ
--
-- Logic:
--   Package status = 'tentative' + min_participants = 10
--   → ลูกค้าแจ้งความสนใจ → นับ → ครบ 10 → status = 'open' อัตโนมัติ
--   → หรือ staff กด "เปิดรอบนี้" ด้วยตนเอง
--
-- รันหลัง: 009_payments.sql
-- ============================================================

-- ============================================================
-- 1. เพิ่ม min_participants ใน packages
-- ============================================================
ALTER TABLE packages
  ADD COLUMN IF NOT EXISTS min_participants INT NOT NULL DEFAULT 0
  CHECK (min_participants >= 0);

-- ============================================================
-- 2. เพิ่ม 'tentative' ใน packages.status CHECK constraint
--    ค้นหาชื่อ constraint จาก catalog แล้ว drop + recreate
-- ============================================================
DO $$
DECLARE
  v_con TEXT;
BEGIN
  SELECT conname INTO v_con
  FROM pg_constraint
  WHERE conrelid = 'packages'::regclass
    AND contype   = 'c'
    AND pg_get_constraintdef(oid) LIKE '%status%'
  LIMIT 1;

  IF v_con IS NOT NULL THEN
    EXECUTE format('ALTER TABLE packages DROP CONSTRAINT %I', v_con);
  END IF;
END;
$$;

ALTER TABLE packages
  ADD CONSTRAINT packages_status_check
  CHECK (status IN ('tentative', 'open', 'full', 'closed', 'cancelled'));

-- ============================================================
-- 3. package_interests — รายชื่อคนแจ้งความสนใจ
-- ============================================================
CREATE TABLE IF NOT EXISTS package_interests (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id  UUID        NOT NULL REFERENCES packages(id) ON DELETE CASCADE,
  user_id     UUID        REFERENCES profiles(id) ON DELETE SET NULL,  -- ถ้าเป็น registered user
  name        TEXT        NOT NULL,
  phone       TEXT,
  email       TEXT,
  notes       TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_pkg_interests_package_id
  ON package_interests(package_id);

CREATE INDEX IF NOT EXISTS idx_pkg_interests_user_id
  ON package_interests(user_id)
  WHERE user_id IS NOT NULL;

-- ============================================================
-- 4. fn_check_package_interest_threshold()
--    Auto-open package เมื่อจำนวนคนสนใจ >= min_participants
-- ============================================================
CREATE OR REPLACE FUNCTION fn_check_package_interest_threshold()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_count  INT;
  v_min    INT;
  v_status TEXT;
BEGIN
  SELECT min_participants, status
    INTO v_min, v_status
    FROM packages
   WHERE id = NEW.package_id;

  -- เฉพาะ tentative + กำหนด min_participants ไว้
  IF v_status = 'tentative' AND v_min > 0 THEN
    SELECT COUNT(*)
      INTO v_count
      FROM package_interests
     WHERE package_id = NEW.package_id;

    IF v_count >= v_min THEN
      UPDATE packages
         SET status = 'open'
       WHERE id = NEW.package_id;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_package_interest_threshold
  AFTER INSERT ON package_interests
  FOR EACH ROW EXECUTE FUNCTION fn_check_package_interest_threshold();

-- ============================================================
-- 5. Audit trigger
-- ============================================================
CREATE OR REPLACE TRIGGER audit_package_interests
  AFTER INSERT OR DELETE ON package_interests
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

-- ============================================================
-- 6. Row Level Security
-- ============================================================
ALTER TABLE package_interests ENABLE ROW LEVEL SECURITY;

-- Staff ที่มี content.manage_packages → เห็นทั้งหมด
CREATE POLICY "pi_select_staff" ON package_interests
  FOR SELECT
  USING (has_permission('content.manage_packages'));

-- Registered user เห็นของตัวเอง
CREATE POLICY "pi_select_own" ON package_interests
  FOR SELECT
  USING (user_id = auth.uid());

-- INSERT ได้โดยไม่ต้อง login (walk-in, customer web)
-- ใน Staff Web → staff เป็นคนบันทึกให้ลูกค้า
CREATE POLICY "pi_insert" ON package_interests
  FOR INSERT WITH CHECK (true);

-- DELETE เฉพาะ staff
CREATE POLICY "pi_delete_staff" ON package_interests
  FOR DELETE
  USING (has_permission('content.manage_packages'));
