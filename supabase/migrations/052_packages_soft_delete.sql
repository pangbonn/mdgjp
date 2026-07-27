-- Migration 052: Soft delete for packages
-- Adds deleted_at column to packages table for soft delete functionality

ALTER TABLE packages ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ DEFAULT NULL;

CREATE INDEX IF NOT EXISTS idx_packages_deleted_at ON packages (deleted_at) WHERE deleted_at IS NULL;
