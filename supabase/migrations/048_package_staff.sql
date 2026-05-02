-- ============================================================
-- Migration 048: Package Staff Assignments
-- เชื่อม staff กับ package/trip ที่ต้องดูแล
-- ============================================================

CREATE TABLE IF NOT EXISTS public.package_staff (
  id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id  uuid        NOT NULL REFERENCES public.packages(id)  ON DELETE CASCADE,
  staff_id    uuid        NOT NULL REFERENCES public.profiles(id)  ON DELETE CASCADE,
  role        text        NOT NULL DEFAULT 'staff',
  notes       text,
  assigned_by uuid        REFERENCES public.profiles(id) ON DELETE SET NULL,
  assigned_at timestamptz NOT NULL DEFAULT now(),

  UNIQUE (package_id, staff_id)
);

CREATE INDEX IF NOT EXISTS idx_package_staff_package_id ON public.package_staff(package_id);
CREATE INDEX IF NOT EXISTS idx_package_staff_staff_id   ON public.package_staff(staff_id);

-- ── RLS ──────────────────────────────────────────────────────
ALTER TABLE public.package_staff ENABLE ROW LEVEL SECURITY;

-- admin.manage_staff อ่าน/เขียนได้ทุก record
CREATE POLICY "package_staff_admin" ON public.package_staff
  USING (
    EXISTS (
      SELECT 1 FROM public.user_roles ur
      JOIN public.role_permissions rp ON rp.role_id = ur.role_id
      JOIN public.permissions p       ON p.id = rp.permission_id
      WHERE ur.user_id = auth.uid()
        AND p.code = 'admin.manage_staff'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.user_roles ur
      JOIN public.role_permissions rp ON rp.role_id = ur.role_id
      JOIN public.permissions p       ON p.id = rp.permission_id
      WHERE ur.user_id = auth.uid()
        AND p.code = 'admin.manage_staff'
    )
  );

-- staff เห็นเฉพาะ assignment ของตัวเอง
CREATE POLICY "package_staff_own" ON public.package_staff
  FOR SELECT
  USING (staff_id = auth.uid());
