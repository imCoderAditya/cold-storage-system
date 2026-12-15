# Database schema

Generated from the migrated database by `database/scripts/generate_schema_docs.py`. 60 tables.

## account

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| code | text | no |
| name | text | no |
| account_type | text | no |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((account_type = ANY (ARRAY['asset'::text, 'liability'::text, 'equity'::text, 'income'::text, 'expense'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, code)`

## advance

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| season_id | uuid | no |
| advance_no | text | no |
| farmer_id | uuid | no |
| requested_amount | numeric(14,2) | no |
| approved_amount | numeric(14,2) | yes |
| disbursed_amount | numeric(14,2) | yes |
| disbursed_on | date | yes |
| method | text | yes |
| reference_no | text | yes |
| purpose | text | yes |
| interest_policy_id | uuid | yes |
| policy_snapshot | jsonb | yes |
| status | text | no |
| idempotency_key | uuid | no |
| created_by | uuid | no |
| approved_by | uuid | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((approved_amount > (0)::numeric))`
- `CHECK ((disbursed_amount <= approved_amount))`
- `CHECK (((status = ANY (ARRAY['requested'::text, 'rejected'::text])) OR (approved_amount IS NOT NULL)))`
- `CHECK (((status <> ALL (ARRAY['disbursed'::text, 'partly_repaid'::text, 'settled'::text])) OR ((disbursed_amount IS NOT NULL) AND (disbursed_on IS NOT NULL))))`
- `CHECK ((disbursed_amount > (0)::numeric))`
- `CHECK ((method = ANY (ARRAY['cash'::text, 'upi'::text, 'bank'::text, 'cheque'::text])))`
- `CHECK ((requested_amount > (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['requested'::text, 'approved'::text, 'disbursed'::text, 'partly_repaid'::text, 'settled'::text, 'rejected'::text, 'reversed'::text])))`
- `FOREIGN KEY (approved_by) REFERENCES app_user(id)`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `FOREIGN KEY (interest_policy_id) REFERENCES interest_policy(id)`
- `FOREIGN KEY (season_id) REFERENCES season(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, advance_no)`
- `UNIQUE (idempotency_key)`

Indexes:

- `CREATE INDEX advance_farmer ON public.advance USING btree (farmer_id)`

## advance_transaction

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| advance_id | uuid | no |
| txn_type | text | no |
| amount | numeric(14,2) | no |
| txn_date | date | no |
| idempotency_key | uuid | no |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount <> (0)::numeric))`
- `CHECK (((txn_type = 'reversal'::text) OR ((amount > (0)::numeric) = (txn_type = ANY (ARRAY['disbursement'::text, 'interest'::text])))))`
- `CHECK ((txn_type = ANY (ARRAY['disbursement'::text, 'repayment'::text, 'interest'::text, 'waiver'::text, 'reversal'::text])))`
- `FOREIGN KEY (advance_id) REFERENCES advance(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (idempotency_key)`

Indexes:

- `CREATE UNIQUE INDEX advance_one_disbursement ON public.advance_transaction USING btree (advance_id) WHERE (txn_type = 'disbursement'::text)`

Triggers: `advance_outstanding`, `advance_transaction_append_only`

## app_setting

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | yes |
| user_id | uuid | yes |
| key | text | no |
| value | jsonb | no |
| updated_at | timestamp with time zone | no |
| created_at | timestamp with time zone | no |

Constraints:

- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (user_id) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`
- `UNIQUE NULLS NOT DISTINCT (branch_id, user_id, key)`

## app_user

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| username | citext | no |
| full_name | text | no |
| mobile | text | yes |
| password_hash | text | no |
| must_change_password | boolean | no |
| is_active | boolean | no |
| failed_logins | integer | no |
| locked_until | timestamp with time zone | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((btrim(full_name) <> ''::text))`
- `CHECK ((password_hash ~~ '$argon2id$%'::text))`
- `CHECK (((length((username)::text) >= 3) AND (length((username)::text) <= 50)))`
- `PRIMARY KEY (id)`
- `UNIQUE (username)`

Indexes:

- `CREATE INDEX app_user_name_trgm ON public.app_user USING gin (full_name gin_trgm_ops)`
- `CREATE INDEX app_user_page ON public.app_user USING btree (created_at DESC, id)`

## attachment

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| entity_type | text | no |
| entity_id | uuid | no |
| stored_name | text | no |
| original_name | text | no |
| content_type | text | no |
| size_bytes | bigint | no |
| sha256 | bytea | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((size_bytes > 0))`
- `PRIMARY KEY (id)`
- `UNIQUE (stored_name)`

Indexes:

- `CREATE INDEX attachment_entity ON public.attachment USING btree (entity_type, entity_id)`

## attendance

| Column | Type | Null |
|---|---|---|
| employee_id | uuid | no |
| work_date | date | no |
| mark | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((mark = ANY (ARRAY['present'::text, 'absent'::text, 'half'::text, 'leave'::text])))`
- `FOREIGN KEY (employee_id) REFERENCES employee(id)`
- `PRIMARY KEY (employee_id, work_date)`

## audit_log

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | yes |
| user_id | uuid | yes |
| action | text | no |
| entity_type | text | no |
| entity_id | text | yes |
| old_values | jsonb | yes |
| new_values | jsonb | yes |
| reason | text | yes |
| device_name | text | yes |
| ip_address | inet | yes |
| occurred_at | timestamp with time zone | no |

Constraints:

- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (user_id) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE INDEX audit_log_entity ON public.audit_log USING btree (entity_type, entity_id)`
- `CREATE INDEX audit_log_time ON public.audit_log USING btree (occurred_at DESC, id)`
- `CREATE INDEX audit_log_user ON public.audit_log USING btree (user_id, occurred_at DESC)`

Triggers: `audit_log_append_only`

## backup_history

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| started_at | timestamp with time zone | no |
| finished_at | timestamp with time zone | yes |
| trigger_type | text | no |
| file_path | text | yes |
| size_bytes | bigint | yes |
| sha256 | bytea | yes |
| status | text | no |
| error_message | text | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((status = ANY (ARRAY['running'::text, 'verified'::text, 'failed'::text, 'expired'::text])))`
- `CHECK ((trigger_type = ANY (ARRAY['manual'::text, 'scheduled'::text, 'safety'::text])))`
- `PRIMARY KEY (id)`

## branch

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| code | text | no |
| name | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `PRIMARY KEY (id)`
- `UNIQUE (code)`

## cash_day

| Column | Type | Null |
|---|---|---|
| branch_id | uuid | no |
| business_date | date | no |
| counted_cash | numeric(14,2) | no |
| difference | numeric(14,2) | no |
| difference_reason | text | yes |
| status | text | no |
| closed_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK (((difference = (0)::numeric) OR (difference_reason IS NOT NULL)))`
- `CHECK ((counted_cash >= (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['closed'::text, 'reopened'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (closed_by) REFERENCES app_user(id)`
- `PRIMARY KEY (branch_id, business_date)`

## chamber

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| code | text | no |
| capacity | numeric(14,3) | no |
| status | text | no |
| block_reason | text | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((capacity > (0)::numeric))`
- `CHECK (((status <> 'blocked'::text) OR (block_reason IS NOT NULL)))`
- `CHECK ((status = ANY (ARRAY['active'::text, 'blocked'::text, 'inactive'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, code)`

## chamber_floor

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| chamber_id | uuid | no |
| floor_no | integer | no |
| capacity | numeric(14,3) | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((capacity > (0)::numeric))`
- `FOREIGN KEY (chamber_id) REFERENCES chamber(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (chamber_id, floor_no)`

## charge

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| season_id | uuid | no |
| farmer_id | uuid | no |
| lot_id | uuid | yes |
| outward_id | uuid | yes |
| charge_type | text | no |
| charge_key | text | no |
| quantity | numeric(14,3) | no |
| rate | numeric(12,2) | no |
| periods | integer | no |
| discount | numeric(14,2) | no |
| discount_reason | text | yes |
| amount | numeric(14,2) | no |
| status | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount >= (0)::numeric))`
- `CHECK ((charge_type = ANY (ARRAY['rent'::text, 'loading'::text, 'unloading'::text, 'labour'::text, 'other'::text])))`
- `CHECK (((discount = (0)::numeric) OR (discount_reason IS NOT NULL)))`
- `CHECK ((discount >= (0)::numeric))`
- `CHECK ((periods > 0))`
- `CHECK ((quantity > (0)::numeric))`
- `CHECK ((rate >= (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['calculated'::text, 'billed'::text, 'reversed'::text])))`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `FOREIGN KEY (lot_id) REFERENCES lot(id)`
- `FOREIGN KEY (outward_id) REFERENCES outward(id)`
- `FOREIGN KEY (season_id) REFERENCES season(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE UNIQUE INDEX charge_no_duplicate ON public.charge USING btree (charge_key) WHERE (status <> 'reversed'::text)`
- `CREATE INDEX charge_unbilled ON public.charge USING btree (farmer_id) WHERE (status = 'calculated'::text)`

## company

| Column | Type | Null |
|---|---|---|
| branch_id | uuid | no |
| name | text | no |
| owner_name | text | no |
| registration_no | text | yes |
| address | text | no |
| phone | text | no |
| email | text | yes |
| gst_enabled | boolean | no |
| gstin | text | yes |
| logo_path | text | yes |
| capacity_qty | numeric(14,3) | no |
| capacity_unit | text | no |
| fy_start_month | smallint | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((capacity_qty > (0)::numeric))`
- `CHECK ((capacity_unit = ANY (ARRAY['bag'::text, 'quintal'::text])))`
- `CHECK (((NOT gst_enabled) OR (gstin IS NOT NULL)))`
- `CHECK (((fy_start_month >= 1) AND (fy_start_month <= 12)))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `PRIMARY KEY (branch_id)`

## data_migration

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| direction | text | no |
| status | text | no |
| report | jsonb | yes |
| started_at | timestamp with time zone | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((direction = ANY (ARRAY['local_to_cloud'::text, 'cloud_to_local'::text])))`
- `CHECK ((status = ANY (ARRAY['planned'::text, 'testing'::text, 'exporting'::text, 'importing'::text, 'verifying'::text, 'switched'::text, 'failed'::text, 'rolled_back'::text])))`
- `PRIMARY KEY (id)`

## document_sequence

| Column | Type | Null |
|---|---|---|
| branch_id | uuid | no |
| doc_type | text | no |
| financial_year | text | no |
| last_value | bigint | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `PRIMARY KEY (branch_id, doc_type, financial_year)`

## employee

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| employee_code | text | no |
| name | text | no |
| mobile | text | no |
| designation | text | no |
| joined_on | date | no |
| left_on | date | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((left_on >= joined_on))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, employee_code)`

## employee_advance

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| employee_id | uuid | no |
| amount | numeric(12,2) | no |
| txn_date | date | no |
| salary_payment_id | uuid | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount <> (0)::numeric))`
- `FOREIGN KEY (employee_id) REFERENCES employee(id)`
- `FOREIGN KEY (salary_payment_id) REFERENCES salary_payment(id)`
- `PRIMARY KEY (id)`

## employee_salary

| Column | Type | Null |
|---|---|---|
| employee_id | uuid | no |
| effective_from | date | no |
| monthly_salary | numeric(12,2) | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((monthly_salary >= (0)::numeric))`
- `FOREIGN KEY (employee_id) REFERENCES employee(id)`
- `PRIMARY KEY (employee_id, effective_from)`

## expense

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| voucher_no | text | no |
| expense_date | date | no |
| category_id | uuid | no |
| chamber_id | uuid | yes |
| amount | numeric(14,2) | no |
| payee | text | no |
| method | text | no |
| reference_no | text | yes |
| description | text | yes |
| status | text | no |
| created_by | uuid | no |
| approved_by | uuid | yes |
| idempotency_key | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount > (0)::numeric))`
- `CHECK (((method = 'cash'::text) OR (reference_no IS NOT NULL)))`
- `CHECK (((status <> ALL (ARRAY['approved'::text, 'posted'::text])) OR (approved_by IS NOT NULL)))`
- `CHECK ((method = ANY (ARRAY['cash'::text, 'upi'::text, 'bank'::text, 'cheque'::text])))`
- `CHECK ((status = ANY (ARRAY['draft'::text, 'submitted'::text, 'approved'::text, 'posted'::text, 'rejected'::text, 'reversed'::text])))`
- `FOREIGN KEY (approved_by) REFERENCES app_user(id)`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (category_id) REFERENCES master_item(id)`
- `FOREIGN KEY (chamber_id) REFERENCES chamber(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, voucher_no)`
- `UNIQUE (idempotency_key)`

## farmer

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| farmer_code | text | no |
| name | text | no |
| father_name | text | no |
| mobile | text | no |
| district_id | uuid | no |
| tehsil_id | uuid | no |
| village_id | uuid | no |
| address | text | yes |
| photo_path | text | yes |
| identity_type | text | yes |
| identity_no_encrypted | bytea | yes |
| bank_name | text | yes |
| bank_account_encrypted | bytea | yes |
| ifsc | text | yes |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((btrim(father_name) <> ''::text))`
- `CHECK ((mobile ~ '^[6-9][0-9]{9}$'::text))`
- `CHECK ((btrim(name) <> ''::text))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (district_id) REFERENCES master_item(id)`
- `FOREIGN KEY (tehsil_id) REFERENCES master_item(id)`
- `FOREIGN KEY (village_id) REFERENCES master_item(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, farmer_code)`

Indexes:

- `CREATE INDEX farmer_duplicate ON public.farmer USING btree (mobile, lower(name), lower(father_name), village_id)`
- `CREATE INDEX farmer_mobile ON public.farmer USING btree (mobile)`
- `CREATE INDEX farmer_name_trgm ON public.farmer USING gin (name gin_trgm_ops)`
- `CREATE INDEX farmer_page ON public.farmer USING btree (branch_id, created_at DESC, id)`

## gate_entry

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| season_id | uuid | no |
| gate_no | text | no |
| entry_type | text | no |
| farmer_id | uuid | no |
| vehicle_no | text | yes |
| vehicle_type_id | uuid | yes |
| driver_name | text | yes |
| driver_mobile | text | yes |
| expected_bags | integer | yes |
| status | text | no |
| entry_at | timestamp with time zone | no |
| exit_at | timestamp with time zone | yes |
| cancel_reason | text | yes |
| created_by | uuid | no |
| updated_at | timestamp with time zone | no |
| created_at | timestamp with time zone | no |

Constraints:

- `CHECK (((exit_at IS NULL) OR (exit_at >= entry_at)))`
- `CHECK (((status <> 'cancelled'::text) OR (cancel_reason IS NOT NULL)))`
- `CHECK ((entry_type = ANY (ARRAY['inward'::text, 'outward'::text])))`
- `CHECK ((expected_bags > 0))`
- `CHECK ((status = ANY (ARRAY['inside'::text, 'processing'::text, 'exited'::text, 'cancelled'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `FOREIGN KEY (season_id) REFERENCES season(id)`
- `FOREIGN KEY (vehicle_type_id) REFERENCES master_item(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, gate_no)`

Indexes:

- `CREATE INDEX gate_entry_inside ON public.gate_entry USING btree (vehicle_no) WHERE (status = ANY (ARRAY['inside'::text, 'processing'::text]))`
- `CREATE INDEX gate_entry_page ON public.gate_entry USING btree (branch_id, entry_at DESC, id)`

Triggers: `gate_entry_season`

## interest_policy

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| name | text | no |
| definition | jsonb | no |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `PRIMARY KEY (id)`
- `UNIQUE (name)`

## invoice

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| invoice_no | text | yes |
| farmer_id | uuid | no |
| invoice_date | date | no |
| subtotal | numeric(14,2) | no |
| discount | numeric(14,2) | no |
| tax_code_id | uuid | yes |
| tax_amount | numeric(14,2) | no |
| total | numeric(14,2) | no |
| snapshot | jsonb | yes |
| status | text | no |
| reversal_reason | text | yes |
| idempotency_key | uuid | no |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((discount <= subtotal))`
- `CHECK ((total = ((subtotal - discount) + tax_amount)))`
- `CHECK (((status = 'draft'::text) OR ((invoice_no IS NOT NULL) AND (snapshot IS NOT NULL))))`
- `CHECK (((status <> 'reversed'::text) OR (reversal_reason IS NOT NULL)))`
- `CHECK ((discount >= (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['draft'::text, 'finalized'::text, 'partly_paid'::text, 'paid'::text, 'reversed'::text])))`
- `CHECK ((subtotal >= (0)::numeric))`
- `CHECK ((tax_amount >= (0)::numeric))`
- `CHECK ((total >= (0)::numeric))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `FOREIGN KEY (tax_code_id) REFERENCES tax_code(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, invoice_no)`
- `UNIQUE (idempotency_key)`

Indexes:

- `CREATE INDEX invoice_farmer ON public.invoice USING btree (farmer_id, invoice_date DESC)`
- `CREATE INDEX invoice_open ON public.invoice USING btree (farmer_id) WHERE (status = ANY (ARRAY['finalized'::text, 'partly_paid'::text]))`

Triggers: `invoice_protect`

## invoice_line

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| invoice_id | uuid | no |
| charge_id | uuid | no |
| amount | numeric(14,2) | no |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount >= (0)::numeric))`
- `FOREIGN KEY (charge_id) REFERENCES charge(id)`
- `FOREIGN KEY (invoice_id) REFERENCES invoice(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE UNIQUE INDEX invoice_line_charge_once ON public.invoice_line USING btree (charge_id) WHERE is_active`
- `CREATE INDEX invoice_line_invoice ON public.invoice_line USING btree (invoice_id)`

Triggers: `invoice_line_protect`

## inward

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| season_id | uuid | no |
| inward_no | text | yes |
| inward_date | date | no |
| farmer_id | uuid | no |
| gate_entry_id | uuid | yes |
| weight_slip_id | uuid | yes |
| status | text | no |
| idempotency_key | uuid | no |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK (((status = ANY (ARRAY['draft'::text, 'discarded'::text])) OR (inward_no IS NOT NULL)))`
- `CHECK ((status = ANY (ARRAY['draft'::text, 'posted'::text, 'reversed'::text, 'discarded'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `FOREIGN KEY (gate_entry_id) REFERENCES gate_entry(id)`
- `FOREIGN KEY (season_id) REFERENCES season(id)`
- `FOREIGN KEY (weight_slip_id) REFERENCES weight_slip(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, inward_no)`
- `UNIQUE (idempotency_key)`

Indexes:

- `CREATE INDEX inward_farmer ON public.inward USING btree (farmer_id, inward_date DESC)`
- `CREATE UNIQUE INDEX inward_one_per_slip ON public.inward USING btree (weight_slip_id) WHERE (status = ANY (ARRAY['draft'::text, 'posted'::text]))`
- `CREATE INDEX inward_page ON public.inward USING btree (branch_id, inward_date DESC, id)`

Triggers: `inward_season`

## journal_entry

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| season_id | uuid | yes |
| entry_date | date | no |
| source_type | text | no |
| source_id | uuid | no |
| reverses_id | uuid | yes |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |

Constraints:

- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (reverses_id) REFERENCES journal_entry(id)`
- `FOREIGN KEY (season_id) REFERENCES season(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (reverses_id)`
- `UNIQUE (source_type, source_id)`

Indexes:

- `CREATE INDEX journal_entry_date ON public.journal_entry USING btree (branch_id, entry_date, id)`

Triggers: `journal_entry_append_only`, `journal_entry_balanced`

## journal_line

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| entry_id | uuid | no |
| account_id | uuid | no |
| farmer_id | uuid | yes |
| debit | numeric(14,2) | no |
| credit | numeric(14,2) | no |
| created_at | timestamp with time zone | no |

Constraints:

- `CHECK (((debit > (0)::numeric) <> (credit > (0)::numeric)))`
- `CHECK ((credit >= (0)::numeric))`
- `CHECK ((debit >= (0)::numeric))`
- `FOREIGN KEY (account_id) REFERENCES account(id)`
- `FOREIGN KEY (entry_id) REFERENCES journal_entry(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE INDEX journal_line_account ON public.journal_line USING btree (account_id)`
- `CREATE INDEX journal_line_entry ON public.journal_line USING btree (entry_id)`
- `CREATE INDEX journal_line_farmer ON public.journal_line USING btree (farmer_id) WHERE (farmer_id IS NOT NULL)`

Triggers: `journal_line_append_only`, `journal_line_balanced`

## labour_group_member

| Column | Type | Null |
|---|---|---|
| group_id | uuid | no |
| member_id | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((group_id <> member_id))`
- `FOREIGN KEY (group_id) REFERENCES labour_party(id)`
- `FOREIGN KEY (member_id) REFERENCES labour_party(id)`
- `PRIMARY KEY (group_id, member_id)`

## labour_party

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| party_type | text | no |
| name | text | no |
| mobile | text | yes |
| category_id | uuid | yes |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((party_type = ANY (ARRAY['labourer'::text, 'contractor'::text, 'group'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (category_id) REFERENCES master_item(id)`
- `PRIMARY KEY (id)`

## labour_payment

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| party_id | uuid | no |
| payment_date | date | no |
| amount | numeric(12,2) | no |
| method | text | no |
| idempotency_key | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount > (0)::numeric))`
- `CHECK ((method = ANY (ARRAY['cash'::text, 'upi'::text, 'bank'::text, 'cheque'::text])))`
- `FOREIGN KEY (party_id) REFERENCES labour_party(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (idempotency_key)`

## labour_work

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| party_id | uuid | no |
| work_date | date | no |
| work_type | text | no |
| inward_id | uuid | yes |
| outward_id | uuid | yes |
| bags | integer | no |
| rate_per_bag | numeric(8,2) | no |
| amount | numeric(12,2) | yes |
| status | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((bags > 0))`
- `CHECK ((num_nonnulls(inward_id, outward_id) <= 1))`
- `CHECK ((rate_per_bag > (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['entered'::text, 'approved'::text, 'paid'::text, 'reversed'::text])))`
- `CHECK ((work_type = ANY (ARRAY['loading'::text, 'unloading'::text, 'other'::text])))`
- `FOREIGN KEY (inward_id) REFERENCES inward(id)`
- `FOREIGN KEY (outward_id) REFERENCES outward(id)`
- `FOREIGN KEY (party_id) REFERENCES labour_party(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE UNIQUE INDEX labour_work_no_duplicate ON public.labour_work USING btree (party_id, work_type, COALESCE(inward_id, outward_id)) WHERE ((COALESCE(inward_id, outward_id) IS NOT NULL) AND (status <> 'reversed'::text))`

## leave_request

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| employee_id | uuid | no |
| leave_from | date | no |
| leave_to | date | no |
| leave_type | text | no |
| status | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((leave_to >= leave_from))`
- `CHECK ((status = ANY (ARRAY['requested'::text, 'approved'::text, 'rejected'::text])))`
- `FOREIGN KEY (employee_id) REFERENCES employee(id)`
- `PRIMARY KEY (id)`

## lot

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| inward_id | uuid | no |
| lot_no | text | no |
| variety_id | uuid | no |
| grade_id | uuid | no |
| bag_type_id | uuid | no |
| bags | integer | no |
| net_kg | numeric(12,3) | no |
| rent_plan_id | uuid | no |
| rent_basis | text | no |
| rent_period | text | no |
| rate_snapshot | numeric(12,2) | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((bags > 0))`
- `CHECK ((net_kg > (0)::numeric))`
- `CHECK ((rate_snapshot > (0)::numeric))`
- `CHECK ((rent_basis = ANY (ARRAY['per_bag'::text, 'per_quintal'::text])))`
- `CHECK ((rent_period = ANY (ARRAY['monthly'::text, 'seasonal'::text])))`
- `FOREIGN KEY (bag_type_id) REFERENCES master_item(id)`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (grade_id) REFERENCES master_item(id)`
- `FOREIGN KEY (inward_id) REFERENCES inward(id)`
- `FOREIGN KEY (rent_plan_id) REFERENCES rent_plan(id)`
- `FOREIGN KEY (variety_id) REFERENCES master_item(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, lot_no)`

Indexes:

- `CREATE INDEX lot_inward ON public.lot USING btree (inward_id)`

## master_item

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| master_type | text | no |
| name_en | text | no |
| name_hi | text | yes |
| code | text | yes |
| parent_id | uuid | yes |
| standard_weight_kg | numeric(8,3) | yes |
| tare_weight_kg | numeric(8,3) | yes |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK (((tare_weight_kg IS NULL) OR (standard_weight_kg IS NULL) OR (tare_weight_kg < standard_weight_kg)))`
- `CHECK ((master_type = ANY (ARRAY['variety'::text, 'grade'::text, 'bag_type'::text, 'district'::text, 'tehsil'::text, 'village'::text, 'vehicle_type'::text, 'payment_method'::text, 'expense_category'::text, 'labour_category'::text, 'damage_reason'::text, 'rent_type'::text])))`
- `CHECK ((btrim(name_en) <> ''::text))`
- `CHECK ((standard_weight_kg > (0)::numeric))`
- `CHECK ((tare_weight_kg >= (0)::numeric))`
- `FOREIGN KEY (parent_id) REFERENCES master_item(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE UNIQUE INDEX master_item_code ON public.master_item USING btree (master_type, code) WHERE (code IS NOT NULL)`
- `CREATE UNIQUE INDEX master_item_name ON public.master_item USING btree (master_type, COALESCE(parent_id, '00000000-0000-0000-0000-000000000000'::uuid), lower(name_en))`

## outward

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| season_id | uuid | no |
| outward_no | text | yes |
| outward_date | date | no |
| farmer_id | uuid | no |
| receiver_name | text | no |
| receiver_mobile | text | no |
| receiver_proof | text | yes |
| vehicle_no | text | yes |
| rent_amount | numeric(14,2) | no |
| credit_reason | text | yes |
| credit_authorized_by | uuid | yes |
| status | text | no |
| approved_by | uuid | yes |
| gate_pass_no | text | yes |
| idempotency_key | uuid | no |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK (((status <> ALL (ARRAY['approved'::text, 'posted'::text, 'gate_exited'::text])) OR (approved_by IS NOT NULL)))`
- `CHECK (((credit_reason IS NULL) = (credit_authorized_by IS NULL)))`
- `CHECK ((rent_amount >= (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['draft'::text, 'pending_approval'::text, 'approved'::text, 'posted'::text, 'gate_exited'::text, 'rejected'::text, 'reversed'::text])))`
- `FOREIGN KEY (approved_by) REFERENCES app_user(id)`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (credit_authorized_by) REFERENCES app_user(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `FOREIGN KEY (season_id) REFERENCES season(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, gate_pass_no)`
- `UNIQUE (branch_id, outward_no)`
- `UNIQUE (idempotency_key)`

Indexes:

- `CREATE INDEX outward_farmer ON public.outward USING btree (farmer_id, outward_date DESC)`
- `CREATE INDEX outward_page ON public.outward USING btree (branch_id, outward_date DESC, id)`

Triggers: `outward_season`

## outward_line

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| outward_id | uuid | no |
| lot_id | uuid | no |
| location_id | uuid | no |
| bags | integer | no |
| weight_kg | numeric(12,3) | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((bags > 0))`
- `CHECK ((weight_kg > (0)::numeric))`
- `FOREIGN KEY (location_id) REFERENCES storage_location(id)`
- `FOREIGN KEY (lot_id) REFERENCES lot(id)`
- `FOREIGN KEY (outward_id) REFERENCES outward(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (outward_id, lot_id, location_id)`

## payment

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| receipt_no | text | no |
| farmer_id | uuid | no |
| payment_date | date | no |
| method | text | no |
| amount | numeric(14,2) | no |
| reference_no | text | yes |
| cheque_no | text | yes |
| cheque_date | date | yes |
| cheque_bank | text | yes |
| status | text | no |
| idempotency_key | uuid | no |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount > (0)::numeric))`
- `CHECK (((method <> ALL (ARRAY['upi'::text, 'bank'::text])) OR (reference_no IS NOT NULL)))`
- `CHECK (((method <> 'cheque'::text) OR ((cheque_no IS NOT NULL) AND (cheque_date IS NOT NULL) AND (cheque_bank IS NOT NULL))))`
- `CHECK ((method = ANY (ARRAY['cash'::text, 'upi'::text, 'bank'::text, 'cheque'::text])))`
- `CHECK ((status = ANY (ARRAY['posted'::text, 'pending_clearance'::text, 'cleared'::text, 'bounced'::text, 'reversed'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, receipt_no)`
- `UNIQUE (idempotency_key)`

Indexes:

- `CREATE INDEX payment_farmer ON public.payment USING btree (farmer_id, payment_date DESC)`

## payment_allocation

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| payment_id | uuid | no |
| invoice_id | uuid | no |
| amount | numeric(14,2) | no |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((amount > (0)::numeric))`
- `FOREIGN KEY (invoice_id) REFERENCES invoice(id)`
- `FOREIGN KEY (payment_id) REFERENCES payment(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE INDEX payment_allocation_invoice ON public.payment_allocation USING btree (invoice_id) WHERE is_active`
- `CREATE INDEX payment_allocation_payment ON public.payment_allocation USING btree (payment_id) WHERE is_active`

Triggers: `payment_allocation_check`

## permission

| Column | Type | Null |
|---|---|---|
| code | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `PRIMARY KEY (code)`

## rent_plan

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| season_id | uuid | no |
| name | text | no |
| basis | text | no |
| period | text | no |
| rate | numeric(12,2) | no |
| effective_from | date | no |
| bag_type_id | uuid | yes |
| variety_id | uuid | yes |
| farmer_id | uuid | yes |
| status | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((basis = ANY (ARRAY['per_bag'::text, 'per_quintal'::text])))`
- `CHECK ((period = ANY (ARRAY['monthly'::text, 'seasonal'::text])))`
- `CHECK ((rate > (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['draft'::text, 'active'::text, 'retired'::text])))`
- `FOREIGN KEY (bag_type_id) REFERENCES master_item(id)`
- `FOREIGN KEY (farmer_id) REFERENCES farmer(id)`
- `FOREIGN KEY (season_id) REFERENCES season(id)`
- `FOREIGN KEY (variety_id) REFERENCES master_item(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (season_id, name)`

## report_job

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| report_code | text | no |
| parameters | jsonb | no |
| format | text | no |
| status | text | no |
| progress | smallint | no |
| file_path | text | yes |
| requested_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((format = ANY (ARRAY['pdf'::text, 'xlsx'::text])))`
- `CHECK (((progress >= 0) AND (progress <= 100)))`
- `CHECK ((status = ANY (ARRAY['queued'::text, 'running'::text, 'ready'::text, 'failed'::text, 'cancelled'::text, 'expired'::text])))`
- `FOREIGN KEY (requested_by) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`

## role

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| name | citext | no |
| is_system | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `PRIMARY KEY (id)`
- `UNIQUE (name)`

## role_permission

| Column | Type | Null |
|---|---|---|
| role_id | uuid | no |
| permission_code | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `FOREIGN KEY (permission_code) REFERENCES permission(code)`
- `FOREIGN KEY (role_id) REFERENCES role(id) ON DELETE CASCADE`
- `PRIMARY KEY (role_id, permission_code)`

## salary_payment

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| employee_id | uuid | no |
| salary_month | date | no |
| gross | numeric(12,2) | no |
| advance_recovery | numeric(12,2) | no |
| adjustment | numeric(12,2) | no |
| adjustment_reason | text | yes |
| net | numeric(12,2) | no |
| status | text | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((advance_recovery >= (0)::numeric))`
- `CHECK ((net = ((gross - advance_recovery) + adjustment)))`
- `CHECK (((adjustment = (0)::numeric) OR (adjustment_reason IS NOT NULL)))`
- `CHECK ((gross >= (0)::numeric))`
- `CHECK ((net >= (0)::numeric))`
- `CHECK ((EXTRACT(day FROM salary_month) = (1)::numeric))`
- `CHECK ((status = ANY (ARRAY['calculated'::text, 'approved'::text, 'paid'::text, 'reversed'::text])))`
- `FOREIGN KEY (employee_id) REFERENCES employee(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE UNIQUE INDEX salary_once_per_month ON public.salary_payment USING btree (employee_id, salary_month) WHERE (status <> 'reversed'::text)`

## season

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| name | text | no |
| start_date | date | no |
| end_date | date | no |
| status | text | no |
| is_default | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((end_date > start_date))`
- `CHECK ((status = ANY (ARRAY['planned'::text, 'open'::text, 'closing'::text, 'closed'::text])))`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, name)`

Indexes:

- `CREATE UNIQUE INDEX season_one_default ON public.season USING btree (branch_id) WHERE is_default`

## session

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| user_id | uuid | no |
| family_id | uuid | no |
| refresh_token_hash | bytea | no |
| device_name | text | no |
| ip_address | inet | yes |
| expires_at | timestamp with time zone | no |
| revoked_at | timestamp with time zone | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `FOREIGN KEY (user_id) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (refresh_token_hash)`

Indexes:

- `CREATE INDEX session_by_user ON public.session USING btree (user_id) WHERE (revoked_at IS NULL)`

## stock_adjustment

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| lot_id | uuid | no |
| location_id | uuid | no |
| adjustment_type | text | no |
| bags | integer | no |
| weight_kg | numeric(12,3) | no |
| damage_reason_id | uuid | yes |
| reason | text | no |
| status | text | no |
| requested_by | uuid | no |
| approved_by | uuid | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((adjustment_type = ANY (ARRAY['damage'::text, 'shortage'::text, 'adjust'::text])))`
- `CHECK ((bags <> 0))`
- `CHECK ((status = ANY (ARRAY['requested'::text, 'approved'::text, 'posted'::text, 'rejected'::text])))`
- `FOREIGN KEY (approved_by) REFERENCES app_user(id)`
- `FOREIGN KEY (damage_reason_id) REFERENCES master_item(id)`
- `FOREIGN KEY (location_id) REFERENCES storage_location(id)`
- `FOREIGN KEY (lot_id) REFERENCES lot(id)`
- `FOREIGN KEY (requested_by) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`

## stock_balance

| Column | Type | Null |
|---|---|---|
| lot_id | uuid | no |
| location_id | uuid | no |
| bags | integer | no |
| weight_kg | numeric(14,3) | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((bags >= 0))`
- `CHECK ((weight_kg >= (0)::numeric))`
- `FOREIGN KEY (location_id) REFERENCES storage_location(id)`
- `FOREIGN KEY (lot_id) REFERENCES lot(id)`
- `PRIMARY KEY (lot_id, location_id)`

Indexes:

- `CREATE INDEX stock_balance_location ON public.stock_balance USING btree (location_id) WHERE (bags > 0)`

## stock_movement

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| lot_id | uuid | no |
| location_id | uuid | no |
| movement_type | text | no |
| bags | integer | no |
| weight_kg | numeric(12,3) | no |
| source_type | text | no |
| source_id | uuid | no |
| reason | text | yes |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |

Constraints:

- `CHECK (((bags <> 0) AND ((sign(weight_kg) = (0)::numeric) OR ((sign(weight_kg))::double precision = sign((bags)::double precision)))))`
- `CHECK (((movement_type <> ALL (ARRAY['inward'::text, 'transfer_in'::text, 'opening'::text])) OR (bags > 0)))`
- `CHECK (((movement_type <> ALL (ARRAY['outward'::text, 'transfer_out'::text, 'damage'::text, 'shortage'::text])) OR (bags < 0)))`
- `CHECK ((movement_type = ANY (ARRAY['opening'::text, 'inward'::text, 'outward'::text, 'transfer_in'::text, 'transfer_out'::text, 'damage'::text, 'shortage'::text, 'adjust'::text, 'reversal'::text])))`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (location_id) REFERENCES storage_location(id)`
- `FOREIGN KEY (lot_id) REFERENCES lot(id)`
- `PRIMARY KEY (id)`

Indexes:

- `CREATE INDEX stock_movement_lot ON public.stock_movement USING btree (lot_id, created_at, id)`
- `CREATE INDEX stock_movement_source ON public.stock_movement USING btree (source_type, source_id)`

Triggers: `stock_movement_append_only`, `stock_movement_apply`

## stock_transfer

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| transfer_no | text | yes |
| lot_id | uuid | no |
| source_location_id | uuid | no |
| dest_location_id | uuid | no |
| bags | integer | no |
| weight_kg | numeric(12,3) | no |
| reason | text | no |
| status | text | no |
| idempotency_key | uuid | no |
| created_by | uuid | no |
| approved_by | uuid | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((bags > 0))`
- `CHECK ((source_location_id <> dest_location_id))`
- `CHECK ((btrim(reason) <> ''::text))`
- `CHECK ((status = ANY (ARRAY['draft'::text, 'pending_approval'::text, 'posted'::text, 'rejected'::text, 'reversed'::text])))`
- `CHECK ((weight_kg > (0)::numeric))`
- `FOREIGN KEY (approved_by) REFERENCES app_user(id)`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (dest_location_id) REFERENCES storage_location(id)`
- `FOREIGN KEY (lot_id) REFERENCES lot(id)`
- `FOREIGN KEY (source_location_id) REFERENCES storage_location(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, transfer_no)`
- `UNIQUE (idempotency_key)`

## stock_verification

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| chamber_id | uuid | no |
| status | text | no |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((status = ANY (ARRAY['open'::text, 'counted'::text, 'closed'::text])))`
- `FOREIGN KEY (chamber_id) REFERENCES chamber(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `PRIMARY KEY (id)`

## stock_verification_line

| Column | Type | Null |
|---|---|---|
| verification_id | uuid | no |
| lot_id | uuid | no |
| location_id | uuid | no |
| system_bags | integer | no |
| counted_bags | integer | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((counted_bags >= 0))`
- `FOREIGN KEY (location_id) REFERENCES storage_location(id)`
- `FOREIGN KEY (lot_id) REFERENCES lot(id)`
- `FOREIGN KEY (verification_id) REFERENCES stock_verification(id)`
- `PRIMARY KEY (verification_id, lot_id, location_id)`

## storage_location

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| floor_id | uuid | no |
| code | text | no |
| location_type | text | no |
| capacity | numeric(14,3) | no |
| status | text | no |
| block_reason | text | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((capacity > (0)::numeric))`
- `CHECK (((status <> 'blocked'::text) OR (block_reason IS NOT NULL)))`
- `CHECK ((location_type = ANY (ARRAY['rack'::text, 'stack'::text])))`
- `CHECK ((status = ANY (ARRAY['active'::text, 'blocked'::text, 'inactive'::text])))`
- `FOREIGN KEY (floor_id) REFERENCES chamber_floor(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (floor_id, code)`

## tax_code

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| name | text | no |
| rate_percent | numeric(6,3) | no |
| effective_from | date | no |
| is_active | boolean | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((rate_percent >= (0)::numeric))`
- `PRIMARY KEY (id)`
- `UNIQUE (name, effective_from)`

## temperature_reading

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| chamber_id | uuid | no |
| recorded_at | timestamp with time zone | no |
| temperature_c | numeric(5,2) | no |
| humidity_pct | numeric(5,2) | yes |
| remarks | text | yes |
| supersedes_id | uuid | yes |
| is_breach | boolean | no |
| acknowledged_by | uuid | yes |
| ack_note | text | yes |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK (((humidity_pct >= (0)::numeric) AND (humidity_pct <= (100)::numeric)))`
- `CHECK (((temperature_c >= ('-30'::integer)::numeric) AND (temperature_c <= (60)::numeric)))`
- `FOREIGN KEY (acknowledged_by) REFERENCES app_user(id)`
- `FOREIGN KEY (chamber_id) REFERENCES chamber(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (supersedes_id) REFERENCES temperature_reading(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (supersedes_id)`

Indexes:

- `CREATE INDEX temperature_history ON public.temperature_reading USING btree (chamber_id, recorded_at DESC)`

## temperature_threshold

| Column | Type | Null |
|---|---|---|
| chamber_id | uuid | no |
| min_temp | numeric(5,2) | yes |
| max_temp | numeric(5,2) | yes |
| min_humidity | numeric(5,2) | yes |
| max_humidity | numeric(5,2) | yes |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK ((min_temp < max_temp))`
- `CHECK ((min_humidity < max_humidity))`
- `FOREIGN KEY (chamber_id) REFERENCES chamber(id)`
- `PRIMARY KEY (chamber_id)`

## user_role

| Column | Type | Null |
|---|---|---|
| user_id | uuid | no |
| role_id | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `FOREIGN KEY (role_id) REFERENCES role(id)`
- `FOREIGN KEY (user_id) REFERENCES app_user(id)`
- `PRIMARY KEY (user_id, role_id)`

## weight_slip

| Column | Type | Null |
|---|---|---|
| id | uuid | no |
| branch_id | uuid | no |
| slip_no | text | no |
| version | integer | no |
| gate_entry_id | uuid | no |
| gross_kg | numeric(12,3) | no |
| tare_kg | numeric(12,3) | yes |
| packaging_kg | numeric(12,3) | no |
| net_kg | numeric(12,3) | yes |
| entry_mode | text | no |
| status | text | no |
| correction_reason | text | yes |
| approved_by | uuid | yes |
| weighed_at | timestamp with time zone | no |
| created_by | uuid | no |
| created_at | timestamp with time zone | no |
| updated_at | timestamp with time zone | no |

Constraints:

- `CHECK (((tare_kg IS NULL) OR (((gross_kg - tare_kg) - packaging_kg) > (0)::numeric)))`
- `CHECK (((status = 'pending_tare'::text) OR (status = 'cancelled'::text) OR (tare_kg IS NOT NULL)))`
- `CHECK ((entry_mode = ANY (ARRAY['manual'::text, 'device'::text])))`
- `CHECK ((gross_kg > (0)::numeric))`
- `CHECK ((packaging_kg >= (0)::numeric))`
- `CHECK ((status = ANY (ARRAY['pending_tare'::text, 'completed'::text, 'correction_requested'::text, 'superseded'::text, 'cancelled'::text])))`
- `CHECK ((tare_kg >= (0)::numeric))`
- `FOREIGN KEY (approved_by) REFERENCES app_user(id)`
- `FOREIGN KEY (branch_id) REFERENCES branch(id)`
- `FOREIGN KEY (created_by) REFERENCES app_user(id)`
- `FOREIGN KEY (gate_entry_id) REFERENCES gate_entry(id)`
- `PRIMARY KEY (id)`
- `UNIQUE (branch_id, slip_no, version)`
