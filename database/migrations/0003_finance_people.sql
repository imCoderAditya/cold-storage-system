-- 0003: accounting, charges, invoices, payments, advances, expenses, staff, labour, backup/migration history

CREATE TABLE account (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  code text NOT NULL,
  name text NOT NULL,
  account_type text NOT NULL CHECK (account_type IN ('asset','liability','equity','income','expense')),
  is_active boolean NOT NULL DEFAULT true,
  UNIQUE (branch_id, code)
);
CREATE TABLE cash_day (
  branch_id uuid NOT NULL REFERENCES branch,
  business_date date NOT NULL,
  counted_cash numeric(14,2) NOT NULL CHECK (counted_cash >= 0),
  difference numeric(14,2) NOT NULL,
  difference_reason text,
  status text NOT NULL CHECK (status IN ('closed','reopened')),
  closed_by uuid NOT NULL REFERENCES app_user,
  PRIMARY KEY (branch_id, business_date),
  CHECK (difference = 0 OR difference_reason IS NOT NULL)
);
CREATE TABLE journal_entry (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  season_id uuid REFERENCES season,
  entry_date date NOT NULL,
  source_type text NOT NULL,
  source_id uuid NOT NULL,
  reverses_id uuid UNIQUE REFERENCES journal_entry,
  created_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (source_type, source_id)
);
CREATE INDEX journal_entry_date ON journal_entry (branch_id, entry_date, id);
CREATE TABLE journal_line (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  entry_id uuid NOT NULL REFERENCES journal_entry,
  account_id uuid NOT NULL REFERENCES account,
  farmer_id uuid REFERENCES farmer,
  debit numeric(14,2) NOT NULL DEFAULT 0 CHECK (debit >= 0),
  credit numeric(14,2) NOT NULL DEFAULT 0 CHECK (credit >= 0),
  CHECK ((debit > 0) <> (credit > 0))
);
CREATE INDEX journal_line_entry ON journal_line (entry_id);
CREATE INDEX journal_line_account ON journal_line (account_id);
CREATE INDEX journal_line_farmer ON journal_line (farmer_id) WHERE farmer_id IS NOT NULL;

CREATE FUNCTION check_journal_balanced() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE e uuid; d numeric; c numeric;
BEGIN
  IF TG_TABLE_NAME = 'journal_entry' THEN e := NEW.id; ELSE e := NEW.entry_id; END IF;
  SELECT coalesce(sum(debit),0), coalesce(sum(credit),0) INTO d, c FROM journal_line WHERE entry_id = e;
  IF d <> c OR d = 0 THEN
    RAISE EXCEPTION 'journal entry % is not balanced (debit %, credit %)', e, d, c USING ERRCODE = 'check_violation';
  END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER journal_entry_balanced AFTER INSERT ON journal_entry DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_journal_balanced();
CREATE CONSTRAINT TRIGGER journal_line_balanced AFTER INSERT ON journal_line DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_journal_balanced();
CREATE TRIGGER journal_entry_append_only BEFORE UPDATE OR DELETE ON journal_entry FOR EACH ROW EXECUTE FUNCTION forbid_change();
CREATE TRIGGER journal_line_append_only BEFORE UPDATE OR DELETE ON journal_line FOR EACH ROW EXECUTE FUNCTION forbid_change();

CREATE TABLE tax_code (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  rate_percent numeric(6,3) NOT NULL CHECK (rate_percent >= 0),
  effective_from date NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  UNIQUE (name, effective_from)
);
CREATE TABLE invoice (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  invoice_no text,
  farmer_id uuid NOT NULL REFERENCES farmer,
  invoice_date date NOT NULL,
  subtotal numeric(14,2) NOT NULL CHECK (subtotal >= 0),
  discount numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
  tax_code_id uuid REFERENCES tax_code,
  tax_amount numeric(14,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
  total numeric(14,2) NOT NULL CHECK (total >= 0),
  snapshot jsonb,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','finalized','partly_paid','paid','reversed')),
  reversal_reason text,
  idempotency_key uuid NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, invoice_no),
  CHECK (discount <= subtotal),
  CHECK (total = subtotal - discount + tax_amount),
  CHECK (status = 'draft' OR (invoice_no IS NOT NULL AND snapshot IS NOT NULL)),
  CHECK (status <> 'reversed' OR reversal_reason IS NOT NULL)
);
CREATE INDEX invoice_farmer ON invoice (farmer_id, invoice_date DESC);
CREATE INDEX invoice_open ON invoice (farmer_id) WHERE status IN ('finalized','partly_paid');

