-- 0004: every mutable table gets created_at / updated_at (FRD section 10); append-only tables get created_at only.
DO $$
DECLARE t text; append_only text[] := ARRAY['audit_log','stock_movement','journal_entry','journal_line','advance_transaction'];
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename <> 'schema_migration' LOOP
    IF t <> 'audit_log' THEN
      EXECUTE format('ALTER TABLE %I ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now()', t);
    END IF;
    IF NOT t = ANY (append_only) THEN
      EXECUTE format('ALTER TABLE %I ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now()', t);
      EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE ON %I FOR EACH ROW EXECUTE FUNCTION set_updated_at()', t || '_touch', t);
    END IF;
  END LOOP;
END $$;
