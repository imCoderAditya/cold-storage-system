-- 0002: chambers, gate, weighbridge, rent plans, inward, lots, stock ledger, transfer, outward

CREATE TABLE chamber (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  code text NOT NULL,
  capacity numeric(14,3) NOT NULL CHECK (capacity > 0),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','blocked','inactive')),
  block_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, code),
  CHECK (status <> 'blocked' OR block_reason IS NOT NULL)
);
CREATE TABLE chamber_floor (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  chamber_id uuid NOT NULL REFERENCES chamber,
  floor_no int NOT NULL,
  capacity numeric(14,3) NOT NULL CHECK (capacity > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (chamber_id, floor_no)
);
CREATE TABLE storage_location (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  floor_id uuid NOT NULL REFERENCES chamber_floor,
  code text NOT NULL,
  location_type text NOT NULL CHECK (location_type IN ('rack','stack')),
  capacity numeric(14,3) NOT NULL CHECK (capacity > 0),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','blocked','inactive')),
  block_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (floor_id, code),
  CHECK (status <> 'blocked' OR block_reason IS NOT NULL)
);

CREATE TABLE gate_entry (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  season_id uuid NOT NULL REFERENCES season,
  gate_no text NOT NULL,
  entry_type text NOT NULL CHECK (entry_type IN ('inward','outward')),
  farmer_id uuid NOT NULL REFERENCES farmer,
  vehicle_no text,
  vehicle_type_id uuid REFERENCES master_item,
  driver_name text,
  driver_mobile text,
  expected_bags int CHECK (expected_bags > 0),
  status text NOT NULL DEFAULT 'inside' CHECK (status IN ('inside','processing','exited','cancelled')),
  entry_at timestamptz NOT NULL DEFAULT now(),
  exit_at timestamptz,
  cancel_reason text,
  created_by uuid NOT NULL REFERENCES app_user,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, gate_no),
  CHECK (exit_at IS NULL OR exit_at >= entry_at),
  CHECK (status <> 'cancelled' OR cancel_reason IS NOT NULL)
);
CREATE INDEX gate_entry_page ON gate_entry (branch_id, entry_at DESC, id);
CREATE INDEX gate_entry_inside ON gate_entry (vehicle_no) WHERE status IN ('inside','processing');

CREATE TABLE weight_slip (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  slip_no text NOT NULL,
  version int NOT NULL DEFAULT 1,
  gate_entry_id uuid NOT NULL REFERENCES gate_entry,
  gross_kg numeric(12,3) NOT NULL CHECK (gross_kg > 0),
  tare_kg numeric(12,3) CHECK (tare_kg >= 0),
  packaging_kg numeric(12,3) NOT NULL DEFAULT 0 CHECK (packaging_kg >= 0),
  net_kg numeric(12,3) GENERATED ALWAYS AS (gross_kg - tare_kg - packaging_kg) STORED,
  entry_mode text NOT NULL DEFAULT 'manual' CHECK (entry_mode IN ('manual','device')),
  status text NOT NULL DEFAULT 'pending_tare' CHECK (status IN ('pending_tare','completed','correction_requested','superseded','cancelled')),
  correction_reason text,
  approved_by uuid REFERENCES app_user,
  weighed_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid NOT NULL REFERENCES app_user,
  UNIQUE (branch_id, slip_no, version),
  CHECK (tare_kg IS NULL OR gross_kg - tare_kg - packaging_kg > 0),
  CHECK (status = 'pending_tare' OR status = 'cancelled' OR tare_kg IS NOT NULL)
);

-- basis and period are independent: all four combinations are approved (PD-01)
CREATE TABLE rent_plan (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  season_id uuid NOT NULL REFERENCES season,
  name text NOT NULL,
  basis text NOT NULL CHECK (basis IN ('per_bag','per_quintal')),
  period text NOT NULL CHECK (period IN ('monthly','seasonal')),
  rate numeric(12,2) NOT NULL CHECK (rate > 0),
  effective_from date NOT NULL,
  bag_type_id uuid REFERENCES master_item,
  variety_id uuid REFERENCES master_item,
  farmer_id uuid REFERENCES farmer,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','active','retired')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (season_id, name)
);

CREATE TABLE inward (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  season_id uuid NOT NULL REFERENCES season,
  inward_no text,
  inward_date date NOT NULL,
  farmer_id uuid NOT NULL REFERENCES farmer,
  gate_entry_id uuid REFERENCES gate_entry,
  weight_slip_id uuid REFERENCES weight_slip,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','posted','reversed','discarded')),
  idempotency_key uuid NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, inward_no),
  CHECK (status IN ('draft','discarded') OR inward_no IS NOT NULL)
);
CREATE INDEX inward_farmer ON inward (farmer_id, inward_date DESC);
CREATE INDEX inward_page ON inward (branch_id, inward_date DESC, id);
CREATE UNIQUE INDEX inward_one_per_slip ON inward (weight_slip_id) WHERE status IN ('draft','posted');

