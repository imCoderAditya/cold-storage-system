-- 0001: branches, users, roles, audit, company setup, masters, seasons, farmers
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS citext;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE FUNCTION set_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at := now(); RETURN NEW; END $$;

CREATE FUNCTION forbid_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION '% on % is not allowed (append-only)', TG_OP, TG_TABLE_NAME USING ERRCODE = 'restrict_violation'; END $$;

CREATE TABLE branch (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE app_user (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  username citext NOT NULL UNIQUE CHECK (length(username) BETWEEN 3 AND 50),
  full_name text NOT NULL CHECK (btrim(full_name) <> ''),
  mobile text,
  password_hash text NOT NULL CHECK (password_hash LIKE '$argon2id$%'),
  must_change_password boolean NOT NULL DEFAULT true,
  is_active boolean NOT NULL DEFAULT true,
  failed_logins int NOT NULL DEFAULT 0,
  locked_until timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX app_user_name_trgm ON app_user USING gin (full_name gin_trgm_ops);
CREATE INDEX app_user_page ON app_user (created_at DESC, id);

CREATE TABLE role (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name citext NOT NULL UNIQUE,
  is_system boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE permission (code text PRIMARY KEY);
CREATE TABLE role_permission (
  role_id uuid NOT NULL REFERENCES role ON DELETE CASCADE,
  permission_code text NOT NULL REFERENCES permission,
  PRIMARY KEY (role_id, permission_code)
);
CREATE TABLE user_role (
  user_id uuid NOT NULL REFERENCES app_user,
  role_id uuid NOT NULL REFERENCES role,
  PRIMARY KEY (user_id, role_id)
);
CREATE TABLE session (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES app_user,
  family_id uuid NOT NULL,
  refresh_token_hash bytea NOT NULL UNIQUE,
  device_name text NOT NULL,
  ip_address inet,
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX session_by_user ON session (user_id) WHERE revoked_at IS NULL;

CREATE TABLE audit_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid REFERENCES branch,
  user_id uuid REFERENCES app_user,
  action text NOT NULL,
  entity_type text NOT NULL,
  entity_id text,
  old_values jsonb,
  new_values jsonb,
  reason text,
  device_name text,
  ip_address inet,
  occurred_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX audit_log_time ON audit_log (occurred_at DESC, id);
CREATE INDEX audit_log_entity ON audit_log (entity_type, entity_id);
CREATE INDEX audit_log_user ON audit_log (user_id, occurred_at DESC);
CREATE TRIGGER audit_log_append_only BEFORE UPDATE OR DELETE ON audit_log FOR EACH ROW EXECUTE FUNCTION forbid_change();

CREATE TABLE company (
  branch_id uuid PRIMARY KEY REFERENCES branch,
  name text NOT NULL,
  owner_name text NOT NULL,
  registration_no text,
  address text NOT NULL,
  phone text NOT NULL,
  email text,
  gst_enabled boolean NOT NULL DEFAULT false,
  gstin text,
  logo_path text,
  capacity_qty numeric(14,3) NOT NULL CHECK (capacity_qty > 0),
  capacity_unit text NOT NULL CHECK (capacity_unit IN ('bag','quintal')),
  fy_start_month smallint NOT NULL CHECK (fy_start_month BETWEEN 1 AND 12),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (NOT gst_enabled OR gstin IS NOT NULL)
);

CREATE TABLE app_setting (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid REFERENCES branch,
  user_id uuid REFERENCES app_user,
  key text NOT NULL,
  value jsonb NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE NULLS NOT DISTINCT (branch_id, user_id, key)
);

CREATE TABLE document_sequence (
  branch_id uuid NOT NULL REFERENCES branch,
  doc_type text NOT NULL,
  financial_year text NOT NULL,
  last_value bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (branch_id, doc_type, financial_year)
);
-- Row lock taken by the upsert serialises numbering; a rolled back transaction releases the number.
CREATE FUNCTION next_document_number(p_branch uuid, p_type text, p_fy text) RETURNS bigint LANGUAGE sql AS $$
  INSERT INTO document_sequence VALUES (p_branch, p_type, p_fy, 1)
  ON CONFLICT (branch_id, doc_type, financial_year)
  DO UPDATE SET last_value = document_sequence.last_value + 1
  RETURNING last_value $$;

-- Generic master list (varieties, grades, bag types, locations, categories ...)
CREATE TABLE master_item (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  master_type text NOT NULL CHECK (master_type IN ('variety','grade','bag_type','district','tehsil','village',
    'vehicle_type','payment_method','expense_category','labour_category','damage_reason','rent_type')),
  name_en text NOT NULL CHECK (btrim(name_en) <> ''),
  name_hi text,
  code text,
  parent_id uuid REFERENCES master_item,
  standard_weight_kg numeric(8,3) CHECK (standard_weight_kg > 0),
  tare_weight_kg numeric(8,3) CHECK (tare_weight_kg >= 0),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (tare_weight_kg IS NULL OR standard_weight_kg IS NULL OR tare_weight_kg < standard_weight_kg)
);
CREATE UNIQUE INDEX master_item_name ON master_item (master_type, coalesce(parent_id, '00000000-0000-0000-0000-000000000000'), lower(name_en));
CREATE UNIQUE INDEX master_item_code ON master_item (master_type, code) WHERE code IS NOT NULL;

CREATE TABLE season (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  name text NOT NULL,
  start_date date NOT NULL,
  end_date date NOT NULL,
  status text NOT NULL DEFAULT 'planned' CHECK (status IN ('planned','open','closing','closed')),
  is_default boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, name),
  CHECK (end_date > start_date)
);
CREATE UNIQUE INDEX season_one_default ON season (branch_id) WHERE is_default;

CREATE TABLE farmer (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  farmer_code text NOT NULL,
  name text NOT NULL CHECK (btrim(name) <> ''),
  father_name text NOT NULL CHECK (btrim(father_name) <> ''),
  mobile text NOT NULL CHECK (mobile ~ '^[6-9][0-9]{9}$'),
  district_id uuid NOT NULL REFERENCES master_item,
  tehsil_id uuid NOT NULL REFERENCES master_item,
  village_id uuid NOT NULL REFERENCES master_item,
  address text,
  photo_path text,
  identity_type text,
  identity_no_encrypted bytea,
  bank_name text,
  bank_account_encrypted bytea,
  ifsc text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, farmer_code)
);
CREATE INDEX farmer_name_trgm ON farmer USING gin (name gin_trgm_ops);
CREATE INDEX farmer_mobile ON farmer (mobile);
CREATE INDEX farmer_duplicate ON farmer (mobile, lower(name), lower(father_name), village_id);
CREATE INDEX farmer_page ON farmer (branch_id, created_at DESC, id);

CREATE TABLE attachment (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  entity_type text NOT NULL,
  entity_id uuid NOT NULL,
  stored_name text NOT NULL UNIQUE,
  original_name text NOT NULL,
  content_type text NOT NULL,
  size_bytes bigint NOT NULL CHECK (size_bytes > 0),
  sha256 bytea NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX attachment_entity ON attachment (entity_type, entity_id);