-- BR-11: after finalize only the status (and reversal reason) may change
CREATE FUNCTION protect_invoice() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF OLD.status <> 'draft' THEN
    IF TG_OP = 'DELETE' OR NEW.status = 'draft' OR OLD.status = 'reversed'
       OR (to_jsonb(NEW) - '{status,reversal_reason,updated_at}'::text[]) <> (to_jsonb(OLD) - '{status,reversal_reason,updated_at}'::text[]) THEN
      RAISE EXCEPTION 'finalized invoice is immutable' USING ERRCODE = 'restrict_violation';
    END IF;
  END IF;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER invoice_protect BEFORE UPDATE OR DELETE ON invoice FOR EACH ROW EXECUTE FUNCTION protect_invoice();

-- BR-09: charge_key is built by the service from lot, release or period, and charge type
CREATE TABLE charge (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  season_id uuid NOT NULL REFERENCES season,
  farmer_id uuid NOT NULL REFERENCES farmer,
  lot_id uuid REFERENCES lot,
  outward_id uuid REFERENCES outward,
  charge_type text NOT NULL CHECK (charge_type IN ('rent','loading','unloading','labour','other')),
  charge_key text NOT NULL,
  quantity numeric(14,3) NOT NULL CHECK (quantity > 0),
  rate numeric(12,2) NOT NULL CHECK (rate >= 0),
  periods int NOT NULL DEFAULT 1 CHECK (periods > 0),
  discount numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
  discount_reason text,
  amount numeric(14,2) NOT NULL CHECK (amount >= 0),
  status text NOT NULL DEFAULT 'calculated' CHECK (status IN ('calculated','billed','reversed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (discount = 0 OR discount_reason IS NOT NULL)
);
CREATE UNIQUE INDEX charge_no_duplicate ON charge (charge_key) WHERE status <> 'reversed';
CREATE INDEX charge_unbilled ON charge (farmer_id) WHERE status = 'calculated';

CREATE TABLE invoice_line (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  invoice_id uuid NOT NULL REFERENCES invoice,
  charge_id uuid NOT NULL REFERENCES charge,
  amount numeric(14,2) NOT NULL CHECK (amount >= 0),
  is_active boolean NOT NULL DEFAULT true
);
CREATE UNIQUE INDEX invoice_line_charge_once ON invoice_line (charge_id) WHERE is_active;
CREATE INDEX invoice_line_invoice ON invoice_line (invoice_id);
CREATE FUNCTION protect_invoice_line() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE st text;
BEGIN
  SELECT status INTO st FROM invoice WHERE id = CASE WHEN TG_OP = 'DELETE' THEN OLD.invoice_id ELSE NEW.invoice_id END;
  IF st <> 'draft' AND NOT (TG_OP = 'UPDATE' AND st = 'reversed'
       AND (to_jsonb(NEW) - 'is_active') = (to_jsonb(OLD) - 'is_active')) THEN
    RAISE EXCEPTION 'lines of a finalized invoice are immutable' USING ERRCODE = 'restrict_violation';
  END IF;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER invoice_line_protect BEFORE INSERT OR UPDATE OR DELETE ON invoice_line FOR EACH ROW EXECUTE FUNCTION protect_invoice_line();

CREATE TABLE payment (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  receipt_no text NOT NULL,
  farmer_id uuid NOT NULL REFERENCES farmer,
  payment_date date NOT NULL,
  method text NOT NULL CHECK (method IN ('cash','upi','bank','cheque')),
  amount numeric(14,2) NOT NULL CHECK (amount > 0),
  reference_no text,
  cheque_no text, cheque_date date, cheque_bank text,
  status text NOT NULL DEFAULT 'posted' CHECK (status IN ('posted','pending_clearance','cleared','bounced','reversed')),
  idempotency_key uuid NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (branch_id, receipt_no),
  CHECK (method NOT IN ('upi','bank') OR reference_no IS NOT NULL),
  CHECK (method <> 'cheque' OR (cheque_no IS NOT NULL AND cheque_date IS NOT NULL AND cheque_bank IS NOT NULL))
);
CREATE INDEX payment_farmer ON payment (farmer_id, payment_date DESC);
CREATE TABLE payment_allocation (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_id uuid NOT NULL REFERENCES payment,
  invoice_id uuid NOT NULL REFERENCES invoice,
  amount numeric(14,2) NOT NULL CHECK (amount > 0),
  is_active boolean NOT NULL DEFAULT true
);
CREATE INDEX payment_allocation_payment ON payment_allocation (payment_id) WHERE is_active;
CREATE INDEX payment_allocation_invoice ON payment_allocation (invoice_id) WHERE is_active;
CREATE FUNCTION check_allocation() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE p payment; i invoice; used numeric;
BEGIN
  IF NOT NEW.is_active THEN RETURN NEW; END IF;
  SELECT * INTO STRICT p FROM payment WHERE id = NEW.payment_id FOR UPDATE;
  SELECT * INTO STRICT i FROM invoice WHERE id = NEW.invoice_id FOR UPDATE;
  IF p.farmer_id <> i.farmer_id OR i.status IN ('draft','reversed') OR p.status IN ('bounced','reversed','pending_clearance') THEN
    RAISE EXCEPTION 'payment cannot be allocated to this invoice' USING ERRCODE = 'check_violation';
  END IF;
  SELECT coalesce(sum(amount),0) INTO used FROM payment_allocation WHERE payment_id = p.id AND is_active AND id <> NEW.id;
  IF used + NEW.amount > p.amount THEN RAISE EXCEPTION 'allocation exceeds payment' USING ERRCODE = 'check_violation'; END IF;
  SELECT coalesce(sum(amount),0) INTO used FROM payment_allocation WHERE invoice_id = i.id AND is_active AND id <> NEW.id;
  IF used + NEW.amount > i.total THEN RAISE EXCEPTION 'allocation exceeds invoice due' USING ERRCODE = 'check_violation'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER payment_allocation_check BEFORE INSERT OR UPDATE ON payment_allocation FOR EACH ROW EXECUTE FUNCTION check_allocation();

-- Interest stays optional; approved default is none (PD-09)
CREATE TABLE interest_policy (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  definition jsonb NOT NULL,
  is_active boolean NOT NULL DEFAULT true
);
CREATE TABLE advance (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  season_id uuid NOT NULL REFERENCES season,
  advance_no text NOT NULL,
  farmer_id uuid NOT NULL REFERENCES farmer,
  requested_amount numeric(14,2) NOT NULL CHECK (requested_amount > 0),
  approved_amount numeric(14,2) CHECK (approved_amount > 0),
  disbursed_amount numeric(14,2) CHECK (disbursed_amount > 0),
  disbursed_on date,
  method text CHECK (method IN ('cash','upi','bank','cheque')),
  reference_no text,
  purpose text,
  interest_policy_id uuid REFERENCES interest_policy,
  policy_snapshot jsonb,
  status text NOT NULL DEFAULT 'requested' CHECK (status IN ('requested','approved','disbursed','partly_repaid','settled','rejected','reversed')),
  idempotency_key uuid NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES app_user,
  approved_by uuid REFERENCES app_user,
  UNIQUE (branch_id, advance_no),
  CHECK (disbursed_amount <= approved_amount),
  CHECK (status IN ('requested','rejected') OR approved_amount IS NOT NULL),
  CHECK (status NOT IN ('disbursed','partly_repaid','settled') OR (disbursed_amount IS NOT NULL AND disbursed_on IS NOT NULL))
);
CREATE INDEX advance_farmer ON advance (farmer_id);
CREATE TABLE advance_transaction (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  advance_id uuid NOT NULL REFERENCES advance,
  txn_type text NOT NULL CHECK (txn_type IN ('disbursement','repayment','interest','waiver','reversal')),
  amount numeric(14,2) NOT NULL CHECK (amount <> 0),  -- positive raises the outstanding amount
  txn_date date NOT NULL,
  idempotency_key uuid NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES app_user,
  CHECK (txn_type = 'reversal' OR (amount > 0) = (txn_type IN ('disbursement','interest')))
);
CREATE UNIQUE INDEX advance_one_disbursement ON advance_transaction (advance_id) WHERE txn_type = 'disbursement';
CREATE FUNCTION check_advance_outstanding() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM 1 FROM advance WHERE id = NEW.advance_id FOR UPDATE;
  IF (SELECT sum(amount) FROM advance_transaction WHERE advance_id = NEW.advance_id) < 0 THEN
    RAISE EXCEPTION 'repayment exceeds outstanding advance' USING ERRCODE = 'check_violation';
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER advance_outstanding AFTER INSERT ON advance_transaction FOR EACH ROW EXECUTE FUNCTION check_advance_outstanding();
CREATE TRIGGER advance_transaction_append_only BEFORE UPDATE OR DELETE ON advance_transaction FOR EACH ROW EXECUTE FUNCTION forbid_change();

CREATE TABLE expense (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  voucher_no text NOT NULL,
  expense_date date NOT NULL,
  category_id uuid NOT NULL REFERENCES master_item,
  chamber_id uuid REFERENCES chamber,
  amount numeric(14,2) NOT NULL CHECK (amount > 0),
  payee text NOT NULL,
  method text NOT NULL CHECK (method IN ('cash','upi','bank','cheque')),
  reference_no text,
  description text,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','submitted','approved','posted','rejected','reversed')),
  created_by uuid NOT NULL REFERENCES app_user,
  approved_by uuid REFERENCES app_user,
  idempotency_key uuid NOT NULL UNIQUE,
  UNIQUE (branch_id, voucher_no),
  CHECK (method = 'cash' OR reference_no IS NOT NULL),
  CHECK (status NOT IN ('approved','posted') OR approved_by IS NOT NULL)
);

CREATE TABLE employee (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  employee_code text NOT NULL,
  name text NOT NULL,
  mobile text NOT NULL,
  designation text NOT NULL,
  joined_on date NOT NULL,
  left_on date,
  UNIQUE (branch_id, employee_code),
  CHECK (left_on >= joined_on)
);
CREATE TABLE employee_salary (
  employee_id uuid NOT NULL REFERENCES employee,
  effective_from date NOT NULL,
  monthly_salary numeric(12,2) NOT NULL CHECK (monthly_salary >= 0),
  PRIMARY KEY (employee_id, effective_from)
);
CREATE TABLE attendance (
  employee_id uuid NOT NULL REFERENCES employee,
  work_date date NOT NULL,
  mark text NOT NULL CHECK (mark IN ('present','absent','half','leave')),
  PRIMARY KEY (employee_id, work_date)
);
CREATE TABLE leave_request (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id uuid NOT NULL REFERENCES employee,
  leave_from date NOT NULL,
  leave_to date NOT NULL,
  leave_type text NOT NULL,
  status text NOT NULL DEFAULT 'requested' CHECK (status IN ('requested','approved','rejected')),
  CHECK (leave_to >= leave_from)
);
CREATE TABLE salary_payment (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id uuid NOT NULL REFERENCES employee,
  salary_month date NOT NULL CHECK (extract(day FROM salary_month) = 1),
  gross numeric(12,2) NOT NULL CHECK (gross >= 0),
  advance_recovery numeric(12,2) NOT NULL DEFAULT 0 CHECK (advance_recovery >= 0),
  adjustment numeric(12,2) NOT NULL DEFAULT 0,
  adjustment_reason text,
  net numeric(12,2) NOT NULL CHECK (net >= 0),
  status text NOT NULL CHECK (status IN ('calculated','approved','paid','reversed')),
  CHECK (net = gross - advance_recovery + adjustment),
  CHECK (adjustment = 0 OR adjustment_reason IS NOT NULL)
);
CREATE UNIQUE INDEX salary_once_per_month ON salary_payment (employee_id, salary_month) WHERE status <> 'reversed';
CREATE TABLE employee_advance (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id uuid NOT NULL REFERENCES employee,
  amount numeric(12,2) NOT NULL CHECK (amount <> 0),  -- negative = recovery
  txn_date date NOT NULL,
  salary_payment_id uuid REFERENCES salary_payment
);

CREATE TABLE labour_party (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  branch_id uuid NOT NULL REFERENCES branch,
  party_type text NOT NULL CHECK (party_type IN ('labourer','contractor','group')),
  name text NOT NULL,
  mobile text,
  category_id uuid REFERENCES master_item,
  is_active boolean NOT NULL DEFAULT true
);
CREATE TABLE labour_group_member (
  group_id uuid NOT NULL REFERENCES labour_party,
  member_id uuid NOT NULL REFERENCES labour_party,
  PRIMARY KEY (group_id, member_id),
  CHECK (group_id <> member_id)
);
CREATE TABLE labour_work (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  party_id uuid NOT NULL REFERENCES labour_party,
  work_date date NOT NULL,
  work_type text NOT NULL CHECK (work_type IN ('loading','unloading','other')),
  inward_id uuid REFERENCES inward,
  outward_id uuid REFERENCES outward,
  bags int NOT NULL CHECK (bags > 0),
  rate_per_bag numeric(8,2) NOT NULL CHECK (rate_per_bag > 0),
  amount numeric(12,2) GENERATED ALWAYS AS (bags * rate_per_bag) STORED,
  status text NOT NULL DEFAULT 'entered' CHECK (status IN ('entered','approved','paid','reversed')),
  CHECK (num_nonnulls(inward_id, outward_id) <= 1)
);
CREATE UNIQUE INDEX labour_work_no_duplicate ON labour_work (party_id, work_type, coalesce(inward_id, outward_id))
  WHERE coalesce(inward_id, outward_id) IS NOT NULL AND status <> 'reversed';
CREATE TABLE labour_payment (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  party_id uuid NOT NULL REFERENCES labour_party,
  payment_date date NOT NULL,
  amount numeric(12,2) NOT NULL CHECK (amount > 0),
  method text NOT NULL CHECK (method IN ('cash','upi','bank','cheque')),
  idempotency_key uuid NOT NULL UNIQUE
);

CREATE TABLE backup_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  started_at timestamptz NOT NULL DEFAULT now(),
  finished_at timestamptz,
  trigger_type text NOT NULL CHECK (trigger_type IN ('manual','scheduled','safety')),
  file_path text,
  size_bytes bigint,
  sha256 bytea,
  status text NOT NULL CHECK (status IN ('running','verified','failed','expired')),
  error_message text
);
CREATE TABLE data_migration (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  direction text NOT NULL CHECK (direction IN ('local_to_cloud','cloud_to_local')),
  status text NOT NULL CHECK (status IN ('planned','testing','exporting','importing','verifying','switched','failed','rolled_back')),
  report jsonb,
  started_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE report_job (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  report_code text NOT NULL,
  parameters jsonb NOT NULL,
  format text NOT NULL CHECK (format IN ('pdf','xlsx')),
  status text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','running','ready','failed','cancelled','expired')),
  progress smallint NOT NULL DEFAULT 0 CHECK (progress BETWEEN 0 AND 100),
  file_path text,
  requested_by uuid NOT NULL REFERENCES app_user,
  created_at timestamptz NOT NULL DEFAULT now()
);