CREATE TABLE lot (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  inward_id uuid NOT NULL REFERENCES inward,
  lot_no text NOT NULL,
  variety_id uuid NOT NULL REFERENCES master_item,
  grade_id uuid NOT NULL REFERENCES master_item,
  bag_type_id uuid NOT NULL REFERENCES master_item,
  bags int NOT NULL CHECK (bags > 0),
  net_kg numeric(12,3) NOT NULL CHECK (net_kg > 0),
  rent_plan_id uuid NOT NULL REFERENCES rent_plan,
  rent_basis text NOT NULL CHECK (rent_basis IN ('per_bag','per_quintal')),
  rent_period text NOT NULL CHECK (rent_period IN ('monthly','seasonal')),
  rate_snapshot numeric(12,2) NOT NULL CHECK (rate_snapshot > 0),
  UNIQUE (branch_id, lot_no)
);
CREATE INDEX lot_inward ON lot (inward_id);

-- Append-only ledger. stock_balance is maintained only by the trigger below.
CREATE TABLE stock_movement (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lot_id uuid NOT NULL REFERENCES lot,
  location_id uuid NOT NULL REFERENCES storage_location,
  movement_type text NOT NULL CHECK (movement_type IN ('opening','inward','outward','transfer_in','transfer_out','damage','shortage','adjust','reversal')),
  bags int NOT NULL,
  weight_kg numeric(12,3) NOT NULL,
  source_type text NOT NULL,
  source_id uuid NOT NULL,
  reason text,
  created_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (bags <> 0 AND sign(weight_kg) IN (0, sign(bags))),
  CHECK (movement_type NOT IN ('inward','transfer_in','opening') OR bags > 0),
  CHECK (movement_type NOT IN ('outward','transfer_out','damage','shortage') OR bags < 0)
);
CREATE INDEX stock_movement_lot ON stock_movement (lot_id, created_at, id);
CREATE INDEX stock_movement_source ON stock_movement (source_type, source_id);
CREATE TRIGGER stock_movement_append_only BEFORE UPDATE OR DELETE ON stock_movement FOR EACH ROW EXECUTE FUNCTION forbid_change();

CREATE TABLE stock_balance (
  lot_id uuid NOT NULL REFERENCES lot,
  location_id uuid NOT NULL REFERENCES storage_location,
  bags int NOT NULL CHECK (bags >= 0),
  weight_kg numeric(14,3) NOT NULL CHECK (weight_kg >= 0),
  PRIMARY KEY (lot_id, location_id)
);
CREATE INDEX stock_balance_location ON stock_balance (location_id) WHERE bags > 0;

-- Keeps balances and enforces capacity (BR-01, BR-02). The chamber row lock serialises
-- concurrent writers of one chamber; callers touching two chambers must lock them in id order.
-- Requires READ COMMITTED (the default) so that each check sees rows committed before the lock.
CREATE FUNCTION apply_stock_movement() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  l storage_location; f chamber_floor; c chamber; unit text;
  used_location numeric; used_floor numeric; used_chamber numeric;
BEGIN
  SELECT * INTO STRICT l FROM storage_location WHERE id = NEW.location_id;
  SELECT * INTO STRICT f FROM chamber_floor WHERE id = l.floor_id;
  SELECT * INTO STRICT c FROM chamber WHERE id = f.chamber_id FOR UPDATE;

  INSERT INTO stock_balance VALUES (NEW.lot_id, NEW.location_id, 0, 0) ON CONFLICT DO NOTHING;
  UPDATE stock_balance SET bags = bags + NEW.bags, weight_kg = weight_kg + NEW.weight_kg
   WHERE lot_id = NEW.lot_id AND location_id = NEW.location_id;

  IF NEW.bags > 0 THEN
    IF l.status <> 'active' OR c.status <> 'active' THEN
      RAISE EXCEPTION 'location or chamber is not active' USING ERRCODE = 'check_violation';
    END IF;
    SELECT capacity_unit INTO STRICT unit FROM company WHERE branch_id = c.branch_id;
    SELECT coalesce(sum(CASE unit WHEN 'bag' THEN b.bags ELSE b.weight_kg / 100 END) FILTER (WHERE s.id = l.id), 0),
           coalesce(sum(CASE unit WHEN 'bag' THEN b.bags ELSE b.weight_kg / 100 END) FILTER (WHERE s.floor_id = f.id), 0),
           coalesce(sum(CASE unit WHEN 'bag' THEN b.bags ELSE b.weight_kg / 100 END), 0)
      INTO used_location, used_floor, used_chamber
      FROM stock_balance b
      JOIN storage_location s ON s.id = b.location_id
      JOIN chamber_floor fl ON fl.id = s.floor_id
     WHERE fl.chamber_id = c.id AND b.bags > 0;
    IF used_location > l.capacity OR used_floor > f.capacity OR used_chamber > c.capacity THEN
      RAISE EXCEPTION 'storage capacity exceeded' USING ERRCODE = 'check_violation';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER stock_movement_apply AFTER INSERT ON stock_movement FOR EACH ROW EXECUTE FUNCTION apply_stock_movement();

