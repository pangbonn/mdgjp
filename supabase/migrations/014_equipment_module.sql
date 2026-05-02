-- ============================================================
-- Migration 014: Equipment Module
-- Tour Booking System
--
-- Tables:
--   equipments            — catalog อุปกรณ์ (master)
--   tour_equipments       — อุปกรณ์แนะนำต่อทัวร์ (FK ที่ 007 พูดถึง)
--   equipment_rentals     — การเช่าอุปกรณ์ต่อการจอง (handover + return)
--   equipment_maintenance — แจ้งซ่อมบำรุง
--
-- ลำดับ: รันหลัง 007_tours_packages.sql + 008_bookings.sql
-- ============================================================

-- ============================================================
-- 1. EQUIPMENTS (catalog อุปกรณ์)
-- ============================================================
CREATE TABLE IF NOT EXISTS equipments (
  id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  name_th         TEXT        NOT NULL,
  description     TEXT,
  category        TEXT        NOT NULL DEFAULT 'other'
                  CHECK (category IN (
                    'snorkel',    -- อุปกรณ์ดำน้ำตื้น
                    'dive',       -- อุปกรณ์ดำน้ำลึก
                    'outdoor',    -- อุปกรณ์กลางแจ้ง
                    'safety',     -- อุปกรณ์ความปลอดภัย
                    'camping',    -- อุปกรณ์แค้มปิ้ง
                    'photo',      -- อุปกรณ์ถ่ายภาพ
                    'transport',  -- อุปกรณ์ขนส่ง
                    'other'       -- อื่นๆ
                  )),
  sku             TEXT        UNIQUE,          -- รหัสอุปกรณ์ภายใน
  image_url       TEXT,
  stock_total     INT         NOT NULL DEFAULT 0 CHECK (stock_total >= 0),
  stock_available INT         NOT NULL DEFAULT 0,
  deposit_amount  NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (deposit_amount >= 0),
  daily_rate      NUMERIC(10,2) DEFAULT 0 CHECK (daily_rate >= 0),  -- ค่าเช่า/วัน
  is_active       BOOLEAN     NOT NULL DEFAULT true,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT chk_equipment_stock CHECK (stock_available <= stock_total)
);

CREATE INDEX IF NOT EXISTS idx_equipments_category  ON equipments(category);
CREATE INDEX IF NOT EXISTS idx_equipments_is_active ON equipments(is_active);

CREATE OR REPLACE TRIGGER equipments_updated_at
  BEFORE UPDATE ON equipments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 2. TOUR_EQUIPMENTS (อุปกรณ์แนะนำต่อทัวร์ — FK จาก 007)
-- ============================================================
CREATE TABLE IF NOT EXISTS tour_equipments (
  tour_id      UUID    NOT NULL REFERENCES tours(id)       ON DELETE CASCADE,
  equipment_id UUID    NOT NULL REFERENCES equipments(id)  ON DELETE CASCADE,
  is_required  BOOLEAN NOT NULL DEFAULT false,
  sort_order   INT     NOT NULL DEFAULT 0,
  PRIMARY KEY (tour_id, equipment_id)
);

CREATE INDEX IF NOT EXISTS idx_tour_equipments_tour_id ON tour_equipments(tour_id);

