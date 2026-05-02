-- ============================================================
-- Migration 044: Staff Schedule (ตารางงาน Staff)
-- ============================================================

-- ── staff_shifts: กะงานของ staff แต่ละวัน ──────────────────
CREATE TABLE IF NOT EXISTS staff_shifts (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  staff_id    UUID        NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  shift_date  DATE        NOT NULL,
  shift_type  TEXT        NOT NULL DEFAULT 'off'
                          CHECK (shift_type IN ('morning','afternoon','evening','fullday','off','leave')),
  start_time  TIME,       -- override เวลาเริ่ม (ถ้า null ใช้ default ของ shift_type)
  end_time    TIME,       -- override เวลาสิ้นสุด
  notes       TEXT,
  created_by  UUID        REFERENCES profiles(id),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),

  UNIQUE (staff_id, shift_date)   -- 1 staff ต่อ 1 วันมีได้ 1 กะ
);

-- Indexes
CREATE INDEX idx_staff_shifts_staff_id   ON staff_shifts(staff_id);
CREATE INDEX idx_staff_shifts_shift_date ON staff_shifts(shift_date);

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION update_staff_shifts_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_staff_shifts_updated_at
  BEFORE UPDATE ON staff_shifts
  FOR EACH ROW EXECUTE FUNCTION update_staff_shifts_updated_at();

-- ── RLS ──────────────────────────────────────────────────────
ALTER TABLE staff_shifts ENABLE ROW LEVEL SECURITY;

-- Staff อ่านตารางงานของตัวเองได้
CREATE POLICY "staff_shifts_select_own"
  ON staff_shifts FOR SELECT
  USING (
    staff_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM user_roles ur
      JOIN role_permissions rp ON rp.role_id = ur.role_id
      JOIN permissions p       ON p.id = rp.permission_id
      WHERE ur.user_id = auth.uid()
        AND p.code = 'admin.manage_staff'
    )
  );

-- เฉพาะ admin.manage_staff เท่านั้นที่แก้ไขได้
CREATE POLICY "staff_shifts_insert_admin"
  ON staff_shifts FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM user_roles ur
      JOIN role_permissions rp ON rp.role_id = ur.role_id
      JOIN permissions p       ON p.id = rp.permission_id
      WHERE ur.user_id = auth.uid()
        AND p.code = 'admin.manage_staff'
    )
  );

CREATE POLICY "staff_shifts_update_admin"
  ON staff_shifts FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM user_roles ur
      JOIN role_permissions rp ON rp.role_id = ur.role_id
      JOIN permissions p       ON p.id = rp.permission_id
      WHERE ur.user_id = auth.uid()
        AND p.code = 'admin.manage_staff'
    )
  );

CREATE POLICY "staff_shifts_delete_admin"
  ON staff_shifts FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM user_roles ur
      JOIN role_permissions rp ON rp.role_id = ur.role_id
      JOIN permissions p       ON p.id = rp.permission_id
      WHERE ur.user_id = auth.uid()
        AND p.code = 'admin.manage_staff'
    )
  );