CREATE TABLE stock_adjustment (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lot_id uuid NOT NULL REFERENCES lot,
  location_id uuid NOT NULL REFERENCES storage_location,
  adjustment_type text NOT NULL CHECK (adjustment_type IN ('damage','shortage','adjust')),
  bags int NOT NULL CHECK (bags <> 0),
  weight_kg numeric(12,3) NOT NULL,
  damage_reason_id uuid REFERENCES master_item,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'requested' CHECK (status IN ('requested','approved','posted','rejected')),
  requested_by uuid NOT NULL REFERENCES app_user,
  approved_by uuid REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE stock_verification (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  chamber_id uuid NOT NULL REFERENCES chamber,
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','counted','closed')),
  created_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE stock_verification_line (
  verification_id uuid NOT NULL REFERENCES stock_verification,
  lot_id uuid NOT NULL REFERENCES lot,
  location_id uuid NOT NULL REFERENCES storage_location,
  system_bags int NOT NULL,
  counted_bags int CHECK (counted_bags >= 0),
  PRIMARY KEY (verification_id, lot_id, location_id)
);

CREATE TABLE stock_transfer (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  transfer_no text,
  lot_id uuid NOT NULL REFERENCES lot,
  source_location_id uuid NOT NULL REFERENCES storage_location,
  dest_location_id uuid NOT NULL REFERENCES storage_location,
  bags int NOT NULL CHECK (bags > 0),
  weight_kg numeric(12,3) NOT NULL CHECK (weight_kg > 0),
  reason text NOT NULL CHECK (btrim(reason) <> ''),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','pending_approval','posted','rejected','reversed')),
  idempotency_key uuid NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES app_user,
  approved_by uuid REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, transfer_no),
  CHECK (source_location_id <> dest_location_id)
);

CREATE TABLE outward (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  season_id uuid NOT NULL REFERENCES season,
  outward_no text,
  outward_date date NOT NULL,
  farmer_id uuid NOT NULL REFERENCES farmer,
  receiver_name text NOT NULL,
  receiver_mobile text NOT NULL,
  receiver_proof text,
  vehicle_no text,
  rent_amount numeric(14,2) NOT NULL DEFAULT 0 CHECK (rent_amount >= 0),
  credit_reason text,
  credit_authorized_by uuid REFERENCES app_user,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','pending_approval','approved','posted','gate_exited','rejected','reversed')),
  approved_by uuid REFERENCES app_user,
  gate_pass_no text,
  idempotency_key uuid NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, outward_no),
  UNIQUE (branch_id, gate_pass_no),
  CHECK (status NOT IN ('approved','posted','gate_exited') OR approved_by IS NOT NULL),
  CHECK ((credit_reason IS NULL) = (credit_authorized_by IS NULL))
);
CREATE INDEX outward_farmer ON outward (farmer_id, outward_date DESC);
CREATE INDEX outward_page ON outward (branch_id, outward_date DESC, id);
CREATE TABLE outward_line (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  outward_id uuid NOT NULL REFERENCES outward,
  lot_id uuid NOT NULL REFERENCES lot,
  location_id uuid NOT NULL REFERENCES storage_location,
  bags int NOT NULL CHECK (bags > 0),
  weight_kg numeric(12,3) NOT NULL CHECK (weight_kg > 0),
  UNIQUE (outward_id, lot_id, location_id)
);

-- BR-15: closed seasons accept no new or changed operational documents
CREATE FUNCTION reject_closed_season() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  -- the share lock blocks a concurrent season close until this transaction ends
  PERFORM 1 FROM season WHERE id = NEW.season_id AND status <> 'closed' FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'season is closed' USING ERRCODE = 'check_violation'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER gate_entry_season BEFORE INSERT OR UPDATE ON gate_entry FOR EACH ROW EXECUTE FUNCTION reject_closed_season();
CREATE TRIGGER inward_season BEFORE INSERT OR UPDATE ON inward FOR EACH ROW EXECUTE FUNCTION reject_closed_season();
CREATE TRIGGER outward_season BEFORE INSERT OR UPDATE ON outward FOR EACH ROW EXECUTE FUNCTION reject_closed_season();

CREATE TABLE temperature_threshold (
  chamber_id uuid PRIMARY KEY REFERENCES chamber,
  min_temp numeric(5,2), max_temp numeric(5,2),
  min_humidity numeric(5,2), max_humidity numeric(5,2),
  CHECK (min_temp < max_temp), CHECK (min_humidity < max_humidity)
);
CREATE TABLE temperature_reading (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  chamber_id uuid NOT NULL REFERENCES chamber,
  recorded_at timestamptz NOT NULL,
  temperature_c numeric(5,2) NOT NULL CHECK (temperature_c BETWEEN -30 AND 60),
  humidity_pct numeric(5,2) CHECK (humidity_pct BETWEEN 0 AND 100),
  remarks text,
  supersedes_id uuid UNIQUE REFERENCES temperature_reading,
  is_breach boolean NOT NULL DEFAULT false,
  acknowledged_by uuid REFERENCES app_user,
  ack_note text,
  created_by uuid NOT NULL REFERENCES app_user
);
CREATE INDEX temperature_history ON temperature_reading (chamber_id, recorded_at DESC);