-- ============================================================
-- 3. EQUIPMENT_RENTALS (การเช่าอุปกรณ์ต่อการจอง)
-- ============================================================
CREATE TABLE IF NOT EXISTS equipment_rentals (
  id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id      UUID        NOT NULL REFERENCES bookings(id)    ON DELETE RESTRICT,
  equipment_id    UUID        NOT NULL REFERENCES equipments(id)  ON DELETE RESTRICT,
  quantity        INT         NOT NULL DEFAULT 1 CHECK (quantity > 0),
  deposit_amount  NUMERIC(10,2) NOT NULL DEFAULT 0,  -- มัดจำรวม (quantity × deposit/unit)

  -- ── สถานะ ─────────────────────────────────────────────────
  status          TEXT        NOT NULL DEFAULT 'pending'
                  CHECK (status IN (
                    'pending',      -- รอส่งมอบ
                    'handed_over',  -- ส่งมอบแล้ว รอรับคืน
                    'returned',     -- รับคืนแล้ว (สภาพดี)
                    'damaged',      -- รับคืนแล้ว (เสียหาย)
                    'lost'          -- สูญหาย
                  )),

  -- ── ส่งมอบ (Handover) ─────────────────────────────────────
  handed_over_at  TIMESTAMPTZ,
  handed_over_by  UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  handover_photos JSONB       NOT NULL DEFAULT '[]',
  handover_notes  TEXT,

  -- ── รับคืน (Return + Inspection) ──────────────────────────
  returned_at     TIMESTAMPTZ,
  returned_by     UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  return_condition TEXT        CHECK (return_condition IN ('good','damaged','lost')),
  return_photos   JSONB       NOT NULL DEFAULT '[]',
  return_notes    TEXT,
  deduct_amount   NUMERIC(10,2) NOT NULL DEFAULT 0, -- หักมัดจำ (กรณีเสียหาย)

  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

  UNIQUE (booking_id, equipment_id)  -- 1 รายการ/การจอง/อุปกรณ์
);

CREATE INDEX IF NOT EXISTS idx_equipment_rentals_booking_id   ON equipment_rentals(booking_id);
CREATE INDEX IF NOT EXISTS idx_equipment_rentals_equipment_id ON equipment_rentals(equipment_id);
CREATE INDEX IF NOT EXISTS idx_equipment_rentals_status       ON equipment_rentals(status);

CREATE OR REPLACE TRIGGER equipment_rentals_updated_at
  BEFORE UPDATE ON equipment_rentals
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Trigger: ปรับ stock_available เมื่อสถานะ rental เปลี่ยน
CREATE OR REPLACE FUNCTION handle_rental_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- ส่งมอบ: ลด stock_available
  IF NEW.status = 'handed_over' AND OLD.status = 'pending' THEN
    UPDATE equipments
    SET stock_available = stock_available - NEW.quantity
    WHERE id = NEW.equipment_id;
  END IF;

  -- รับคืน (ทุก condition): คืน stock_available
  IF NEW.status IN ('returned','damaged','lost')
     AND OLD.status = 'handed_over' THEN
    UPDATE equipments
    SET stock_available = stock_available + NEW.quantity
    WHERE id = NEW.equipment_id;
  END IF;

  -- ยกเลิก rental ที่ pending → ไม่กระทบ stock
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER equipment_rentals_stock
  AFTER UPDATE OF status ON equipment_rentals
  FOR EACH ROW EXECUTE FUNCTION handle_rental_status_change();

