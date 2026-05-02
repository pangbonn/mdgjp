-- Migration 027: เพิ่ม fields ที่จำเป็นสำหรับ customer profile (booking autofill)
ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS date_of_birth         DATE,
  ADD COLUMN IF NOT EXISTS gender                TEXT CHECK (gender IN ('male','female','other')),
  ADD COLUMN IF NOT EXISTS nationality           TEXT NOT NULL DEFAULT 'ไทย',
  ADD COLUMN IF NOT EXISTS doc_type              TEXT NOT NULL DEFAULT 'id_card' CHECK (doc_type IN ('id_card','passport')),
  ADD COLUMN IF NOT EXISTS id_card_number        TEXT,
  ADD COLUMN IF NOT EXISTS passport_number       TEXT,
  ADD COLUMN IF NOT EXISTS passport_expiry       DATE,
  ADD COLUMN IF NOT EXISTS food_preference       TEXT NOT NULL DEFAULT 'none'
                             CHECK (food_preference IN ('none','vegetarian','vegan','halal','allergy','other')),
  ADD COLUMN IF NOT EXISTS food_allergy_detail   TEXT,
  ADD COLUMN IF NOT EXISTS emergency_name        TEXT,
  ADD COLUMN IF NOT EXISTS emergency_phone       TEXT,
  ADD COLUMN IF NOT EXISTS emergency_relation    TEXT;
