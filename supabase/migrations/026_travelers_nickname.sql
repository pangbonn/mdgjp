-- Migration 026: Add nickname to travelers table
ALTER TABLE travelers ADD COLUMN IF NOT EXISTS nickname TEXT;
