-- ============================================================
-- Migration 013: Guide Module
-- Tour Booking System
--
-- Tables:
--   trip_statuses   — สถานะการดำเนินทริป (แยกจาก packages.status)
--   trip_checkins   — การเช็คอินผู้เดินทาง
--   trip_incidents  — รายงานปัญหาระหว่างทริป
--   trip_gallery    — รูปภาพกิจกรรม
--
-- ลำดับ: รันหลัง 008_bookings.sql
-- ============================================================

-- ============================================================
-- 1. TRIP_STATUSES (สถานะการดำเนินงานทริป)
-- ============================================================
-- packages.status → ความจุที่นั่ง (open/full/closed/cancelled)
-- trip_statuses.status → สถานะการดำเนินทริปจริง (สำหรับไกด์)
CREATE TABLE IF NOT EXISTS trip_statuses (
  package_id    UUID        PRIMARY KEY REFERENCES packages(id) ON DELETE CASCADE,
  status        TEXT        NOT NULL DEFAULT 'scheduled'
                CHECK (status IN (
                  'scheduled',   -- รอออกเดินทาง
                  'departed',    -- ออกเดินทางแล้ว
                  'completed',   -- เสร็จสิ้น
                  'cancelled'    -- ยกเลิก (ต่างจาก packages.status='cancelled')
                )),
  departed_at   TIMESTAMPTZ,
  completed_at  TIMESTAMPTZ,
  notes         TEXT,
  updated_by    UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_trip_statuses_status ON trip_statuses(status);

-- ============================================================
-- 2. TRIP_CHECKINS (การเช็คอินผู้เดินทาง)
-- ============================================================
CREATE TABLE IF NOT EXISTS trip_checkins (
  id             UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id     UUID        NOT NULL REFERENCES packages(id)  ON DELETE CASCADE,
  booking_id     UUID        NOT NULL REFERENCES bookings(id)  ON DELETE CASCADE,
  traveler_id    UUID        NOT NULL REFERENCES travelers(id) ON DELETE CASCADE,
  checked_in_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  checked_in_by  UUID        NOT NULL REFERENCES profiles(id)  ON DELETE RESTRICT,
  notes          TEXT,

  UNIQUE (package_id, traveler_id)  -- เช็คอินได้ครั้งเดียวต่อทริป
);

CREATE INDEX IF NOT EXISTS idx_trip_checkins_package_id  ON trip_checkins(package_id);
CREATE INDEX IF NOT EXISTS idx_trip_checkins_booking_id  ON trip_checkins(booking_id);
CREATE INDEX IF NOT EXISTS idx_trip_checkins_traveler_id ON trip_checkins(traveler_id);

-- ============================================================
-- 3. TRIP_INCIDENTS (รายงานปัญหาระหว่างทริป)
-- ============================================================
CREATE TABLE IF NOT EXISTS trip_incidents (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id   UUID        NOT NULL REFERENCES packages(id) ON DELETE CASCADE,
  title        TEXT        NOT NULL,
  description  TEXT        NOT NULL,
  severity     TEXT        NOT NULL DEFAULT 'low'
               CHECK (severity IN ('low','medium','high','critical')),
  status       TEXT        NOT NULL DEFAULT 'open'
               CHECK (status IN ('open','in_progress','resolved')),
  photo_urls   JSONB       NOT NULL DEFAULT '[]',   -- ["url1","url2"]
  reported_by  UUID        NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  resolved_at  TIMESTAMPTZ,
  resolved_by  UUID        REFERENCES profiles(id) ON DELETE SET NULL,
  resolution   TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_trip_incidents_package_id ON trip_incidents(package_id);
CREATE INDEX IF NOT EXISTS idx_trip_incidents_severity   ON trip_incidents(severity);
CREATE INDEX IF NOT EXISTS idx_trip_incidents_status     ON trip_incidents(status);

CREATE OR REPLACE TRIGGER trip_incidents_updated_at
  BEFORE UPDATE ON trip_incidents
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 4. TRIP_GALLERY (รูปภาพกิจกรรม)
-- ============================================================
CREATE TABLE IF NOT EXISTS trip_gallery (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id   UUID        NOT NULL REFERENCES packages(id) ON DELETE CASCADE,
  photo_url    TEXT        NOT NULL,   -- Cloudinary URL
  caption      TEXT,
  uploaded_by  UUID        NOT NULL REFERENCES profiles(id) ON DELETE RESTRICT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_trip_gallery_package_id ON trip_gallery(package_id);

-- ============================================================
-- 5. ENABLE RLS
-- ============================================================
ALTER TABLE trip_statuses  ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_checkins  ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_gallery   ENABLE ROW LEVEL SECURITY;

-- ── RLS: trip_statuses ────────────────────────────────────────
-- Staff ที่มี trips.read เห็นทั้งหมด
-- Guide เห็นเฉพาะทริปที่ตัวเองได้รับมอบหมาย
CREATE POLICY "trip_statuses_select" ON trip_statuses
  FOR SELECT USING (
    has_permission('trips.read')
    OR package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

CREATE POLICY "trip_statuses_upsert" ON trip_statuses
  FOR INSERT WITH CHECK (
    has_permission('trips.update_status')
    OR package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

CREATE POLICY "trip_statuses_update" ON trip_statuses
  FOR UPDATE USING (
    has_permission('trips.update_status')
    OR package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

-- ── RLS: trip_checkins ─────────────────────────────────────────
CREATE POLICY "trip_checkins_select" ON trip_checkins
  FOR SELECT USING (
    has_permission('trips.read')
    OR package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

CREATE POLICY "trip_checkins_insert" ON trip_checkins
  FOR INSERT WITH CHECK (
    has_permission('trips.checkin')
    AND package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

-- ── RLS: trip_incidents ────────────────────────────────────────
-- Admin/Sales เห็นทั้งหมด, Guide เห็นเฉพาะทริปตัวเอง
CREATE POLICY "trip_incidents_select" ON trip_incidents
  FOR SELECT USING (
    has_permission('trips.read')
    OR package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

CREATE POLICY "trip_incidents_insert" ON trip_incidents
  FOR INSERT WITH CHECK (
    has_permission('trips.incident')
    AND package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

-- Admin resolve incidents
CREATE POLICY "trip_incidents_update" ON trip_incidents
  FOR UPDATE USING (has_permission('trips.read'))
  WITH CHECK (has_permission('trips.read'));

-- ── RLS: trip_gallery ──────────────────────────────────────────
CREATE POLICY "trip_gallery_select" ON trip_gallery
  FOR SELECT USING (
    has_permission('trips.read')
    OR package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

CREATE POLICY "trip_gallery_insert" ON trip_gallery
  FOR INSERT WITH CHECK (
    has_permission('trips.gallery')
    AND package_id IN (
      SELECT package_id FROM trip_vans WHERE guide_id = auth.uid()
    )
  );

CREATE POLICY "trip_gallery_delete" ON trip_gallery
  FOR DELETE USING (uploaded_by = auth.uid() OR has_permission('trips.read'));

-- ============================================================
-- 6. AUDIT TRIGGERS
-- ============================================================
CREATE OR REPLACE TRIGGER audit_trip_incidents
  AFTER INSERT OR UPDATE OR DELETE ON trip_incidents
  FOR EACH ROW EXECUTE FUNCTION log_audit_event();
