# Entity relationship diagrams

Generated from foreign keys. Links to `app_user` and `branch` are shown only in the first diagram.

## Identity and audit

```mermaid
erDiagram
  branch
  app_user
  role
  permission
  role_permission
  user_role
  session
  audit_log
  company
  app_setting
  document_sequence
  app_user ||--o{ app_setting : "user_id"
  branch ||--o{ app_setting : "branch_id"
  app_user ||--o{ audit_log : "user_id"
  branch ||--o{ audit_log : "branch_id"
  branch ||--o{ company : "branch_id"
  branch ||--o{ document_sequence : "branch_id"
  permission ||--o{ role_permission : "permission_code"
  role ||--o{ role_permission : "role_id"
  app_user ||--o{ session : "user_id"
  app_user ||--o{ user_role : "user_id"
  role ||--o{ user_role : "role_id"
```

## Masters, farmers, storage

```mermaid
erDiagram
  master_item
  season
  farmer
  attachment
  chamber
  chamber_floor
  storage_location
  temperature_threshold
  temperature_reading
  chamber ||--o{ chamber_floor : "chamber_id"
  master_item ||--o{ farmer : "district_id"
  master_item ||--o{ farmer : "tehsil_id"
  master_item ||--o{ farmer : "village_id"
  master_item ||--o{ master_item : "parent_id"
  chamber_floor ||--o{ storage_location : "floor_id"
  chamber ||--o{ temperature_reading : "chamber_id"
  temperature_reading ||--o{ temperature_reading : "supersedes_id"
  chamber ||--o{ temperature_threshold : "chamber_id"
```

## Operations and stock

```mermaid
erDiagram
  gate_entry
  weight_slip
  rent_plan
  inward
  lot
  stock_movement
  stock_balance
  stock_adjustment
  stock_verification
  stock_verification_line
  stock_transfer
  outward
  outward_line
  farmer ||--o{ gate_entry : "farmer_id"
  master_item ||--o{ gate_entry : "vehicle_type_id"
  season ||--o{ gate_entry : "season_id"
  farmer ||--o{ inward : "farmer_id"
  gate_entry ||--o{ inward : "gate_entry_id"
  season ||--o{ inward : "season_id"
  weight_slip ||--o{ inward : "weight_slip_id"
  inward ||--o{ lot : "inward_id"
  master_item ||--o{ lot : "bag_type_id"
  master_item ||--o{ lot : "grade_id"
  master_item ||--o{ lot : "variety_id"
  rent_plan ||--o{ lot : "rent_plan_id"
  farmer ||--o{ outward : "farmer_id"
  season ||--o{ outward : "season_id"
  lot ||--o{ outward_line : "lot_id"
  outward ||--o{ outward_line : "outward_id"
  storage_location ||--o{ outward_line : "location_id"
  farmer ||--o{ rent_plan : "farmer_id"
  master_item ||--o{ rent_plan : "bag_type_id"
  master_item ||--o{ rent_plan : "variety_id"
  season ||--o{ rent_plan : "season_id"
  lot ||--o{ stock_adjustment : "lot_id"
  master_item ||--o{ stock_adjustment : "damage_reason_id"
  storage_location ||--o{ stock_adjustment : "location_id"
  lot ||--o{ stock_balance : "lot_id"
  storage_location ||--o{ stock_balance : "location_id"
  lot ||--o{ stock_movement : "lot_id"
  storage_location ||--o{ stock_movement : "location_id"
  lot ||--o{ stock_transfer : "lot_id"
  storage_location ||--o{ stock_transfer : "dest_location_id"
  storage_location ||--o{ stock_transfer : "source_location_id"
  chamber ||--o{ stock_verification : "chamber_id"
  lot ||--o{ stock_verification_line : "lot_id"
  stock_verification ||--o{ stock_verification_line : "verification_id"
  storage_location ||--o{ stock_verification_line : "location_id"
  gate_entry ||--o{ weight_slip : "gate_entry_id"
```

## Finance

```mermaid
erDiagram
  account
  cash_day
  journal_entry
  journal_line
  tax_code
  invoice
  invoice_line
  charge
  payment
  payment_allocation
  interest_policy
  advance
  advance_transaction
  expense
  farmer ||--o{ advance : "farmer_id"
  interest_policy ||--o{ advance : "interest_policy_id"
  season ||--o{ advance : "season_id"
  advance ||--o{ advance_transaction : "advance_id"
  farmer ||--o{ charge : "farmer_id"
  lot ||--o{ charge : "lot_id"
  outward ||--o{ charge : "outward_id"
  season ||--o{ charge : "season_id"
  chamber ||--o{ expense : "chamber_id"
  master_item ||--o{ expense : "category_id"
  farmer ||--o{ invoice : "farmer_id"
  tax_code ||--o{ invoice : "tax_code_id"
  charge ||--o{ invoice_line : "charge_id"
  invoice ||--o{ invoice_line : "invoice_id"
  journal_entry ||--o{ journal_entry : "reverses_id"
  season ||--o{ journal_entry : "season_id"
  account ||--o{ journal_line : "account_id"
  farmer ||--o{ journal_line : "farmer_id"
  journal_entry ||--o{ journal_line : "entry_id"
  farmer ||--o{ payment : "farmer_id"
  invoice ||--o{ payment_allocation : "invoice_id"
  payment ||--o{ payment_allocation : "payment_id"
```

## People, system

```mermaid
erDiagram
  employee
  employee_salary
  attendance
  leave_request
  salary_payment
  employee_advance
  labour_party
  labour_group_member
  labour_work
  labour_payment
  backup_history
  data_migration
  report_job
  employee ||--o{ attendance : "employee_id"
  employee ||--o{ employee_advance : "employee_id"
  salary_payment ||--o{ employee_advance : "salary_payment_id"
  employee ||--o{ employee_salary : "employee_id"
  labour_party ||--o{ labour_group_member : "group_id"
  labour_party ||--o{ labour_group_member : "member_id"
  master_item ||--o{ labour_party : "category_id"
  labour_party ||--o{ labour_payment : "party_id"
  inward ||--o{ labour_work : "inward_id"
  labour_party ||--o{ labour_work : "party_id"
  outward ||--o{ labour_work : "outward_id"
  employee ||--o{ leave_request : "employee_id"
  employee ||--o{ salary_payment : "employee_id"
```
