-- Migration 049: Soft delete for tours
-- Adds deleted_at column to tours table for soft delete functionality

ALTER TABLE tours ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ DEFAULT NULL;

-- Index for filtering non-deleted records
CREATE INDEX IF NOT EXISTS idx_tours_deleted_at ON tours (deleted_at) WHERE deleted_at IS NULL;