-- ============================================================
-- 4. EQUIPMENT_MAINTENANCE (แจ้งซ่อมบำรุง)
-- ============================================================
CREATE TABLE IF NOT EXISTS equipment_maintenance (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  equipment_id UUID        NOT NULL REFERENCES equipments(id) ON DELETE RESTRICT,
  title        TEXT        NOT NULL,
  description  TEXT,
  status       TEXT        NOT NULL DEFAULT 'pending'
               CHECK (status IN ('pending','in_progress','resolved')),
  photo_urls   JSONB       NOT NULL DEFAULT '[]',
  reported_by  UUID        NOT NULL REFERENCES profiles(id)  ON DELETE RESTRICT,
  resolved_by  UUID        REFERENCES profiles(id)           ON DELETE SET NULL,
  resolved_at  TIMESTAMPTZ,
  resolution   TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_equipment_maintenance_equipment_id ON equipment_maintenance(equipment_id);
CREATE INDEX IF NOT EXISTS idx_equipment_maintenance_status       ON equipment_maintenance(status);

CREATE OR REPLACE TRIGGER equipment_maintenance_updated_at
  BEFORE UPDATE ON equipment_maintenance
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 5. ENABLE RLS
-- ============================================================
ALTER TABLE equipments            ENABLE ROW LEVEL SECURITY;
ALTER TABLE tour_equipments       ENABLE ROW LEVEL SECURITY;
ALTER TABLE equipment_rentals     ENABLE ROW LEVEL SECURITY;
ALTER TABLE equipment_maintenance ENABLE ROW LEVEL SECURITY;

-- ── RLS: equipments ───────────────────────────────────────────
-- ทุก staff อ่านได้, equipment.manage แก้ไขได้
CREATE POLICY "equipments_select" ON equipments
  FOR SELECT USING (is_active = true OR has_permission('equipment.read'));

CREATE POLICY "equipments_insert" ON equipments
  FOR INSERT WITH CHECK (has_permission('equipment.manage'));

CREATE POLICY "equipments_update" ON equipments
  FOR UPDATE
  USING     (has_permission('equipment.manage'))
  WITH CHECK(has_permission('equipment.manage'));

CREATE POLICY "equipments_delete" ON equipments
  FOR DELETE USING (has_permission('equipment.manage'));

-- ── RLS: tour_equipments ─────────────────────────────────────
CREATE POLICY "tour_equipments_select" ON tour_equipments
  FOR SELECT USING (true);  -- ทุกคนอ่านได้ (ใช้แสดงหน้า customer)

CREATE POLICY "tour_equipments_manage" ON tour_equipments
  FOR ALL USING (has_permission('content.manage_equip') OR has_permission('equipment.manage'));

-- ── RLS: equipment_rentals ────────────────────────────────────
CREATE POLICY "equipment_rentals_select" ON equipment_rentals
  FOR SELECT USING (
    has_permission('equipment.read')
    OR has_permission('equipment.handover')
    OR has_permission('equipment.inspect')
    OR booking_id IN (SELECT id FROM bookings WHERE user_id = auth.uid())
  );

-- Staff สร้างรายการเช่าให้ลูกค้าได้ (walk-in / sales)
CREATE POLICY "equipment_rentals_insert" ON equipment_rentals
  FOR INSERT WITH CHECK (
    has_permission('equipment.manage') OR has_permission('bookings.create')
  );

-- ส่งมอบ
CREATE POLICY "equipment_rentals_handover" ON equipment_rentals
  FOR UPDATE
  USING     (has_permission('equipment.handover') AND status = 'pending')
  WITH CHECK(has_permission('equipment.handover'));

-- รับคืน + ตรวจสภาพ
CREATE POLICY "equipment_rentals_inspect" ON equipment_rentals
  FOR UPDATE
  USING     (has_permission('equipment.inspect') AND status = 'handed_over')
  WITH CHECK(has_permission('equipment.inspect'));

-- Admin manage ทั้งหมด
CREATE POLICY "equipment_rentals_manage" ON equipment_rentals
  FOR ALL USING (has_permission('equipment.manage'));

-- ── RLS: equipment_maintenance ────────────────────────────────
CREATE POLICY "equipment_maintenance_select" ON equipment_maintenance
  FOR SELECT USING (has_permission('equipment.read') OR has_permission('equipment.maintenance'));

CREATE POLICY "equipment_maintenance_insert" ON equipment_maintenance
  FOR INSERT WITH CHECK (has_permission('equipment.maintenance'));

CREATE POLICY "equipment_maintenance_update" ON equipment_maintenance
  FOR UPDATE
  USING     (has_permission('equipment.manage') OR has_permission('equipment.maintenance'))
  WITH CHECK(has_permission('equipment.manage') OR has_permission('equipment.maintenance'));

-- ============================================================
-- 6. AUDIT TRIGGERS
-- ============================================================
CREATE OR REPLACE TRIGGER audit_equipments
  AFTER INSERT OR UPDATE OR DELETE ON equipments
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

CREATE OR REPLACE TRIGGER audit_equipment_rentals
  AFTER INSERT OR UPDATE OR DELETE ON equipment_rentals
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();

CREATE OR REPLACE TRIGGER audit_equipment_maintenance
  AFTER INSERT OR UPDATE OR DELETE ON equipment_maintenance
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
