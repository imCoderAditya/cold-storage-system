# Functional Requirements Document (FRD)
## Potato Cold Storage Management System

## 1. Document control

| Item | Value |
|---|---|
| Document | FRD.md |
| Version | 2.0 |
| Status | **Approved** (pending decisions in section 25 excluded) |
| Date | 15 December 2026 |
| Approver | Owner, approval given in chat on 15-12-2026 |

### 1.1 Version history

| Version | Date | Description | Status |
|---|---|---|---|
| 2.0 | 14-12-2026 | First full FRD prepared from the owner's FRD generation prompt | Draft |
| 2.0 | 15-12-2026 | Owner approval; PD-01, PD-06, PD-09 decided | Approved |

The number 2.0 follows the owner's earlier reference to "FRD Version 2.0". No earlier version was available while preparing this document.

### 1.2 How to read this document

- **Confirmed:** the checkbox requirements (item 25 of each module), the technology stack, the mandatory business rules (BR-01 to BR-17) and the scope. These come from the owner's prompt.
- **Proposed:** field lists, data types, validations, workflows, statuses, permission codes, role defaults and any line marked "proposed". These are analyst design and become requirements only on approval.
- **Pending:** items marked PD-xx (section 25). Nothing depending on them may be coded until decided.
- All checkboxes stay unchecked until implementation **and** testing are complete.

## 2. Introduction
A centralized Windows desktop application to run a potato cold storage: receiving produce, allocating storage, tracking stock, releasing it, charging rent, handling advances and payments, and keeping accounts, staff, labour, temperature and audit records.

## 3. Objectives

| ID | Objective |
|---|---|
| OBJ-01 | Trace every bag from inward to outward by lot and location |
| OBJ-02 | Prevent negative stock and overfilled storage |
| OBJ-03 | Calculate rent and dues consistently from approved terms |
| OBJ-04 | Keep balanced, auditable financial records |
| OBJ-05 | Work fully offline on one or many LAN computers |
| OBJ-06 | Scale to large data volumes and allow later cloud deployment |

## 4. Approved scope
In scope: modules FR-01 to FR-29, offline LAN operation, Hindi and English, single Windows installer, future cloud migration. Out of scope: section 26.

## 5. Stakeholders

| Stakeholder | Interest |
|---|---|
| Owner | Control, dues, profit, data safety |
| Manager | Daily operations and approvals |
| Operator | Fast gate, weighing, inward and outward entry |
| Accountant | Billing, collections, books |
| Farmer (not a system user) | Correct stock, rent and receipts |
| Implementer / support | Installation, upgrades, recovery |

## 6. User roles
- **Owner:** full access; at least one active Owner must exist.
- **Manager:** operations, approvals and most configuration; no restore or database migration.
- **Operator:** day-to-day entry; no approvals or financial configuration.
- **Accountant:** billing, payments, advances, expenses and accounts.
- **Custom:** any combination of permissions.

## 7. Permission matrix (proposed defaults)
F = full, E = view and entry, A = E plus approve/reverse, V = view, – = none.

| Module | Owner | Manager | Operator | Accountant |
|---|---|---|---|---|
| FR-01 Installation | F | – | – | – |
| FR-02 Authentication (others' accounts) | F | E | – | – |
| FR-03 Users and roles | F | V | – | – |
| FR-04 Dashboard | F | F | V (no financial) | V |
| FR-05 Setup | F | V | – | V |
| FR-06 Master data | F | F | V | V |
| FR-07 Farmers | F | A | E | V |
| FR-08 Gate | F | A | E | V |
| FR-09 Weighbridge | F | A | E | V |
| FR-10 Inward | F | A | E | V |
| FR-11 Chambers | F | F | V | V |
| FR-12 Inventory | F | A | V | V |
| FR-13 Transfer | F | A | E | V |
| FR-14 Outward | F | A | E | V |
| FR-15 Rent | F | A | V | V |
| FR-16 Advances | F | A | – | E |
| FR-17 Invoices | F | A | V | E |
| FR-18 Payments | F | A | – | E |
| FR-19 Accounting | F | V | – | E |
| FR-20 Expenses | F | A | E | E |
| FR-21 Staff | F | A | – | E (salary) |
| FR-22 Labour | F | A | E | E |
| FR-23 Temperature | F | F | E | V |
| FR-24 Seasons | F | V | V | V |
| FR-25 Reports | F | F | Operational | Financial |
| FR-26 Audit | F | – | – | – |
| FR-27 Backup/Restore | F | Manual backup | – | – |
| FR-28 DB Migration | F | – | – | – |
| FR-29 Settings | F | Limited | Own preferences | Own preferences |

## 8. Technology constraints (fixed)
Flutter Desktop, Dart, GetX, Dio, Dart Shelf + Shelf Router, PostgreSQL, `postgres` driver, JWT, RBAC, Argon2id, version-controlled SQL migrations, WinSW, Inno Setup, pg_dump, pg_restore, Docker (future). No change without the owner's permission ("Ask First, Change Later"). Charting, PDF, printing and Excel packages named in the master development prompt (`fl_chart`, `pdf`, `printing`, `excel`) require compatibility and licence checks.

## 9. System architecture

```mermaid
flowchart LR
  subgraph Client["Each desktop computer"]
    UI[Flutter screens] --> C[GetX controller] --> R[Repository] --> D[Dio]
  end
  subgraph Server["Main computer"]
    API[Shelf REST API] --> SEC[Auth and permissions] --> SVC[Business services] --> REPO[Repositories] --> POOL[Connection pool] --> DB[(PostgreSQL)]
    BK[Backup service] --> DB
  end
  D -- "HTTPS over LAN" --> API
```

API-first, local-first modular monolith. Flutter never accesses the database. Database credentials exist only on the server.

## 10. Common conventions (apply to every module)
- **Columns:** UUID primary key, branch_id, created_at, updated_at (UTC), created_by, updated_by.
- **Types:** money `numeric(14,2)`, weight `numeric(12,3)` kg, bags `integer`.
- **Validation:** repeated on the server; text trimmed; unknown fields rejected.
- **Common exceptions:** 400 bad request, 401, 403, 404, 409 conflict, 422 validation, 429, 503 maintenance/database unavailable.
- **Concurrency:** version check on edits; row locks for stock, capacity, numbering and money.
- **Idempotency:** every posting request carries an idempotency key.
- **Deletion:** posted transactions are never deleted; reversal only. Soft deletion for unused masters and drafts.
- **Audit:** module item 20 adds to the common rule that every create, change and reversal is logged.
- **Lists:** cursor pagination, server-side search, filter and sort; loading, empty and error states.

## 11. Functional modules
Each module uses the same 25 items. Items 7–10 are combined in one field table (Req: Y = required, N = optional; conditions stated where needed).

### FR-01 — Installation Management

**1. Requirement ID:** FR-01  
**2. Module name:** Installation Management

**3. Objective:** Install, repair, upgrade and remove the system without manual dependency setup or terminal commands.

**4. Description:** One `ColdStorageSetup.exe` offers two modes. *Main computer* installs desktop app, PostgreSQL, compiled Dart backend, WinSW services, firewall rules and backup folders. *Additional computer* installs only the desktop app and connects it to the main computer.

**5. Authorized roles:** Windows administrator (installation); Owner (first-run setup)

**6. Preconditions:** Supported 64-bit Windows · Administrator rights · Free disk space and ports available · LAN for client mode

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| install_mode | enum server/client | Y | One of the two |
| install_dir | path | Y | Local, writable |
| data_dir | path | Y (server) | Local fixed disk, outside install_dir |
| backup_dir | path | Y (server) | Writable; warn if same disk as data_dir |
| api_port | int | Y | 1024–65535, free |
| db_port | int | Y (server) | 1024–65535, free |
| owner_username | text | Y (first run) | 3–50 chars, unique |
| owner_password | secret | Y (first run) | Meets password policy; no default value |
| server_address | host:port | Y (client) | Discovered or typed; must pass health check |

**11. Business rules**

- `FR-01-R1` Database passwords and JWT/encryption keys are generated per installation; no defaults.
- `FR-01-R2` PostgreSQL listens on localhost only; LAN clients reach only the API port.
- `FR-01-R3` Repair, upgrade and uninstall never delete the database, attachments or backups; data removal needs a separate explicit confirmation.
- `FR-01-R4` A verified backup is taken before any upgrade that runs migrations.

**12. Primary workflow:** Run installer → choose mode → pre-checks → (server) install PostgreSQL, create database and restricted user, run migrations, install services, firewall, backup folder → health check → launch → first-run Owner creation. · (client) install app → discover server → test connection and version compatibility → launch.

**13. Alternative workflows**

- Manual server address when discovery fails
- Repair: re-copy binaries, re-register services, keep data
- Upgrade: stop services → backup → replace → migrate → start → health check
- Offline update using a newer installer (FR-29)

**14. Exception scenarios**

- Port in use: ask for another port
- Existing PostgreSQL found: install a separate instance or connect only with approval (PD-18)
- Migration failure: stop, keep previous version and backup, show log
- Insufficient disk or rights: abort before changes

**15. Transaction statuses:** Not installed → Installing → Health check → Installed / Failed / Rolled back

**16. Expected output:** Working installation and an installation log with no secrets.

**17. Reports:** Installation log and health-check result

**18. Printing:** None

**19. Permissions:** `install.run` (Windows admin), `install.first_owner` (first run only, disabled afterwards)

**20. Audit:** Install, repair, upgrade, uninstall with version, machine name, time and result

**21. Dependencies:** FR-27, FR-28, FR-29

**22. Acceptance criteria**

- `FR-01-AC1` Clean Windows machine reaches login screen with no manual steps
- `FR-01-AC2` Services restart automatically after reboot
- `FR-01-AC3` Upgrade preserves record counts and balances

**23. Positive test scenarios**

- `FR-01-TP1` Fresh server install
- `FR-01-TP2` Client discovers server
- `FR-01-TP3` Upgrade with existing data

**24. Negative test scenarios**

- `FR-01-TN1` Occupied port
- `FR-01-TN2` Wrong server address
- `FR-01-TN3` Forced migration failure leaves old data usable

**25. Functional requirements**

- [ ] `FR-01.01` Single ColdStorageSetup.exe installer.
- [ ] `FR-01.02` Main computer installation mode.
- [ ] `FR-01.03` Additional computer installation mode.
- [ ] `FR-01.04` Automatic PostgreSQL installation.
- [ ] `FR-01.05` Automatic database initialization.
- [ ] `FR-01.06` Automatic backend installation.
- [ ] `FR-01.07` Automatic Windows service registration.
- [ ] `FR-01.08` Automatic service startup.
- [ ] `FR-01.09` Server discovery.
- [ ] `FR-01.10` Connection testing.
- [ ] `FR-01.11` Software repair and upgrade.
- [ ] `FR-01.12` Existing data preservation.

### FR-02 — Authentication

**1. Requirement ID:** FR-02  
**2. Module name:** Authentication

**3. Objective:** Allow only verified users and keep sessions secure.

**4. Description:** Username/password login with Argon2id verification, short-lived JWT access token and rotating refresh token, screen lock and lockout.

**5. Authorized roles:** All users; Owner/authorized Manager for reset and activation

**6. Preconditions:** Active account · Server reachable

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| username | text | Y | 3–50, case-insensitive unique |
| password | secret | Y | Policy: minimum length configurable (proposed 8) |
| new_password | secret | Y (change/reset) | Differs from current, meets policy |
| device_name | text | Y | Sent by client |
| remember_device | bool | N | Default false |

**11. Business rules**

- `FR-02-R1` Passwords are stored only as Argon2id hashes.
- `FR-02-R2` Refresh tokens are stored hashed, rotated on every use; reuse of an old token revokes the session family.
- `FR-02-R3` Failed attempts above a configurable limit lock the account for a configurable period.
- `FR-02-R4` Deactivation and password change revoke all sessions.
- `FR-02-R5` Login errors do not reveal whether the username exists.

**12. Primary workflow:** Enter credentials → verify status and hash → issue tokens → record session → load permissions → dashboard.

**13. Alternative workflows**

- Screen lock after idle timeout; password unlocks and keeps unsaved form
- Manual logout revokes refresh token
- Admin reset sets a one-time temporary password that must be changed
- Offline recovery of the last Owner account: method is PD-16

**14. Exception scenarios**

- Wrong credentials (401)
- Locked or inactive (423/403)
- Expired session: return to login
- Server unreachable: clear message, no offline login

**15. Transaction statuses:** Account: Active / Locked / Inactive · Session: Active / Expired / Revoked

**16. Expected output:** Authenticated session and permission set

**17. Reports:** Login history, failed attempts, active sessions

**18. Printing:** None

**19. Permissions:** `auth.reset_password`, `auth.manage_sessions`, `user.activate`

**20. Audit:** Login, logout, failure, lockout, password change/reset, session revocation with device and IP

**21. Dependencies:** FR-03, FR-26, FR-29

**22. Acceptance criteria**

- `FR-02-AC1` Protected APIs reject missing, expired or revoked credentials
- `FR-02-AC2` No password or token appears in logs

**23. Positive test scenarios**

- `FR-02-TP1` Valid login
- `FR-02-TP2` Token refresh
- `FR-02-TP3` Password change

**24. Negative test scenarios**

- `FR-02-TN1` Wrong password until lockout
- `FR-02-TN2` Reused refresh token
- `FR-02-TN3` Deactivated user's live session

**25. Functional requirements**

- [ ] `FR-02.01` Login and logout.
- [ ] `FR-02.02` JWT authentication.
- [ ] `FR-02.03` Refresh token management.
- [ ] `FR-02.04` Password change.
- [ ] `FR-02.05` Password reset.
- [ ] `FR-02.06` Session management.
- [ ] `FR-02.07` Automatic screen lock.
- [ ] `FR-02.08` Failed login protection.
- [ ] `FR-02.09` Account activation and deactivation.

### FR-03 — User and Role Management

**1. Requirement ID:** FR-03  
**2. Module name:** User and Role Management

**3. Objective:** Manage accounts and control access by module and action.

**4. Description:** User profiles, built-in roles (Owner, Manager, Operator, Accountant), custom roles, permission assignment, bulk import and activity history.

**5. Authorized roles:** Owner; Manager if granted

**6. Preconditions:** Caller has user-management permission

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| full_name | text(150) | Y | Unicode, not blank |
| username | citext(50) | Y | Unique |
| mobile | text(15) | N | Valid format |
| role_ids | uuid[] | Y | At least one active role |
| status | enum | Y | Active/Inactive |
| role_name | text(60) | Y (role) | Unique |
| permission_codes | text[] | Y (role) | Known codes only |
| import_file | xlsx/csv | Y (import) | Template columns |

**11. Business rules**

- `FR-03-R1` At least one active Owner must always exist.
- `FR-03-R2` A user cannot grant a permission they do not hold.
- `FR-03-R3` Users are deactivated, never hard-deleted.
- `FR-03-R4` The system must hold 10,00,000 user records with server-side paging.

**12. Primary workflow:** Create user → assign roles → temporary password → first login forces change.

**13. Alternative workflows**

- Create custom role by copying a role
- Bulk import: upload → validate → preview errors → confirm → background job → result file

**14. Exception scenarios**

- Duplicate username (409)
- Removing last Owner blocked
- Partial import failures listed per row

**15. Transaction statuses:** User: Active / Inactive · Import: Uploaded → Validated → Running → Completed / Failed

**16. Expected output:** User or role saved; permissions effective on the user's next request

**17. Reports:** User list, role-permission matrix, user activity history

**18. Printing:** User list and permission matrix (A4)

**19. Permissions:** `user.view`, `user.create`, `user.update`, `user.activate`, `user.import`, `role.manage`

**20. Audit:** Create/update, role and permission changes with old and new values, imports

**21. Dependencies:** FR-02, FR-26

**22. Acceptance criteria**

- `FR-03-AC1` Each API enforces its permission even if the UI is bypassed
- `FR-03-AC2` Search stays within the P95 target on 10,00,000 users

**23. Positive test scenarios**

- `FR-03-TP1` Create custom role and user
- `FR-03-TP2` Import a valid file

**24. Negative test scenarios**

- `FR-03-TN1` Privilege escalation attempt
- `FR-03-TN2` Duplicate username
- `FR-03-TN3` Deactivate last Owner

**25. Functional requirements**

- [ ] `FR-03.01` User registration.
- [ ] `FR-03.02` User profile management.
- [ ] `FR-03.03` Owner role.
- [ ] `FR-03.04` Manager role.
- [ ] `FR-03.05` Operator role.
- [ ] `FR-03.06` Accountant role.
- [ ] `FR-03.07` Custom roles.
- [ ] `FR-03.08` Module-level permissions.
- [ ] `FR-03.09` Action-level permissions.
- [ ] `FR-03.10` Bulk user import.
- [ ] `FR-03.11` User activity history.
- [ ] `FR-03.12` Support one million registered user records.

### FR-04 — Dashboard

**1. Requirement ID:** FR-04  
**2. Module name:** Dashboard

**3. Objective:** Show the current state of the business at a glance.

**4. Description:** Cards, charts and recent activity filtered by season and date, limited to what the user may see.

**5. Authorized roles:** All roles (widgets filtered by permission)

**6. Preconditions:** Logged in; active season configured

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| season_id | uuid | N | Default active season |
| date_from | date | N | ≤ date_to |
| date_to | date | N | Not in future |

**11. Business rules**

- `FR-04-R1` Figures come from posted transactions and ledgers, never from client-side totals.
- `FR-04-R2` "Today" uses the configured business timezone (proposed Asia/Kolkata).
- `FR-04-R3` Financial widgets require financial permission.

**12. Primary workflow:** Open → request summary → show cards and charts → click a card to open the filtered list.

**13. Alternative workflows**

- Change season/date
- Manual refresh; optional auto-refresh

**14. Exception scenarios**

- Widget failure shows its own error and retry; others still load
- No data: empty state

**15. Transaction statuses:** Loading / Ready / Empty / Error

**16. Expected output:** Farmers, current inventory (bags and weight), capacity, occupancy, inward, outward, income, expense, outstanding rent, advances, temperature alerts, recent transactions

**17. Reports:** Links to FR-25 reports

**18. Printing:** Dashboard summary (A4)

**19. Permissions:** `dashboard.view`, `dashboard.view_financial`

**20. Audit:** Export/print only

**21. Dependencies:** FR-07, FR-10 to FR-24

**22. Acceptance criteria**

- `FR-04-AC1` Totals reconcile with the matching reports for the same filters
- `FR-04-AC2` Loads under 2 s on the reference dataset

**23. Positive test scenarios**

- `FR-04-TP1` Season filter
- `FR-04-TP2` Drill-down

**24. Negative test scenarios**

- `FR-04-TN1` Operator requests financial API
- `FR-04-TN2` date_from after date_to

**25. Functional requirements**

- [ ] `FR-04.01` Total farmers.
- [ ] `FR-04.02` Current inventory.
- [ ] `FR-04.03` Available storage capacity.
- [ ] `FR-04.04` Chamber occupancy.
- [ ] `FR-04.05` Daily inward.
- [ ] `FR-04.06` Daily outward.
- [ ] `FR-04.07` Total income.
- [ ] `FR-04.08` Total expenses.
- [ ] `FR-04.09` Outstanding rent.
- [ ] `FR-04.10` Farmer advances.
- [ ] `FR-04.11` Temperature alerts.
- [ ] `FR-04.12` Recent transactions.
- [ ] `FR-04.13` Charts and analytics.
- [ ] `FR-04.14` Season and date filters.

### FR-05 — Cold Storage Setup

**1. Requirement ID:** FR-05  
**2. Module name:** Cold Storage Setup

**3. Objective:** Record the business identity and basic configuration.

**4. Description:** Company and owner details, registration, GST, logo, capacity, financial year, numbering formats; data model is branch-aware.

**5. Authorized roles:** Owner; Manager (view)

**6. Preconditions:** Owner account exists

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| company_name | text(200) | Y | Not blank |
| owner_name | text(150) | Y | Not blank |
| registration_no | text(60) | N | — |
| address | text | Y | — |
| phone | text(15) | Y | Valid |
| email | text | N | Valid |
| gst_enabled | bool | Y | Default false |
| gstin | text(15) | If GST | GSTIN format |
| logo | png/jpg | N | ≤ 2 MB, content checked |
| capacity_qty | numeric(14,3) | Y | > 0 |
| capacity_unit | enum bag/quintal | Y | PD-02 |
| fy_start_month | int | Y | 1–12 (proposed April) |
| receipt_format | text | Y | Includes sequence |
| invoice_format | text | Y | Includes sequence |

**11. Business rules**

- `FR-05-R1` Document numbers are generated by the server, unique per branch, document type and financial year, and never reused.
- `FR-05-R2` Total capacity cannot be set below current stock.
- `FR-05-R3` Every business table carries branch_id; one default branch now.

**12. Primary workflow:** First-run wizard: company → capacity → financial year → numbering → review → save.

**13. Alternative workflows**

- Edit later; changes apply to new documents only, issued documents keep their snapshot

**14. Exception scenarios**

- Invalid GSTIN or image
- Capacity below stock
- Numbering format that could collide

**15. Transaction statuses:** Draft (wizard) / Active

**16. Expected output:** Company configuration used on all documents

**17. Reports:** Company configuration summary

**18. Printing:** Header and logo used on all prints

**19. Permissions:** `setup.view`, `setup.manage`

**20. Audit:** All changes with old and new values

**21. Dependencies:** FR-02, FR-29

**22. Acceptance criteria**

- `FR-05-AC1` Saved details appear on new receipts
- `FR-05-AC2` Parallel document creation never yields duplicate numbers

**23. Positive test scenarios**

- `FR-05-TP1` Complete wizard
- `FR-05-TP2` Change logo

**24. Negative test scenarios**

- `FR-05-TN1` Bad GSTIN
- `FR-05-TN2` Zero capacity

**25. Functional requirements**

- [ ] `FR-05.01` Company profile.
- [ ] `FR-05.02` Owner information.
- [ ] `FR-05.03` Registration details.
- [ ] `FR-05.04` Address and contact details.
- [ ] `FR-05.05` GST configuration.
- [ ] `FR-05.06` Company logo.
- [ ] `FR-05.07` Storage capacity.
- [ ] `FR-05.08` Financial year.
- [ ] `FR-05.09` Receipt numbering.
- [ ] `FR-05.10` Invoice numbering.
- [ ] `FR-05.11` Business settings.
- [ ] `FR-05.12` Future branch expansion support.

### FR-06 — Master Data Management

**1. Requirement ID:** FR-06  
**2. Module name:** Master Data Management

**3. Objective:** Maintain standard lists used by transactions.

**4. Description:** Varieties, grades, bag types and weights, villages, tehsils, districts, vehicle types, payment methods, expense and labour categories, damage reasons, rent types.

**5. Authorized roles:** Owner, Manager; Operator (view)

**6. Preconditions:** Setup complete

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| master_type | enum | Y | Listed types |
| name_en | text(100) | Y | Unique within type and parent |
| name_hi | text(100) | N | Unicode |
| code | text(20) | N | Unique within type |
| parent_id | uuid | For tehsil/village | District → Tehsil → Village |
| standard_weight_kg | numeric(8,3) | Bag type | > 0 |
| tare_weight_kg | numeric(8,3) | Bag type | ≥ 0, < standard |
| is_active | bool | Y | Default true |

**11. Business rules**

- `FR-06-R1` Referenced records cannot be deleted, only deactivated.
- `FR-06-R2` Inactive records stay visible in history and are hidden from new entries.

**12. Primary workflow:** Choose type → search → add/edit → save.

**13. Alternative workflows**

- Quick-add from a transaction form if permitted
- Seed common values that the owner can edit

**14. Exception scenarios**

- Duplicate name (409)
- Delete of referenced record (409)
- Invalid parent

**15. Transaction statuses:** Active / Inactive

**16. Expected output:** Updated master list

**17. Reports:** Master lists

**18. Printing:** A4 list

**19. Permissions:** `master.view`, `master.create`, `master.update`, `master.deactivate`

**20. Audit:** Create, update, deactivate

**21. Dependencies:** FR-05

**22. Acceptance criteria**

- `FR-06-AC1` Every listed master supports create, update, search and deactivate

**23. Positive test scenarios**

- `FR-06-TP1` Add village under tehsil
- `FR-06-TP2` Deactivate unused grade

**24. Negative test scenarios**

- `FR-06-TN1` Duplicate variety
- `FR-06-TN2` Delete used bag type

**25. Functional requirements**

- [ ] `FR-06.01` Potato varieties.
- [ ] `FR-06.02` Potato grades.
- [ ] `FR-06.03` Bag types.
- [ ] `FR-06.04` Bag weights.
- [ ] `FR-06.05` Villages.
- [ ] `FR-06.06` Districts.
- [ ] `FR-06.07` Tehsils.
- [ ] `FR-06.08` Vehicle types.
- [ ] `FR-06.09` Payment methods.
- [ ] `FR-06.10` Expense categories.
- [ ] `FR-06.11` Labour categories.
- [ ] `FR-06.12` Damage reasons.
- [ ] `FR-06.13` Rent types.
- [ ] `FR-06.14` Create, update, search and deactivate master records.
- [ ] `FR-06.15` Prevent deletion of referenced records.

### FR-07 — Farmer Management

**1. Requirement ID:** FR-07  
**2. Module name:** Farmer Management

**3. Objective:** Maintain farmer identity, documents and complete account view.

**4. Description:** Registration, photo, identity and bank details, opening balance, search, duplicate detection, bulk import, per-farmer inventory, ledgers and registration card.

**5. Authorized roles:** Owner, Manager, Operator; Accountant (view, financial)

**6. Preconditions:** Location masters exist

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| farmer_code | text | Auto | Unique, never reused |
| name | text(150) | Y | Not blank |
| father_name | text(150) | Y | Not blank |
| mobile | text(15) | Y | 10-digit Indian mobile; may be shared by family (warn) |
| district_id, tehsil_id, village_id | uuid | Y | Consistent hierarchy |
| address | text(500) | N | — |
| photo | jpg/png | N | ≤ 2 MB |
| identity_type | enum | N | PD-15 |
| identity_no | encrypted text | N | Format by type; masked on screen |
| identity_files | jpg/png/pdf | N | ≤ 5 MB each |
| bank_name, account_no, ifsc | text/encrypted | N | IFSC format |
| opening_balance | numeric(14,2) | N | ≥ 0 |
| opening_balance_type | enum rent_due/advance_due/credit | If balance | Posts to matching ledger |

**11. Business rules**

- `FR-07-R1` Duplicate check on mobile + name + father's name + village; override needs a reason.
- `FR-07-R2` Farmer with transactions cannot be deleted.
- `FR-07-R3` Opening balance is posted once; correction by reversal.
- `FR-07-R4` Balances and stock are derived from ledgers.
- `FR-07-R5` Support 10,00,000 farmers.

**12. Primary workflow:** Search first → enter details → duplicate check → save → code generated → optional card print.

**13. Alternative workflows**

- Bulk import with validation preview
- Edit profile
- Deactivate

**14. Exception scenarios**

- Possible duplicate
- Invalid file type or size
- Import row errors

**15. Transaction statuses:** Active / Inactive

**16. Expected output:** Farmer record with inventory, transaction, payment, advance and ledger tabs

**17. Reports:** Farmer list, farmer ledger, farmer inventory and history

**18. Printing:** Registration card; ledger (A4)

**19. Permissions:** `farmer.view`, `farmer.create`, `farmer.update`, `farmer.import`, `farmer.view_sensitive`, `farmer.opening_balance`

**20. Audit:** Changes with old/new (sensitive values masked), sensitive views, duplicate overrides, imports

**21. Dependencies:** FR-06, FR-19

**22. Acceptance criteria**

- `FR-07-AC1` Search by name, mobile or code within P95 target on 10,00,000 farmers
- `FR-07-AC2` Ledger balance equals sum of entries

**23. Positive test scenarios**

- `FR-07-TP1` Register farmer
- `FR-07-TP2` Import
- `FR-07-TP3` Print card

**24. Negative test scenarios**

- `FR-07-TN1` Duplicate farmer
- `FR-07-TN2` Bad IFSC
- `FR-07-TN3` Delete farmer with stock

**25. Functional requirements**

- [ ] `FR-07.01` Unique farmer ID.
- [ ] `FR-07.02` Farmer registration.
- [ ] `FR-07.03` Farmer name.
- [ ] `FR-07.04` Father's name.
- [ ] `FR-07.05` Mobile number.
- [ ] `FR-07.06` Village, district and tehsil.
- [ ] `FR-07.07` Address.
- [ ] `FR-07.08` Farmer photo.
- [ ] `FR-07.09` Identity documents.
- [ ] `FR-07.10` Bank details.
- [ ] `FR-07.11` Opening balance.
- [ ] `FR-07.12` Farmer search.
- [ ] `FR-07.13` Duplicate farmer detection.
- [ ] `FR-07.14` Bulk farmer import.
- [ ] `FR-07.15` Farmer inventory.
- [ ] `FR-07.16` Farmer transaction history.
- [ ] `FR-07.17` Farmer payment history.
- [ ] `FR-07.18` Farmer advance history.
- [ ] `FR-07.19` Farmer ledger.
- [ ] `FR-07.20` Farmer registration card printing.
- [ ] `FR-07.21` Support one million farmer records.

### FR-08 — Gate Entry Management

**1. Requirement ID:** FR-08  
**2. Module name:** Gate Entry Management

**3. Objective:** Record every vehicle entering and leaving.

**4. Description:** Numbered gate entries for inward and outward vehicles, with slip, status, exit time and gate-pass verification.

**5. Authorized roles:** Operator, Manager, Owner

**6. Preconditions:** Active season

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| gate_no | text | Auto | Unique per FY |
| entry_type | enum inward/outward | Y | — |
| farmer_id | uuid | Y | Active farmer |
| vehicle_no | text(20) | Y | Uppercased, normalized |
| vehicle_type_id | uuid | N | Active |
| driver_name | text(100) | N | — |
| driver_mobile | text(15) | N | Valid |
| expected_bags | int | N | > 0 |
| entry_at | timestamptz | Y | Server time; manual backdate needs permission |
| exit_at | timestamptz | N | ≥ entry_at |
| gate_pass_no | text | Outward exit | Valid unused pass |
| cancel_reason | text | If cancel | Required |

**11. Business rules**

- `FR-08-R1` Warn if the same vehicle is already inside.
- `FR-08-R2` An entry linked to a posted inward/outward cannot be cancelled until that is reversed.
- `FR-08-R3` A gate pass can be used for exit only once.

**12. Primary workflow:** Create entry → print slip → weighing/loading → record exit.

**13. Alternative workflows**

- Entry without vehicle number (hand cart) if permitted
- Outward exit verifies gate pass
- Authorized cancellation

**14. Exception scenarios**

- Invalid or used gate pass
- Cancel blocked by linked transaction

**15. Transaction statuses:** Inside → Processing → Exited; Cancelled

**16. Expected output:** Gate entry and slip

**17. Reports:** Gate register, vehicles inside

**18. Printing:** Entry slip (thermal/A4)

**19. Permissions:** `gate.view`, `gate.create`, `gate.exit`, `gate.cancel`, `gate.backdate`

**20. Audit:** Create, exit, cancel, backdate

**21. Dependencies:** FR-07, FR-14, FR-24

**22. Acceptance criteria**

- `FR-08-AC1` Gate numbers are unique under concurrent entry
- `FR-08-AC2` Used pass cannot exit twice

**23. Positive test scenarios**

- `FR-08-TP1` Inward entry and exit
- `FR-08-TP2` Outward exit with pass

**24. Negative test scenarios**

- `FR-08-TN1` Reused pass
- `FR-08-TN2` Exit before entry time

**25. Functional requirements**

- [ ] `FR-08.01` Automatic gate entry number.
- [ ] `FR-08.02` Farmer selection.
- [ ] `FR-08.03` Vehicle registration number.
- [ ] `FR-08.04` Driver details.
- [ ] `FR-08.05` Expected bag quantity.
- [ ] `FR-08.06` Entry date and time.
- [ ] `FR-08.07` Inward and outward entry types.
- [ ] `FR-08.08` Vehicle status.
- [ ] `FR-08.09` Entry slip printing.
- [ ] `FR-08.10` Exit time.
- [ ] `FR-08.11` Gate pass verification.
- [ ] `FR-08.12` Authorized cancellation.

### FR-09 — Weighbridge Management

**1. Requirement ID:** FR-09  
**2. Module name:** Weighbridge Management

**3. Objective:** Record accurate weights and net weight.

**4. Description:** Manual gross and tare entry with packaging deduction, weight slip, gate link and approved corrections. An interface is reserved for a future digital weighbridge.

**5. Authorized roles:** Operator; Manager (correction approval)

**6. Preconditions:** Open gate entry

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| slip_no | text | Auto | Unique |
| gate_entry_id | uuid | Y | Open entry |
| gross_kg | numeric(12,3) | Y | > 0 |
| tare_kg | numeric(12,3) | Y | ≥ 0, < gross |
| packaging_kg | numeric(12,3) | Y | ≥ 0 |
| net_kg | numeric(12,3) | Calculated | > 0 |
| net_quintal | numeric(12,5) | Calculated | net_kg / 100 |
| weighed_at | timestamptz | Y | Server |
| entry_mode | enum manual/device | Y | manual for now |
| correction_reason | text | If correcting | Required |

**11. Business rules**

- `FR-09-R1` net = gross − tare − packaging; calculated on server.
- `FR-09-R2` A saved slip is not edited; correction creates a new version after approval.
- `FR-09-R3` Approver should differ from requester (proposed).
- `FR-09-R4` A slip cannot be linked to more than one active inward.

**12. Primary workflow:** Select gate entry → gross → tare (after unloading) → packaging → net → save → print.

**13. Alternative workflows**

- Two-stage save: gross first, tare later
- Correction request → approve/reject

**14. Exception scenarios**

- Tare ≥ gross
- Net ≤ 0
- Slip already used

**15. Transaction statuses:** Pending tare → Completed → Correction requested → Superseded; Cancelled

**16. Expected output:** Weight slip

**17. Reports:** Weighbridge register, correction report

**18. Printing:** Weight slip (thermal/A4)

**19. Permissions:** `weigh.view`, `weigh.create`, `weigh.request_correction`, `weigh.approve_correction`

**20. Audit:** All versions, approvals and reasons

**21. Dependencies:** FR-08

**22. Acceptance criteria**

- `FR-09-AC1` Kg and quintal values are exact decimals
- `FR-09-AC2` Old versions remain viewable

**23. Positive test scenarios**

- `FR-09-TP1` Two-stage weighing
- `FR-09-TP2` Approved correction

**24. Negative test scenarios**

- `FR-09-TN1` Tare above gross
- `FR-09-TN2` Self-approval when disallowed

**25. Functional requirements**

- [ ] `FR-09.01` Gross weight.
- [ ] `FR-09.02` Tare weight.
- [ ] `FR-09.03` Packaging weight.
- [ ] `FR-09.04` Automatic net weight calculation.
- [ ] `FR-09.05` Weight in kilograms and quintals.
- [ ] `FR-09.06` Weight slip generation.
- [ ] `FR-09.07` Gate entry linking.
- [ ] `FR-09.08` Weight correction approval.
- [ ] `FR-09.09` Manual weighing entry.
- [ ] `FR-09.10` Future digital weighbridge integration.

### FR-10 — Potato Inward Management

**1. Requirement ID:** FR-10  
**2. Module name:** Potato Inward Management

**3. Objective:** Receive potatoes into storage as traceable lots.

**4. Description:** Inward document with one or more lots, each with variety, grade, bags, weight, location and rent terms; posting updates stock and prints a deposit receipt.

**5. Authorized roles:** Operator; Manager/Owner (reversal, rate override)

**6. Preconditions:** Active farmer and open season · Rent rate configured · Location with free capacity

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| inward_no | text | Auto | Unique per FY |
| farmer_id | uuid | Y | Active |
| season_id | uuid | Y | Open |
| inward_date | date | Y | Within season |
| gate_entry_id | uuid | N (PD-12) | Inward type |
| weight_slip_id | uuid | N (PD-12) | Unused |
| lines.lot_no | text | Auto | Unique |
| lines.variety_id, grade_id, bag_type_id | uuid | Y | Active |
| lines.bags | int | Y | > 0 |
| lines.net_kg | numeric(12,3) | Y | > 0; sum matches slip within tolerance |
| lines.allocations | list (location, bags) | Y | Sum equals line bags |
| lines.rent_plan_id | uuid | Y | Effective plan |
| lines.rate_snapshot | numeric(12,2) | Auto | Stored on lot |
| idempotency_key | uuid | Y | Unique |

**11. Business rules**

- `FR-10-R1` Posting is one database transaction: document, lots, allocations, stock ledger and audit.
- `FR-10-R2` Capacity is validated under row lock at chamber and location level.
- `FR-10-R3` Rent terms are copied to the lot and do not change when the master rate changes.
- `FR-10-R4` Posted inward is never edited; reversal is allowed only if no outward, transfer or billing depends on it, otherwise reverse those first.

**12. Primary workflow:** Select farmer → link gate/weight → add lots → allocate locations → review rent → confirm → post → print receipt.

**13. Alternative workflows**

- Save draft (no stock effect)
- Split one lot over several locations
- Authorized rate override with reason
- Reversal

**14. Exception scenarios**

- Capacity exceeded (409)
- Season closed
- Weight mismatch beyond tolerance
- Duplicate submit returns the original result

**15. Transaction statuses:** Draft → Posted → Reversed; Draft → Discarded

**16. Expected output:** Lots, stock increase, deposit receipt

**17. Reports:** Inward register

**18. Printing:** Deposit receipt (A4/thermal, Hindi/English)

**19. Permissions:** `inward.view`, `inward.create`, `inward.post`, `inward.reverse`, `inward.override_rate`

**20. Audit:** Post, reverse, rate override

**21. Dependencies:** FR-07, FR-09, FR-11, FR-12, FR-15, FR-24

**22. Acceptance criteria**

- `FR-10-AC1` Stock rises by exactly the posted quantity
- `FR-10-AC2` Two clients cannot overfill one location
- `FR-10-AC3` Retry never duplicates

**23. Positive test scenarios**

- `FR-10-TP1` Multi-lot inward
- `FR-10-TP2` Split allocation

**24. Negative test scenarios**

- `FR-10-TN1` Overfill
- `FR-10-TN2` Closed season
- `FR-10-TN3` Reverse after outward

**25. Functional requirements**

- [ ] `FR-10.01` Unique inward number.
- [ ] `FR-10.02` Farmer selection.
- [ ] `FR-10.03` Season selection.
- [ ] `FR-10.04` Gate entry linking.
- [ ] `FR-10.05` Weight slip linking.
- [ ] `FR-10.06` Potato variety.
- [ ] `FR-10.07` Potato grade.
- [ ] `FR-10.08` Bag quantity.
- [ ] `FR-10.09` Net weight.
- [ ] `FR-10.10` Bag type.
- [ ] `FR-10.11` Automatic lot number.
- [ ] `FR-10.12` Chamber allocation.
- [ ] `FR-10.13` Floor allocation.
- [ ] `FR-10.14` Rack or stack allocation.
- [ ] `FR-10.15` Rent rate.
- [ ] `FR-10.16` Storage capacity validation.
- [ ] `FR-10.17` Multiple lot inward.
- [ ] `FR-10.18` Automatic inventory update.
- [ ] `FR-10.19` Deposit receipt printing.
- [ ] `FR-10.20` Authorized transaction reversal.

### FR-11 — Chamber Management

**1. Requirement ID:** FR-11  
**2. Module name:** Chamber Management

**3. Objective:** Define the physical storage structure and prevent overfilling.

**4. Description:** Hierarchy Cold Storage → Chamber → Floor → Rack/Stack → Potato Lot, with capacity, occupancy, visual layout and maintenance blocking.

**5. Authorized roles:** Owner, Manager; Operator (view)

**6. Preconditions:** Company capacity configured

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| chamber_code | text(20) | Y | Unique per branch |
| chamber_capacity | numeric(14,3) | Y | > 0, in capacity unit |
| floor_no | int | Y (floor) | Unique in chamber |
| location_code | text(30) | Y | Unique in floor |
| location_type | enum rack/stack | Y | — |
| location_capacity | numeric(14,3) | Y | > 0 |
| status | enum | Y | Active/Blocked/Inactive |
| block_reason | text | If blocked | Required |

**11. Business rules**

- `FR-11-R1` Occupancy never exceeds capacity at any level.
- `FR-11-R2` Sum of child capacities may not exceed the parent capacity (proposed).
- `FR-11-R3` Blocked locations accept no new stock; outward from them stays allowed.
- `FR-11-R4` A location with stock cannot be deactivated.
- `FR-11-R5` Capacity cannot be reduced below occupancy.

**12. Primary workflow:** Create chamber → floors → racks/stacks → set capacities → view layout.

**13. Alternative workflows**

- Bulk-generate locations from a pattern
- Block/unblock for maintenance

**14. Exception scenarios**

- Duplicate code
- Capacity below occupancy
- Deactivate non-empty location

**15. Transaction statuses:** Active / Blocked / Inactive

**16. Expected output:** Structure with live occupied and free quantity

**17. Reports:** Chamber occupancy, farmer-wise and lot-wise chamber inventory

**18. Printing:** Chamber report and layout (A4)

**19. Permissions:** `chamber.view`, `chamber.manage`, `chamber.block`

**20. Audit:** Structure, capacity and block changes

**21. Dependencies:** FR-05, FR-12

**22. Acceptance criteria**

- `FR-11-AC1` Layout matches stock ledger
- `FR-11-AC2` Overcapacity is impossible even with concurrent requests

**23. Positive test scenarios**

- `FR-11-TP1` Build hierarchy
- `FR-11-TP2` Block chamber

**24. Negative test scenarios**

- `FR-11-TN1` Reduce below occupancy
- `FR-11-TN2` Inward to blocked stack

**25. Functional requirements**

- [ ] `FR-11.01` Chamber creation.
- [ ] `FR-11.02` Chamber capacity.
- [ ] `FR-11.03` Floor management.
- [ ] `FR-11.04` Rack management.
- [ ] `FR-11.05` Stack management.
- [ ] `FR-11.06` Storage location management.
- [ ] `FR-11.07` Chamber occupancy.
- [ ] `FR-11.08` Available capacity.
- [ ] `FR-11.09` Farmer-wise chamber inventory.
- [ ] `FR-11.10` Lot-wise chamber inventory.
- [ ] `FR-11.11` Visual chamber layout.
- [ ] `FR-11.12` Maintenance blocking.
- [ ] `FR-11.13` Overcapacity prevention.

### FR-12 — Inventory Management

**1. Requirement ID:** FR-12  
**2. Module name:** Inventory Management

**3. Objective:** Give an accurate, traceable stock position.

**4. Description:** Append-only stock movement ledger with balances per lot and location; views by farmer, lot, chamber, floor, stack, variety and season; opening, damaged, shortage, adjustment and physical verification.

**5. Authorized roles:** All (view); Manager/Owner (adjust, approve)

**6. Preconditions:** Lots exist or opening stock being entered

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| lot_id | uuid | Y | Existing |
| location_id | uuid | Y | Holds the lot |
| movement_type | enum opening/inward/outward/transfer_in/transfer_out/damage/shortage/adjust/reversal | Y | — |
| bags | int (signed) | Y | ≠ 0 |
| weight_kg | numeric(12,3) | Y | Consistent sign |
| damage_reason_id | uuid | If damage | Active |
| reason | text | If adjust | Required |
| counted_bags | int | Verification | ≥ 0 |

**11. Business rules**

- `FR-12-R1` Balance = sum of movements; never below zero (database constraint plus row lock).
- `FR-12-R2` Ledger rows cannot be updated or deleted.
- `FR-12-R3` Current stock = all bags held including damaged; available = current − damaged − reserved (proposed).
- `FR-12-R4` Damage, shortage and adjustment need approval; their rent and compensation effect is PD-07.
- `FR-12-R5` Opening stock is allowed only during go-live or season carry-forward.

**12. Primary workflow:** View/search stock → drill to lot history. · Adjustment: request → approve → post movement.

**13. Alternative workflows**

- Physical verification: freeze list → enter counts → show differences → approve adjustments
- Opening stock import

**14. Exception scenarios**

- Would go negative
- Stock changed since count (recount)
- Closed season

**15. Transaction statuses:** Adjustment: Requested → Approved → Posted / Rejected · Verification: Open → Counted → Closed

**16. Expected output:** Current, available, damaged stock and movement history

**17. Reports:** Inventory (all groupings), damage, shortage, verification variance

**18. Printing:** A4 stock sheets and count sheets

**19. Permissions:** `stock.view`, `stock.adjust_request`, `stock.adjust_approve`, `stock.verify`, `stock.opening`

**20. Audit:** Every adjustment, approval and verification

**21. Dependencies:** FR-10, FR-11, FR-13, FR-14

**22. Acceptance criteria**

- `FR-12-AC1` Ledger sum equals displayed balance for every lot
- `FR-12-AC2` Concurrent releases cannot oversell

**23. Positive test scenarios**

- `FR-12-TP1` Damage posting
- `FR-12-TP2` Verification with variance

**24. Negative test scenarios**

- `FR-12-TN1` Negative adjustment beyond stock
- `FR-12-TN2` Direct edit of ledger rejected

**25. Functional requirements**

- [ ] `FR-12.01` Farmer-wise inventory.
- [ ] `FR-12.02` Lot-wise inventory.
- [ ] `FR-12.03` Chamber-wise inventory.
- [ ] `FR-12.04` Floor-wise inventory.
- [ ] `FR-12.05` Stack-wise inventory.
- [ ] `FR-12.06` Variety-wise inventory.
- [ ] `FR-12.07` Season-wise inventory.
- [ ] `FR-12.08` Opening stock.
- [ ] `FR-12.09` Current stock.
- [ ] `FR-12.10` Available stock.
- [ ] `FR-12.11` Damaged stock.
- [ ] `FR-12.12` Stock shortage.
- [ ] `FR-12.13` Stock adjustment.
- [ ] `FR-12.14` Physical stock verification.
- [ ] `FR-12.15` Stock movement ledger.
- [ ] `FR-12.16` Negative stock prevention.
- [ ] `FR-12.17` Concurrent transaction protection.

### FR-13 — Stock Transfer

**1. Requirement ID:** FR-13  
**2. Module name:** Stock Transfer

**3. Objective:** Move stock internally without changing total inventory.

**4. Description:** Full or partial lot transfer between chambers, floors or stacks with reason and slip.

**5. Authorized roles:** Operator (create); Manager (approve if configured)

**6. Preconditions:** Source has available stock · Destination active and has capacity

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| transfer_no | text | Auto | Unique |
| lot_id | uuid | Y | Has stock |
| source_location_id | uuid | Y | Holds lot |
| dest_location_id | uuid | Y | Differs from source |
| bags | int | Y | 1..available |
| weight_kg | numeric(12,3) | Y | Proportional or entered |
| reason | text | Y | Not blank |
| idempotency_key | uuid | Y | Unique |

**11. Business rules**

- `FR-13-R1` Transfer out and transfer in post in one transaction.
- `FR-13-R2` Lot identity, owner and rent terms do not change.
- `FR-13-R3` Locks are taken in a fixed order to avoid deadlock; deadlock is retried.

**12. Primary workflow:** Select lot and source → destination → quantity → reason → confirm → slip.

**13. Alternative workflows**

- Full-lot transfer
- Approval step
- Reversal by opposite transfer

**14. Exception scenarios**

- Insufficient stock
- Destination full or blocked
- Same source and destination

**15. Transaction statuses:** Draft → Pending approval → Posted → Reversed

**16. Expected output:** Updated locations and transfer slip

**17. Reports:** Stock transfer history

**18. Printing:** Transfer slip

**19. Permissions:** `transfer.view`, `transfer.create`, `transfer.approve`, `transfer.reverse`

**20. Audit:** Post, approve, reverse

**21. Dependencies:** FR-11, FR-12

**22. Acceptance criteria**

- `FR-13-AC1` Total stock identical before and after

**23. Positive test scenarios**

- `FR-13-TP1` Partial transfer
- `FR-13-TP2` Full transfer

**24. Negative test scenarios**

- `FR-13-TN1` Exceed source
- `FR-13-TN2` Overfill destination

**25. Functional requirements**

- [ ] `FR-13.01` Chamber-to-chamber transfer.
- [ ] `FR-13.02` Floor-to-floor transfer.
- [ ] `FR-13.03` Stack-to-stack transfer.
- [ ] `FR-13.04` Full lot transfer.
- [ ] `FR-13.05` Partial lot transfer.
- [ ] `FR-13.06` Source stock validation.
- [ ] `FR-13.07` Destination capacity validation.
- [ ] `FR-13.08` Transfer reason.
- [ ] `FR-13.09` Transfer history.
- [ ] `FR-13.10` Transfer slip.
- [ ] `FR-13.11` Atomic stock updates.

### FR-14 — Potato Outward Management

**1. Requirement ID:** FR-14  
**2. Module name:** Potato Outward Management

**3. Objective:** Release stock to the owner or authorized receiver with dues checked.

**4. Description:** Full, partial and multi-lot release with rent calculation, dues check, approval, automatic deduction, receipt and gate pass.

**5. Authorized roles:** Operator (prepare); Manager/Owner (approve)

**6. Preconditions:** Stock available · Open season or approved carry-forward lot

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| outward_no | text | Auto | Unique |
| farmer_id | uuid | Y | Owner of lots |
| outward_date | date | Y | ≥ lot inward date |
| lines.lot_id, location_id | uuid | Y | Holds stock |
| lines.bags | int | Y | 1..available |
| lines.weight_kg | numeric(12,3) | Y | > 0 |
| gate_entry_id | uuid | N (PD-12) | Open outward entry of the same farmer |
| receiver_name | text(150) | Y | — |
| receiver_mobile | text(15) | Y | Valid |
| receiver_relation_or_proof | text | If not farmer | PD-13 |
| vehicle_no | text(20) | N | Normalized |
| rent_amount | numeric(14,2) | Calculated | From FR-15 |
| credit_reason | text | If dues remain | Required |
| idempotency_key | uuid | Y | Unique |

**11. Business rules**

- `FR-14-R1` Stock is deducted only on posting, under lock.
- `FR-14-R2` Posting requires approval and either full payment or recorded credit authorization (PD-06).
- `FR-14-R3` Rent for a partial release covers only the released quantity and is never charged twice.
- `FR-14-R4` One gate pass per posted outward.
- `FR-14-R5` Approved, unposted quantities are reserved and cannot be released or transferred elsewhere (proposed).
- `FR-14-R6` Money collected before the invoice exists is held as farmer credit and allocated when the invoice is finalized (billing timing: PD-08).

**12. Primary workflow:** Select farmer → lots and quantities → rent preview → dues check → payment or credit → manager approval → post → receipt and gate pass.

**13. Alternative workflows**

- Full release
- Multiple lots
- Credit release
- Reversal (only if gate pass unused, or with goods-return confirmation)

**14. Exception scenarios**

- Insufficient stock
- Approval rejected
- Dues not cleared
- Retry returns original result

**15. Transaction statuses:** Draft → Pending approval → Approved → Posted → Gate-exited; Rejected; Reversed

**16. Expected output:** Stock decrease, rent charge, receipt, gate pass

**17. Reports:** Outward register, credit releases

**18. Printing:** Outward receipt and gate pass

**19. Permissions:** `outward.view`, `outward.create`, `outward.approve`, `outward.credit`, `outward.reverse`

**20. Audit:** Approval, credit authorization, post, reversal

**21. Dependencies:** FR-08, FR-12, FR-15, FR-17, FR-18

**22. Acceptance criteria**

- `FR-14-AC1` Parallel releases of one lot cannot exceed stock
- `FR-14-AC2` Sum of partial rent equals rent of full release under the same dates

**23. Positive test scenarios**

- `FR-14-TP1` Partial then final release
- `FR-14-TP2` Paid release

**24. Negative test scenarios**

- `FR-14-TN1` Release over stock
- `FR-14-TN2` Post without approval
- `FR-14-TN3` Release another farmer's lot

**25. Functional requirements**

- [ ] `FR-14.01` Unique outward number.
- [ ] `FR-14.02` Farmer selection.
- [ ] `FR-14.03` Lot selection.
- [ ] `FR-14.04` Available stock validation.
- [ ] `FR-14.05` Full stock release.
- [ ] `FR-14.06` Partial stock release.
- [ ] `FR-14.07` Multiple lot release.
- [ ] `FR-14.08` Release quantity.
- [ ] `FR-14.09` Release weight.
- [ ] `FR-14.10` Authorized receiver.
- [ ] `FR-14.11` Vehicle details.
- [ ] `FR-14.12` Rent calculation.
- [ ] `FR-14.13` Outstanding payment verification.
- [ ] `FR-14.14` Payment or credit authorization.
- [ ] `FR-14.15` Manager approval.
- [ ] `FR-14.16` Automatic inventory deduction.
- [ ] `FR-14.17` Outward receipt.
- [ ] `FR-14.18` Gate pass generation.

### FR-15 — Rent Management

**1. Requirement ID:** FR-15  
**2. Module name:** Rent Management

**3. Objective:** Calculate storage rent and charges consistently from configured terms.

**4. Description:** Rent plans by basis (per bag / per quintal) and period (monthly / seasonal), season-wise, farmer-specific and lot-wise; loading, unloading, labour and additional charges; discounts.

**5. Authorized roles:** Owner (configure); Manager (discount, farmer rate); Accountant (view)

**6. Preconditions:** Season exists

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| plan_name | text(100) | Y | Unique in season |
| season_id | uuid | Y | Open |
| basis | enum per_bag/per_quintal | Y | — |
| period | enum monthly/seasonal | Y | — |
| rate | numeric(12,2) | Y | > 0 |
| effective_from | date | Y | In season |
| bag_type_id, variety_id | uuid | N | Narrows plan |
| farmer_id | uuid | N | Special approved rate |
| month_rounding | enum | If monthly | PD-03 |
| charge_type | enum loading/unloading/labour/other | Charges | — |
| charge_amount | numeric(12,2) | Charges | ≥ 0 |
| discount_value | numeric(12,2) | N | ≤ gross |
| discount_reason | text | If discount | Required |

**11. Business rules**

- `FR-15-R1` Resolution order (proposed): lot override → farmer rate → season plan by bag type/variety → season default.
- `FR-15-R2` The rate is snapshotted on the lot at inward.
- `FR-15-R3` Each charge has a unique key (lot, release or period, charge type) preventing duplicates.
- `FR-15-R4` Money uses exact decimals; rounding rule is PD-05.
- `FR-15-R5` When rent is billed, and whether any is taken in advance, is PD-08.
- `FR-15-R6` No rate is built into the software.

**12. Primary workflow:** Configure plans → inward snapshots terms → outward or billing run calculates charge → accountant/manager reviews.

**13. Alternative workflows**

- Farmer-specific approved rate
- Monthly accrual run
- Discount with approval

**14. Exception scenarios**

- No applicable plan blocks inward
- Duplicate charge rejected
- Discount above gross

**15. Transaction statuses:** Plan: Draft → Active → Retired · Charge: Calculated → Billed → Reversed

**16. Expected output:** Itemized charge with the formula and rate used

**17. Reports:** Rent report, unbilled charges, discounts

**18. Printing:** Rent calculation sheet

**19. Permissions:** `rent.view`, `rent.configure`, `rent.farmer_rate`, `rent.discount`

**20. Audit:** Rate changes, overrides, discounts

**21. Dependencies:** FR-10, FR-14, FR-17, FR-24

**22. Acceptance criteria**

- `FR-15-AC1` Changing a plan leaves existing lot rates unchanged
- `FR-15-AC2` Approved calculation examples match to the paisa

**23. Positive test scenarios**

- `FR-15-TP1` Per-bag seasonal
- `FR-15-TP2` Per-quintal monthly
- `FR-15-TP3` Partial release

**24. Negative test scenarios**

- `FR-15-TN1` Bill same period twice
- `FR-15-TN2` Negative rate

**25. Functional requirements**

- [ ] `FR-15.01` Per-bag rent.
- [ ] `FR-15.02` Per-quintal rent.
- [ ] `FR-15.03` Monthly rent.
- [ ] `FR-15.04` Seasonal rent.
- [ ] `FR-15.05` Season-wise rent configuration.
- [ ] `FR-15.06` Farmer-specific approved rent.
- [ ] `FR-15.07` Lot-wise rent.
- [ ] `FR-15.08` Loading charges.
- [ ] `FR-15.09` Unloading charges.
- [ ] `FR-15.10` Labour charges.
- [ ] `FR-15.11` Additional charges.
- [ ] `FR-15.12` Discount management.
- [ ] `FR-15.13` Partial outward rent calculation.
- [ ] `FR-15.14` Historical rent preservation.
- [ ] `FR-15.15` Duplicate rent prevention.

### FR-16 — Farmer Advance Management

**1. Requirement ID:** FR-16  
**2. Module name:** Farmer Advance Management

**3. Objective:** Control money advanced to farmers and its recovery.

**4. Description:** Request, approval, disbursement, repayment, configurable interest, settlement, receipt and ledger, separate from rent dues.

**5. Authorized roles:** Accountant (request); Owner/Manager (approve); Accountant (disburse, collect)

**6. Preconditions:** Active farmer; open season

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| advance_no | text | Auto | Unique |
| farmer_id | uuid | Y | Active |
| requested_amount | numeric(14,2) | Y | > 0 |
| approved_amount | numeric(14,2) | On approval | > 0 |
| purpose | text | N | — |
| interest_policy_id | uuid | N | Null means no interest |
| disbursed_on | date | On payout | ≥ approval |
| payment_method_id | uuid | On payout | Active |
| reference_no | text | Non-cash | Required |
| repay_amount | numeric(14,2) | Repayment | > 0, ≤ outstanding |
| idempotency_key | uuid | Y | Unique |

**11. Business rules**

- `FR-16-R1` Advance ledger is separate from rent receivable.
- `FR-16-R2` Interest method, rate and compounding are not assumed (PD-09); default is none.
- `FR-16-R3` Policy is snapshotted at disbursement.
- `FR-16-R4` Cannot disburse twice or more than approved.
- `FR-16-R5` Money lending rules applicable to the business must be confirmed by the owner's adviser.

**12. Primary workflow:** Request → approve → disburse → voucher → repayments → settled.

**13. Alternative workflows**

- Reject
- Partial repayment
- Settlement with waiver (authorized)
- Adjust from farmer's excess payment with consent

**14. Exception scenarios**

- Over-repayment
- Disburse unapproved
- Cancel after disbursement requires reversal

**15. Transaction statuses:** Requested → Approved → Disbursed → Partly repaid → Settled; Rejected; Reversed

**16. Expected output:** Advance, receipt and updated ledger

**17. Reports:** Advance report, outstanding advances, advance ledger

**18. Printing:** Advance receipt and ledger

**19. Permissions:** `advance.view`, `advance.request`, `advance.approve`, `advance.disburse`, `advance.repay`, `advance.settle`, `advance.reverse`

**20. Audit:** All state changes and waivers

**21. Dependencies:** FR-07, FR-18, FR-19

**22. Acceptance criteria**

- `FR-16-AC1` Outstanding = disbursed + posted interest − repayments − approved waivers

**23. Positive test scenarios**

- `FR-16-TP1` Approve, disburse, repay

**24. Negative test scenarios**

- `FR-16-TN1` Repay above outstanding
- `FR-16-TN2` Double disbursement

**25. Functional requirements**

- [ ] `FR-16.01` Advance request.
- [ ] `FR-16.02` Advance approval.
- [ ] `FR-16.03` Advance disbursement.
- [ ] `FR-16.04` Advance repayment.
- [ ] `FR-16.05` Configurable interest policy.
- [ ] `FR-16.06` Outstanding advance.
- [ ] `FR-16.07` Authorized settlement.
- [ ] `FR-16.08` Advance receipt.
- [ ] `FR-16.09` Advance ledger.
- [ ] `FR-16.10` Advance history.

### FR-17 — Billing and Invoice Management

**1. Requirement ID:** FR-17  
**2. Module name:** Billing and Invoice Management

**3. Objective:** Produce accurate, immutable invoices.

**4. Description:** Invoices built from rent and charges with discount and configurable tax, partial billing, PDF, print, history and reversal.

**5. Authorized roles:** Accountant, Manager, Owner

**6. Preconditions:** Unbilled charges exist · Numbering configured

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| invoice_no | text | Auto at finalize | Unique, sequential per FY |
| farmer_id | uuid | Y | — |
| invoice_date | date | Y | Within open period |
| lines | charge references | Y | Unbilled only |
| line_qty, rate, amount | numeric | Y | From charge |
| discount | numeric(14,2) | N | ≤ subtotal |
| tax_code_id | uuid | If tax | Active configuration |
| tax_amount | numeric(14,2) | Calculated | ≥ 0 |
| total | numeric(14,2) | Calculated | ≥ 0 |
| reversal_reason | text | Reversal | Required |

**11. Business rules**

- `FR-17-R1` A charge can be on only one active invoice.
- `FR-17-R2` Finalized invoices are immutable, with company, farmer, rate and tax snapshots.
- `FR-17-R3` Correction is by reversal (credit note) and a new invoice.
- `FR-17-R4` Tax rates are configured, never hardcoded; applicability is PD-10.

**12. Primary workflow:** Select farmer → pick charges → preview → finalize → post accounting → print/PDF.

**13. Alternative workflows**

- Partial billing
- Invoice created at outward
- Reversal

**14. Exception scenarios**

- Charge already billed
- Finalize in closed period
- Reverse invoice with payments (unallocate first)

**15. Transaction statuses:** Draft → Finalized → Partly paid → Paid; Reversed

**16. Expected output:** Invoice and receivable entry

**17. Reports:** Invoice register and history

**18. Printing:** Invoice (A4, thermal summary), Hindi/English, reprint marked "Copy"

**19. Permissions:** `invoice.view`, `invoice.create`, `invoice.finalize`, `invoice.reverse`

**20. Audit:** Finalize, print, reverse

**21. Dependencies:** FR-15, FR-18, FR-19

**22. Acceptance criteria**

- `FR-17-AC1` Invoice total equals lines − discount + tax
- `FR-17-AC2` Finalized row cannot be updated by any API

**23. Positive test scenarios**

- `FR-17-TP1` Partial billing
- `FR-17-TP2` Reversal and reissue

**24. Negative test scenarios**

- `FR-17-TN1` Double billing
- `FR-17-TN2` Edit finalized invoice

**25. Functional requirements**

- [ ] `FR-17.01` Automatic invoice number.
- [ ] `FR-17.02` Storage rent invoice.
- [ ] `FR-17.03` Labour charges.
- [ ] `FR-17.04` Additional charges.
- [ ] `FR-17.05` Discount.
- [ ] `FR-17.06` Configurable taxes.
- [ ] `FR-17.07` Partial billing.
- [ ] `FR-17.08` Invoice PDF.
- [ ] `FR-17.09` Invoice printing.
- [ ] `FR-17.10` Invoice history.
- [ ] `FR-17.11` Authorized invoice reversal.
- [ ] `FR-17.12` Immutable finalized invoices.

### FR-18 — Payment Management

**1. Requirement ID:** FR-18  
**2. Module name:** Payment Management

**3. Objective:** Record money received and allocate it correctly.

**4. Description:** Cash, UPI, bank transfer and cheque recording; full, partial and multi-invoice allocation; excess credit; receipts; reversal; daily collection. No online gateway.

**5. Authorized roles:** Accountant; Operator if granted; Owner/Manager (reversal)

**6. Preconditions:** Farmer exists

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| receipt_no | text | Auto | Unique |
| farmer_id | uuid | Y | — |
| payment_date | date | Y | Open period |
| payment_method_id | uuid | Y | Active master of type cash/upi/bank/cheque |
| amount | numeric(14,2) | Y | > 0 |
| reference_no | text(60) | UPI/bank | Warn/block duplicate |
| cheque_no, cheque_date, bank | text/date | Cheque | Required |
| allocations | (invoice, amount) | N | Sum ≤ amount; each ≤ invoice due |
| idempotency_key | uuid | Y | Unique |

**11. Business rules**

- `FR-18-R1` Unallocated excess is kept as farmer credit.
- `FR-18-R2` Cheque counts as collected only after clearance (proposed).
- `FR-18-R3` Payments are never edited; authorized reversal restores dues.
- `FR-18-R4` UPI/bank entries are records only, not verified with any bank.

**12. Primary workflow:** Select farmer → see dues → enter amount and method → allocate (oldest first by default, proposed) → post → receipt.

**13. Alternative workflows**

- Partial
- Apply credit to a later invoice
- Cheque bounce
- Reversal

**14. Exception scenarios**

- Over-allocation
- Duplicate reference
- Closed period

**15. Transaction statuses:** Posted / Pending clearance / Cleared / Bounced / Reversed

**16. Expected output:** Receipt, updated dues and ledgers

**17. Reports:** Payment history, daily collection, outstanding, farmer credit

**18. Printing:** Payment receipt (thermal/A4)

**19. Permissions:** `payment.view`, `payment.create`, `payment.allocate`, `payment.reverse`

**20. Audit:** Post, allocate, clearance, reversal

**21. Dependencies:** FR-17, FR-19

**22. Acceptance criteria**

- `FR-18-AC1` Retry never creates a second receipt
- `FR-18-AC2` Outstanding = invoices − allocations

**23. Positive test scenarios**

- `FR-18-TP1` One payment over three invoices
- `FR-18-TP2` Excess to credit

**24. Negative test scenarios**

- `FR-18-TN1` Allocate above due
- `FR-18-TN2` Duplicate submit

**25. Functional requirements**

- [ ] `FR-18.01` Cash payment.
- [ ] `FR-18.02` UPI payment recording.
- [ ] `FR-18.03` Bank transfer recording.
- [ ] `FR-18.04` Cheque payment recording.
- [ ] `FR-18.05` Full payment.
- [ ] `FR-18.06` Partial payment.
- [ ] `FR-18.07` Multiple invoice payment allocation.
- [ ] `FR-18.08` Outstanding balance.
- [ ] `FR-18.09` Excess payment adjustment.
- [ ] `FR-18.10` Payment receipt.
- [ ] `FR-18.11` Payment history.
- [ ] `FR-18.12` Authorized payment reversal.
- [ ] `FR-18.13` Daily collection report.

### FR-19 — Accounting Management

**1. Requirement ID:** FR-19  
**2. Module name:** Accounting Management

**3. Objective:** Keep balanced books for supported transactions.

**4. Description:** Chart of accounts, automatic double entry, farmer/cash/bank/income/expense/receivable ledgers, opening balances, cash closing, statement and reconciliation. Not statutory accounting or tax filing.

**5. Authorized roles:** Accountant, Owner; Manager (view)

**6. Preconditions:** Chart of accounts and posting rules configured

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| account_code | text(20) | Y | Unique |
| account_name | text(100) | Y | — |
| account_type | enum asset/liability/equity/income/expense | Y | — |
| entry_date | date | Y | Open period |
| lines.account_id | uuid | Y | Active |
| lines.debit, credit | numeric(14,2) | Y | One side > 0 |
| source_type, source_id | enum/uuid | Auto | Unique per posting |
| closing_date | date | Cash closing | One per branch per day |
| counted_cash | numeric(14,2) | Cash closing | ≥ 0 |
| difference_reason | text | If differs | Required |

**11. Business rules**

- `FR-19-R1` Total debit equals total credit per entry, enforced in the database.
- `FR-19-R2` Entries are immutable; corrections are reversals.
- `FR-19-R3` Posting happens in the same transaction as its source.
- `FR-19-R4` No back-dated posting before a closed day without authorized reopening.

**12. Primary workflow:** Business event → posting rule → journal entry → ledgers. Daily: compare counted cash → record difference → close day.

**13. Alternative workflows**

- Opening balances at go-live
- Manual journal by Owner/Accountant (proposed, PD-17)
- Reconciliation run

**14. Exception scenarios**

- Unbalanced entry
- Missing posting rule blocks source transaction
- Closed day or season

**15. Transaction statuses:** Entry: Posted / Reversed · Day: Open / Closed / Reopened

**16. Expected output:** Ledgers, books and income-expense statement

**17. Reports:** Cash book, bank book, ledgers, income and expense, season summary, reconciliation

**18. Printing:** A4

**19. Permissions:** `account.view`, `account.configure`, `account.journal`, `account.close_day`, `account.reopen`

**20. Audit:** Configuration, manual journals, closing and reopening

**21. Dependencies:** FR-16, FR-17, FR-18, FR-20, FR-21, FR-22

**22. Acceptance criteria**

- `FR-19-AC1` Trial balance always balances
- `FR-19-AC2` Subledger totals equal control accounts

**23. Positive test scenarios**

- `FR-19-TP1` Invoice and payment postings
- `FR-19-TP2` Cash closing

**24. Negative test scenarios**

- `FR-19-TN1` Unbalanced journal
- `FR-19-TN2` Posting into closed day

**25. Functional requirements**

- [ ] `FR-19.01` Chart of accounts.
- [ ] `FR-19.02` Double-entry accounting for supported transactions.
- [ ] `FR-19.03` Farmer ledger.
- [ ] `FR-19.04` Cash book.
- [ ] `FR-19.05` Bank book.
- [ ] `FR-19.06` Income ledger.
- [ ] `FR-19.07` Expense ledger.
- [ ] `FR-19.08` Rent receivable ledger.
- [ ] `FR-19.09` Advance receivable ledger.
- [ ] `FR-19.10` Opening balances.
- [ ] `FR-19.11` Daily cash closing.
- [ ] `FR-19.12` Income and expense statement.
- [ ] `FR-19.13` Financial reconciliation.
- [ ] `FR-19.14` Season-wise financial summary.

### FR-20 — Expense Management

**1. Requirement ID:** FR-20  
**2. Module name:** Expense Management

**3. Objective:** Record, approve and report expenses.

**4. Description:** Electricity, diesel, maintenance, staff, labour, transport, equipment repair, miscellaneous and custom categories with voucher and attachments.

**5. Authorized roles:** Operator/Accountant (enter); Manager/Owner (approve)

**6. Preconditions:** Expense categories and accounts mapped

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| voucher_no | text | Auto | Unique |
| expense_date | date | Y | Open period, not future |
| category_id | uuid | Y | Active |
| amount | numeric(14,2) | Y | > 0 |
| payee | text(150) | Y | — |
| method | enum | Y | — |
| reference_no | text | Non-cash | Required |
| chamber_id | uuid | N | — |
| description | text(500) | N | — |
| attachments | jpg/png/pdf | N | ≤ 5 MB each |
| reversal_reason | text | Reversal | Required |

**11. Business rules**

- `FR-20-R1` Only approved expenses are posted to accounts.
- `FR-20-R2` Salary and labour payments from FR-21/FR-22 appear in expenses automatically and are not entered twice.
- `FR-20-R3` Posted expenses are corrected by reversal.

**12. Primary workflow:** Enter → attach → submit → approve → pay and post → voucher.

**13. Alternative workflows**

- Reject with reason
- Auto-approve below a configurable limit (default off)
- Reversal

**14. Exception scenarios**

- Missing category mapping
- Possible duplicate bill warning
- Closed period

**15. Transaction statuses:** Draft → Submitted → Approved → Posted; Rejected; Reversed

**16. Expected output:** Voucher and accounting entry

**17. Reports:** Expense by category, period, season

**18. Printing:** Expense voucher

**19. Permissions:** `expense.view`, `expense.create`, `expense.approve`, `expense.reverse`

**20. Audit:** Submit, approve, reject, reverse

**21. Dependencies:** FR-06, FR-19

**22. Acceptance criteria**

- `FR-20-AC1` Report total equals expense ledger

**23. Positive test scenarios**

- `FR-20-TP1` Approved diesel expense
- `FR-20-TP2` Reversal

**24. Negative test scenarios**

- `FR-20-TN1` Post unapproved
- `FR-20-TN2` Zero amount

**25. Functional requirements**

- [ ] `FR-20.01` Electricity expenses.
- [ ] `FR-20.02` Diesel expenses.
- [ ] `FR-20.03` Maintenance expenses.
- [ ] `FR-20.04` Staff expenses.
- [ ] `FR-20.05` Labour expenses.
- [ ] `FR-20.06` Transportation expenses.
- [ ] `FR-20.07` Equipment repair expenses.
- [ ] `FR-20.08` Miscellaneous expenses.
- [ ] `FR-20.09` Expense categories.
- [ ] `FR-20.10` Expense entry.
- [ ] `FR-20.11` Expense approval.
- [ ] `FR-20.12` Expense voucher.
- [ ] `FR-20.13` Supporting documents.
- [ ] `FR-20.14` Expense reversal.
- [ ] `FR-20.15` Expense reports.

### FR-21 — Staff Management

**1. Requirement ID:** FR-21  
**2. Module name:** Staff Management

**3. Objective:** Manage employees, attendance, leave and salary.

**4. Description:** Profiles, documents, designation, attendance, leave, salary configuration and payment, employee advances and reports.

**5. Authorized roles:** Owner, Manager; Accountant (salary)

**6. Preconditions:** Setup complete

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| employee_code | text | Auto | Unique |
| name | text(150) | Y | — |
| mobile | text(15) | Y | Valid |
| designation | text(80) | Y | — |
| joined_on | date | Y | — |
| status | enum active/left | Y | left needs date |
| documents | files | N | ≤ 5 MB each |
| attendance_date, mark | date + enum present/absent/half/leave | Y | One per employee per day |
| leave_from, leave_to, type | date/enum | Leave | No overlap |
| monthly_salary | numeric(12,2) | Y | ≥ 0, effective dated |
| salary_month | month | Payment | One final per employee |
| advance_amount | numeric(12,2) | N | > 0 |

**11. Business rules**

- `FR-21-R1` Salary calculation rules (paid leave, half day, overtime) are PD-14.
- `FR-21-R2` Employee advances are separate from farmer advances.
- `FR-21-R3` No salary paid twice for a month.
- `FR-21-R4` Staff are not automatically system users.

**12. Primary workflow:** Register → daily attendance → month-end salary preview → approve → pay → post.

**13. Alternative workflows**

- Leave request and approval
- Advance recovery from salary
- Manual salary adjustment with reason

**14. Exception scenarios**

- Duplicate attendance
- Overlapping leave
- Salary already paid

**15. Transaction statuses:** Employee: Active / Left · Leave: Requested / Approved / Rejected · Salary: Calculated / Approved / Paid / Reversed

**16. Expected output:** Attendance, salary slip, accounting entry

**17. Reports:** Attendance, leave, salary, advances

**18. Printing:** Salary slip

**19. Permissions:** `staff.view`, `staff.manage`, `staff.attendance`, `staff.leave_approve`, `staff.salary_approve`, `staff.salary_pay`

**20. Audit:** Profile and salary changes, approvals, payments

**21. Dependencies:** FR-19, FR-20

**22. Acceptance criteria**

- `FR-21-AC1` Salary slip matches approved rules and attendance

**23. Positive test scenarios**

- `FR-21-TP1` Month salary with advance recovery

**24. Negative test scenarios**

- `FR-21-TN1` Double salary
- `FR-21-TN2` Attendance after leaving date

**25. Functional requirements**

- [ ] `FR-21.01` Employee registration.
- [ ] `FR-21.02` Employee ID.
- [ ] `FR-21.03` Employee profile.
- [ ] `FR-21.04` Designation.
- [ ] `FR-21.05` Employee documents.
- [ ] `FR-21.06` Attendance.
- [ ] `FR-21.07` Leave management.
- [ ] `FR-21.08` Salary configuration.
- [ ] `FR-21.09` Salary payments.
- [ ] `FR-21.10` Employee advances.
- [ ] `FR-21.11` Employee status.
- [ ] `FR-21.12` Salary reports.

### FR-22 — Labour Management

**1. Requirement ID:** FR-22  
**2. Module name:** Labour Management

**3. Objective:** Record labour work and dues.

**4. Description:** Labourers, contractors and groups; loading and unloading work at per-bag rates; daily calculation, payment, outstanding and history.

**5. Authorized roles:** Operator (work entry); Manager (approve); Accountant (pay)

**6. Preconditions:** Labour categories exist

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| party_type | enum labourer/contractor/group | Y | — |
| name | text(150) | Y | — |
| mobile | text(15) | N | Valid |
| group_members | uuid[] | Group | Active |
| work_date | date | Y | Not future |
| work_type | enum loading/unloading/other | Y | — |
| reference | inward/outward id | N | Posted document |
| bags | int | Y | > 0 |
| rate_per_bag | numeric(8,2) | Y | > 0, effective dated |
| amount | numeric(12,2) | Calculated | bags × rate |
| payment_amount | numeric(12,2) | Payment | > 0, ≤ outstanding |

**11. Business rules**

- `FR-22-R1` Same document and work type cannot be paid twice to the same party; split work may not exceed document bags without override.
- `FR-22-R2` Rate is snapshotted on the work entry.
- `FR-22-R3` Labour cost paid by the business and labour charges billed to farmers are separate amounts.

**12. Primary workflow:** Enter work → approve → accumulate dues → pay → voucher.

**13. Alternative workflows**

- Partial payment
- Work not linked to a document
- Reversal

**14. Exception scenarios**

- Bags exceed linked document
- Overpayment

**15. Transaction statuses:** Work: Entered → Approved → Paid / Reversed

**16. Expected output:** Work ledger and dues

**17. Reports:** Daily work, dues, payment history

**18. Printing:** Payment voucher, work sheet

**19. Permissions:** `labour.view`, `labour.create`, `labour.approve`, `labour.pay`

**20. Audit:** Rates, approvals, payments, reversals

**21. Dependencies:** FR-10, FR-14, FR-19, FR-20

**22. Acceptance criteria**

- `FR-22-AC1` Dues = approved work − payments

**23. Positive test scenarios**

- `FR-22-TP1` Loading work and payment

**24. Negative test scenarios**

- `FR-22-TN1` Pay above dues
- `FR-22-TN2` Duplicate work entry

**25. Functional requirements**

- [ ] `FR-22.01` Labour registration.
- [ ] `FR-22.02` Contractor registration.
- [ ] `FR-22.03` Labour group management.
- [ ] `FR-22.04` Loading work.
- [ ] `FR-22.05` Unloading work.
- [ ] `FR-22.06` Per-bag labour rate.
- [ ] `FR-22.07` Daily work calculation.
- [ ] `FR-22.08` Labour payment.
- [ ] `FR-22.09` Outstanding labour dues.
- [ ] `FR-22.10` Labour history.
- [ ] `FR-22.11` Labour reports.

### FR-23 — Temperature Management

**1. Requirement ID:** FR-23  
**2. Module name:** Temperature Management

**3. Objective:** Record chamber temperature and humidity and highlight abnormal values.

**4. Description:** Manual readings, configurable thresholds, alerts, history and charts; sensor integration reserved for later. No machinery control.

**5. Authorized roles:** Operator (record); Manager/Owner (configure, acknowledge)

**6. Preconditions:** Chambers exist

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| chamber_id | uuid | Y | Active |
| recorded_at | timestamptz | Y | Not future |
| temperature_c | numeric(5,2) | Y | Plausible range −30 to 60 |
| humidity_pct | numeric(5,2) | N | 0–100 |
| remarks | text(300) | N | — |
| min_temp, max_temp | numeric(5,2) | Config | min < max |
| min_humidity, max_humidity | numeric(5,2) | Config | min < max |
| ack_note | text | Acknowledge | Required |

**11. Business rules**

- `FR-23-R1` Thresholds are set by the owner; none are assumed.
- `FR-23-R2` Readings are corrected by a new entry that supersedes the old one.
- `FR-23-R3` Alerts are raised only for recorded readings; manual entry gives no real-time protection.

**12. Primary workflow:** Record → compare thresholds → alert on dashboard → acknowledge with action note.

**13. Alternative workflows**

- Bulk entry for all chambers
- Reminder when a reading is overdue (proposed)

**14. Exception scenarios**

- Implausible value
- No threshold configured (no alert, shown as such)

**15. Transaction statuses:** Alert: Open → Acknowledged

**16. Expected output:** Reading history, charts, alerts

**17. Reports:** Temperature history and breaches

**18. Printing:** A4 chamber log

**19. Permissions:** `temp.view`, `temp.record`, `temp.configure`, `temp.acknowledge`

**20. Audit:** Corrections, threshold changes, acknowledgements

**21. Dependencies:** FR-11, FR-04

**22. Acceptance criteria**

- `FR-23-AC1` Breach appears on dashboard on next refresh

**23. Positive test scenarios**

- `FR-23-TP1` Normal and breach readings

**24. Negative test scenarios**

- `FR-23-TN1` Humidity 120
- `FR-23-TN2` Future timestamp

**25. Functional requirements**

- [ ] `FR-23.01` Chamber-wise temperature recording.
- [ ] `FR-23.02` Manual temperature entry.
- [ ] `FR-23.03` Humidity recording.
- [ ] `FR-23.04` Configurable temperature thresholds.
- [ ] `FR-23.05` Abnormal recorded temperature alerts.
- [ ] `FR-23.06` Temperature history.
- [ ] `FR-23.07` Temperature charts.
- [ ] `FR-23.08` Future sensor integration support.

### FR-24 — Season Management

**1. Requirement ID:** FR-24  
**2. Module name:** Season Management

**3. Objective:** Separate business by season and protect closed history.

**4. Description:** Create seasons with dates and rent, carry opening stock and balances, close with checks, keep history.

**5. Authorized roles:** Owner (create, close, reopen); Manager (view)

**6. Preconditions:** Setup complete

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| name | text(50) | Y | Unique |
| start_date | date | Y | — |
| end_date | date | Y | > start_date |
| status | enum | Y | Planned/Open/Closing/Closed |
| carry_stock | bool | Closing | Required choice |
| target_season_id | uuid | If carry-forward | Open or planned |
| reopen_reason | text | Reopen | Required |

**11. Business rules**

- `FR-24-R1` Whether two seasons may be open together is PD-11 (proposed: yes, one marked default).
- `FR-24-R2` Closed season accepts no new or changed season transactions.
- `FR-24-R3` Collections against closed-season dues post in the current period.
- `FR-24-R4` Carried stock keeps lot identity and history; rent treatment is PD-04.
- `FR-24-R5` Carry-forward never counts stock or balances twice.

**12. Primary workflow:** Create → open → operate → pre-close checks (drafts, pending approvals, unbilled rent, open cash days) → carry forward → close.

**13. Alternative workflows**

- Keep stock on old lot with continuing rent
- Authorized reopening

**14. Exception scenarios**

- Open drafts block closing
- Overlap warning
- Carry-forward failure rolls back completely

**15. Transaction statuses:** Planned → Open → Closing → Closed (→ Reopened)

**16. Expected output:** Closed season snapshot and opening balances

**17. Reports:** Season report, carry-forward statement

**18. Printing:** A4

**19. Permissions:** `season.view`, `season.create`, `season.close`, `season.reopen`

**20. Audit:** Create, close, reopen, carry-forward totals

**21. Dependencies:** FR-12, FR-15, FR-19

**22. Acceptance criteria**

- `FR-24-AC1` Opening totals of new season equal carried closing totals
- `FR-24-AC2` Writes to closed season rejected by API

**23. Positive test scenarios**

- `FR-24-TP1` Close with carry-forward

**24. Negative test scenarios**

- `FR-24-TN1` Close with drafts
- `FR-24-TN2` Inward into closed season

**25. Functional requirements**

- [ ] `FR-24.01` Create season.
- [ ] `FR-24.02` Season start date.
- [ ] `FR-24.03` Season end date.
- [ ] `FR-24.04` Season-wise rent.
- [ ] `FR-24.05` Opening inventory.
- [ ] `FR-24.06` Opening financial balances.
- [ ] `FR-24.07` Season-wise transactions.
- [ ] `FR-24.08` Season closing.
- [ ] `FR-24.09` Stock carry-forward.
- [ ] `FR-24.10` Outstanding balance carry-forward.
- [ ] `FR-24.11` Closed season protection.
- [ ] `FR-24.12` Historical season access.

### FR-25 — Reports and Printing

**1. Requirement ID:** FR-25  
**2. Module name:** Reports and Printing

**3. Objective:** Provide accurate printable and exportable reports.

**4. Description:** Twenty-one report types, filters, PDF, Excel, A4, thermal, preview, Hindi/English and background generation.

**5. Authorized roles:** By report permission

**6. Preconditions:** Data exists

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| report_code | enum | Y | Known report |
| season_id | uuid | N | — |
| date_from, date_to | date | N | from ≤ to |
| farmer_id, chamber_id, variety_id | uuid | N | — |
| language | enum en/hi | Y | Default user setting |
| format | enum screen/pdf/xlsx/print | Y | — |
| paper | enum a4/thermal58/thermal80 | Print | PD-19 |

**11. Business rules**

- `FR-25-R1` Large reports run as background jobs with progress and cancel.
- `FR-25-R2` Exports are streamed; the threshold for background mode is configurable.
- `FR-25-R3` Excel sheets hold at most 1,048,576 rows, so larger output is split.
- `FR-25-R4` Totals use server calculations.
- `FR-25-R5` Users only see data they are permitted to view.

**12. Primary workflow:** Choose report → filters → preview (paged) → export or print.

**13. Alternative workflows**

- Background job → notification → download
- Reprint

**14. Exception scenarios**

- Printer unavailable (keep PDF)
- Job failure with retry
- No data

**15. Transaction statuses:** Queued → Running → Ready / Failed / Cancelled / Expired

**16. Expected output:** Screen view, PDF, XLSX or printed copy

**17. Reports:** Farmer, farmer ledger, gate, weighbridge, inward, outward, inventory, chamber, transfer, damage, rent, payment, outstanding, advance, income, expense, staff, labour, temperature, season, audit

**18. Printing:** A4 reports; thermal receipts; Hindi text rendering must be proven (risk R-01)

**19. Permissions:** `report.<code>.view`, `report.export`

**20. Audit:** Export and print of financial, farmer and audit data

**21. Dependencies:** All transaction modules

**22. Acceptance criteria**

- `FR-25-AC1` Report totals reconcile with ledgers
- `FR-25-AC2` Large export does not freeze UI or exhaust server memory

**23. Positive test scenarios**

- `FR-25-TP1` PDF in Hindi
- `FR-25-TP2` Background export

**24. Negative test scenarios**

- `FR-25-TN1` Unauthorized report
- `FR-25-TN2` Invalid range

**25. Functional requirements**

- [ ] `FR-25.01` Farmer report.
- [ ] `FR-25.02` Farmer ledger.
- [ ] `FR-25.03` Gate entry report.
- [ ] `FR-25.04` Weighbridge report.
- [ ] `FR-25.05` Inward report.
- [ ] `FR-25.06` Outward report.
- [ ] `FR-25.07` Inventory report.
- [ ] `FR-25.08` Chamber report.
- [ ] `FR-25.09` Stock transfer report.
- [ ] `FR-25.10` Damage report.
- [ ] `FR-25.11` Rent report.
- [ ] `FR-25.12` Payment report.
- [ ] `FR-25.13` Outstanding report.
- [ ] `FR-25.14` Advance report.
- [ ] `FR-25.15` Income report.
- [ ] `FR-25.16` Expense report.
- [ ] `FR-25.17` Staff report.
- [ ] `FR-25.18` Labour report.
- [ ] `FR-25.19` Temperature report.
- [ ] `FR-25.20` Season report.
- [ ] `FR-25.21` Audit report.
- [ ] `FR-25.22` PDF export.
- [ ] `FR-25.23` Excel export.
- [ ] `FR-25.24` A4 printing.
- [ ] `FR-25.25` Thermal receipt printing.
- [ ] `FR-25.26` Print preview.
- [ ] `FR-25.27` Hindi and English printing.
- [ ] `FR-25.28` Background processing for large reports.

### FR-26 — Audit Logs

**1. Requirement ID:** FR-26  
**2. Module name:** Audit Logs

**3. Objective:** Keep a protected record of who did what, when and from where.

**4. Description:** Automatic logging of activity, logins, data changes with old/new values, reversals, configuration, backup and restore.

**5. Authorized roles:** Owner; Manager if granted

**6. Preconditions:** None

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| id | uuid | Auto | — |
| user_id | uuid | Auto | Null for system |
| action | text | Auto | Known code |
| entity_type, entity_id | text/uuid | Auto | — |
| old_values, new_values | jsonb | Auto | Secrets excluded, sensitive masked |
| reason | text | Auto | From request |
| device_name, ip_address | text/inet | Auto | — |
| occurred_at | timestamptz | Auto | Server UTC |
| filter_date, filter_user, filter_action | various | N | Valid |

**11. Business rules**

- `FR-26-R1` Append-only; the application database user has no UPDATE or DELETE on audit tables.
- `FR-26-R2` Written in the same transaction as the change.
- `FR-26-R3` A database administrator can still alter data, so tamper evidence (hash chain) is proposed.
- `FR-26-R4` Retention period is PD-20.

**12. Primary workflow:** Event → audit row → authorized search and view.

**13. Alternative workflows**

- Export filtered log
- Archive old partitions

**14. Exception scenarios**

- Audit write failure rolls back the business change

**15. Transaction statuses:** Recorded / Archived

**16. Expected output:** Searchable history

**17. Reports:** Audit report, user activity

**18. Printing:** A4

**19. Permissions:** `audit.view`, `audit.export`

**20. Audit:** Viewing exports of audit data is itself logged

**21. Dependencies:** All modules

**22. Acceptance criteria**

- `FR-26-AC1` Every change listed in this FRD produces a row
- `FR-26-AC2` Update/delete attempts by the app user fail

**23. Positive test scenarios**

- `FR-26-TP1` Trace a reversal

**24. Negative test scenarios**

- `FR-26-TN1` Delete audit row
- `FR-26-TN2` Unauthorized view

**25. Functional requirements**

- [ ] `FR-26.01` User activity logs.
- [ ] `FR-26.02` Login and logout logs.
- [ ] `FR-26.03` Record creation logs.
- [ ] `FR-26.04` Record modification logs.
- [ ] `FR-26.05` Previous and updated values.
- [ ] `FR-26.06` Transaction cancellation logs.
- [ ] `FR-26.07` Stock adjustment logs.
- [ ] `FR-26.08` Payment reversal logs.
- [ ] `FR-26.09` Database configuration logs.
- [ ] `FR-26.10` Backup and restore logs.
- [ ] `FR-26.11` Device information.
- [ ] `FR-26.12` IP address.
- [ ] `FR-26.13` Date and time.
- [ ] `FR-26.14` Audit log protection.

### FR-27 — Backup and Restore

**1. Requirement ID:** FR-27  
**2. Module name:** Backup and Restore

**3. Objective:** Protect data and recover it reliably.

**4. Description:** Manual and scheduled encrypted backups of database and attachments to local and external drives, verification, retention, history and controlled restore.

**5. Authorized roles:** Owner; Manager (manual backup if granted)

**6. Preconditions:** Backup folder and encryption key configured

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| destination | path | Y | Writable |
| external_path | path | N | Writable when connected |
| frequency_hours | int | Y | ≥ 1, default 4 |
| retention_count, retention_days | int | Y | ≥ 1 |
| encryption_passphrase | secret | Y | Minimum 12; not stored in backup |
| backup_id | uuid | Restore | Verified backup |
| confirm_text | text | Restore | Typed confirmation |

**11. Business rules**

- `FR-27-R1` Database dumped with pg_dump (custom format); attachments packaged with a checksum manifest; package encrypted with authenticated encryption.
- `FR-27-R2` A backup counts as successful only after integrity verification.
- `FR-27-R3` Restore takes a safety backup first and runs in maintenance mode.
- `FR-27-R4` Retention never deletes the last good backup.
- `FR-27-R5` A lost passphrase makes backups unrecoverable; owner must keep it offline.

**12. Primary workflow:** Schedule → dump → package → encrypt → verify → copy external → record. · Restore: select → preview → confirm → maintenance → safety backup → restore into new database → verify → switch → resume.

**13. Alternative workflows**

- Manual backup
- Recovery test into isolated database

**14. Exception scenarios**

- External drive missing (local succeeds, warn)
- Disk full
- Wrong passphrase
- Verification or restore failure keeps current database

**15. Transaction statuses:** Backup: Running → Verified / Failed / Expired · Restore: Previewed → Running → Completed / Rolled back

**16. Expected output:** Encrypted backup file and history entry

**17. Reports:** Backup history and failures

**18. Printing:** Backup history (A4)

**19. Permissions:** `backup.create`, `backup.view`, `backup.configure`, `backup.restore`

**20. Audit:** Every backup, restore, setting change

**21. Dependencies:** FR-28, FR-29

**22. Acceptance criteria**

- `FR-27-AC1` Restore into an isolated database reproduces record counts, stock and balances
- `FR-27-AC2` Failure is shown to Owner at next login and on dashboard

**23. Positive test scenarios**

- `FR-27-TP1` Scheduled backup
- `FR-27-TP2` Full restore

**24. Negative test scenarios**

- `FR-27-TN1` Corrupted file
- `FR-27-TN2` Wrong passphrase
- `FR-27-TN3` Restore by Manager

**25. Functional requirements**

- [ ] `FR-27.01` Manual backup.
- [ ] `FR-27.02` Automatic scheduled backup.
- [ ] `FR-27.03` Configurable backup frequency.
- [ ] `FR-27.04` Local backup.
- [ ] `FR-27.05` External drive backup.
- [ ] `FR-27.06` Database backup.
- [ ] `FR-27.07` Document and attachment backup.
- [ ] `FR-27.08` Backup encryption.
- [ ] `FR-27.09` Backup retention.
- [ ] `FR-27.10` Backup integrity verification.
- [ ] `FR-27.11` Backup history.
- [ ] `FR-27.12` Database restore.
- [ ] `FR-27.13` Restore confirmation.
- [ ] `FR-27.14` Maintenance mode.
- [ ] `FR-27.15` Backup failure notification.
- [ ] `FR-27.16` Recovery testing.

### FR-28 — Database Migration

**1. Requirement ID:** FR-28  
**2. Module name:** Database Migration

**3. Objective:** Move and upgrade data safely between databases and versions.

**4. Description:** Versioned SQL schema migrations and guided local↔cloud data migration with verification, progress, logs and rollback.

**5. Authorized roles:** Owner (with server access)

**6. Preconditions:** Verified backup · Target reachable and compatible · Maintenance mode

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| database_url | secret | Y | Valid PostgreSQL URL, never shown in full or logged |
| sslmode | enum | Cloud | verify-full |
| ca_cert_path | path | Cloud if needed | Readable certificate |
| api_base_url | URL | Y (client) | HTTPS |
| direction | enum local_to_cloud/cloud_to_local | Y | — |
| target_empty | bool | Check | Target must be empty |
| schema_version | int | Check | Compatible with application |

**11. Business rules**

- `FR-28-R1` Changing DATABASE_URL does not move data.
- `FR-28-R2` Switch only after record counts, stock balances and financial balances match.
- `FR-28-R3` Source stays unchanged and read-only until the switch is accepted.
- `FR-28-R4` Configuration change needs no recompilation.
- `FR-28-R5` Schema migrations are ordered, checksummed and applied once.

**12. Primary workflow:** Test connection → check versions → maintenance → backup → export → import → migrate attachments → verify → switch → health check → resume.

**13. Alternative workflows**

- Dry run without switching
- Rollback to source
- Schema upgrade during software upgrade

**14. Exception scenarios**

- Version or schema mismatch
- TLS verification failure
- Network interruption (restart from clean target)
- Verification mismatch blocks switch

**15. Transaction statuses:** Planned → Testing → Exporting → Importing → Verifying → Switched; Failed; Rolled back

**16. Expected output:** Migration report and error log

**17. Reports:** Verification report

**18. Printing:** A4 verification report

**19. Permissions:** `database.configure`, `database.migrate`, `database.rollback`

**20. Audit:** Every step, result and configuration change, without secrets

**21. Dependencies:** FR-27, FR-29

**22. Acceptance criteria**

- `FR-28-AC1` Round trip local→cloud→local keeps counts and balances equal

**23. Positive test scenarios**

- `FR-28-TP1` Successful migration
- `FR-28-TP2` Rollback

**24. Negative test scenarios**

- `FR-28-TN1` Invalid certificate
- `FR-28-TN2` Non-empty target
- `FR-28-TN3` Forced mismatch

**25. Functional requirements**

- [ ] `FR-28.01` Configurable DATABASE_URL.
- [ ] `FR-28.02` Secure database credentials.
- [ ] `FR-28.03` Database connection testing.
- [ ] `FR-28.04` PostgreSQL version compatibility.
- [ ] `FR-28.05` Schema compatibility validation.
- [ ] `FR-28.06` Local-to-cloud migration.
- [ ] `FR-28.07` Cloud-to-local migration.
- [ ] `FR-28.08` Database export and import.
- [ ] `FR-28.09` Attachment migration.
- [ ] `FR-28.10` Migration progress.
- [ ] `FR-28.11` Migration error logs.
- [ ] `FR-28.12` Record count verification.
- [ ] `FR-28.13` Inventory balance verification.
- [ ] `FR-28.14` Financial balance verification.
- [ ] `FR-28.15` Migration rollback.
- [ ] `FR-28.16` TLS certificate verification.
- [ ] `FR-28.17` Configurable API base URL.
- [ ] `FR-28.18` Database switching without recompilation.

### FR-29 — System Settings

**1. Requirement ID:** FR-29  
**2. Module name:** System Settings

**3. Objective:** Configure the system from one place.

**4. Description:** Company, language, printer, database, API, backup, invoice, receipt, rent, financial, security and session settings; health, maintenance, version and offline update.

**5. Authorized roles:** Owner; Manager (limited)

**6. Preconditions:** Logged in

**7–10. Input fields, types, required/optional, validations**

| Field | Data type | Req | Validation |
|---|---|---|---|
| language | enum en/hi | Y | Per user |
| theme | enum light/dark/system | Y | Per user |
| printer_name, paper | text/enum | N | Per computer |
| api_base_url | URL | Y | Per computer, health check |
| idle_lock_minutes | int | Y | 1–240 |
| max_failed_logins | int | Y | 3–20 |
| session_days | int | Y | 1–90 |
| maintenance_mode | bool | Y | Owner only |
| update_package | file | N | Signature/checksum verified |

**11. Business rules**

- `FR-29-R1` Settings are scoped global, per computer or per user.
- `FR-29-R2` Secrets are write-only in the UI.
- `FR-29-R3` Maintenance mode blocks business writes and tells connected clients.
- `FR-29-R4` Client and server versions must be compatible.

**12. Primary workflow:** Open category → edit → validate/test → save → apply.

**13. Alternative workflows**

- Test printer or connection
- Offline update via installer

**14. Exception scenarios**

- Invalid value
- Unreachable URL (keep old)
- Unverified update package

**15. Transaction statuses:** Normal / Maintenance

**16. Expected output:** Applied configuration and health status

**17. Reports:** Health status and version information

**18. Printing:** Printer test page

**19. Permissions:** `settings.view`, `settings.manage`, `settings.security`, `settings.maintenance`, `settings.update`

**20. Audit:** All global changes with old/new, secrets excluded

**21. Dependencies:** FR-01, FR-05, FR-27, FR-28

**22. Acceptance criteria**

- `FR-29-AC1` Changes apply without recompilation

**23. Positive test scenarios**

- `FR-29-TP1` Switch to Hindi
- `FR-29-TP2` Enable maintenance

**24. Negative test scenarios**

- `FR-29-TN1` Operator edits security settings
- `FR-29-TN2` Tampered update

**25. Functional requirements**

- [ ] `FR-29.01` Company settings.
- [ ] `FR-29.02` Language settings.
- [ ] `FR-29.03` Printer settings.
- [ ] `FR-29.04` Database settings.
- [ ] `FR-29.05` API server settings.
- [ ] `FR-29.06` Backup settings.
- [ ] `FR-29.07` Invoice settings.
- [ ] `FR-29.08` Receipt settings.
- [ ] `FR-29.09` Rent settings.
- [ ] `FR-29.10` Financial settings.
- [ ] `FR-29.11` Security settings.
- [ ] `FR-29.12` Session settings.
- [ ] `FR-29.13` Server health status.
- [ ] `FR-29.14` Maintenance mode.
- [ ] `FR-29.15` Software version.
- [ ] `FR-29.16` Offline software updates.

## 12. Business workflows

Common transaction rule: a posting either completes entirely or changes nothing. If the network drops after submit, the client retries with the same idempotency key and receives the original result.

### WF-01 Farmer registration
```mermaid
flowchart TD
  A[Search farmer] --> B{Found?}
  B -- Yes --> Z[Use existing record]
  B -- No --> C[Enter details] --> V{Valid?}
  V -- No --> C
  V -- Yes --> D{Possible duplicate?}
  D -- Yes --> E{Override with reason?}
  E -- No --> Z
  E -- Yes --> S[Save and generate code]
  D -- No --> S --> P[Print card]
```
Validation: required fields, location hierarchy. Failure: nothing saved. States: Active, Inactive.

### WF-02 Vehicle gate entry
```mermaid
flowchart TD
  A[Vehicle arrives] --> B{Already inside?}
  B -- Yes --> W[Warn operator] --> C
  B -- No --> C[Create entry and slip] --> T{Type}
  T -- Inward --> D[Weigh and unload] --> X[Record exit]
  T -- Outward --> E[Load released stock] --> F{Gate pass valid and unused?}
  F -- No --> H[Hold vehicle]
  F -- Yes --> X
```
States: Inside, Processing, Exited, Cancelled.

### WF-03 Weighbridge
```mermaid
flowchart TD
  A[Select gate entry] --> B[Record gross] --> C[Unload] --> D[Record tare and packaging]
  D --> E{Net above 0?}
  E -- No --> D
  E -- Yes --> F[Save slip and print]
  F --> G{Error found?}
  G -- Yes --> H[Request correction] --> I{Approved?}
  I -- Yes --> J[New version, old superseded]
  I -- No --> F
```
States: Pending tare, Completed, Correction requested, Superseded.

### WF-04, WF-05, WF-06 Inward, lot creation, chamber allocation
```mermaid
flowchart TD
  A[Select farmer and season] --> B[Link gate entry and weight slip] --> C[Add lot: variety, grade, bags, weight]
  C --> D{Rent plan found?}
  D -- No --> X[Stop: configure rent]
  D -- Yes --> E[Choose location and bags]
  E --> F{Active and has capacity?}
  F -- No --> E
  F -- Yes --> G{More lots?}
  G -- Yes --> C
  G -- No --> H[Confirm] --> I[Lock capacity and recheck]
  I -- Full --> E
  I -- OK --> J[Post document, lots, ledger, audit] --> K[Print receipt]
```
Lot numbers are assigned at posting. States: Draft, Posted, Reversed, Discarded.

### WF-07 Inventory management
```mermaid
flowchart TD
  A[Posted events] --> B[Append stock movement] --> C[Update lot-location balance]
  C --> D{Balance below 0?}
  D -- Yes --> E[Roll back transaction]
  D -- No --> F[Commit]
  G[Physical count] --> H{Difference?}
  H -- Yes --> I[Adjustment workflow]
  H -- No --> J[Close verification]
```

### WF-08 Stock transfer
```mermaid
flowchart TD
  A[Lot and source] --> B[Destination and quantity] --> C{Stock and capacity OK?}
  C -- No --> B
  C -- Yes --> D{Approval required?}
  D -- Yes --> E{Approved?}
  E -- No --> R[Rejected]
  E -- Yes --> P
  D -- No --> P[Post out and in atomically] --> S[Print slip]
```
Failure: deadlock is retried; other errors roll back both sides.

### WF-09 Stock adjustment (damage, shortage, correction)
```mermaid
flowchart TD
  A[Request with reason] --> B{Approved?}
  B -- No --> R[Rejected]
  B -- Yes --> C{Stock still sufficient?}
  C -- No --> D[Recount and resubmit]
  C -- Yes --> E[Post movement and audit]
```

### WF-10, WF-11 Outward and rent calculation
```mermaid
flowchart TD
  A[Select farmer and lots] --> B{Quantity available?}
  B -- No --> A
  B -- Yes --> C[Get rate snapshot on lot]
  C --> D[Compute rent for released quantity and period]
  D --> E[Add charges, subtract approved discount]
  E --> F{Already charged for this key?}
  F -- Yes --> G[Exclude duplicate]
  F -- No --> H[Show dues]
  G --> H
  H --> I{Paid in full?}
  I -- No --> J{Credit authorized?}
  J -- No --> K[Hold]
  J -- Yes --> L
  I -- Yes --> L{Manager approves?}
  L -- No --> M[Rejected]
  L -- Yes --> N[Post stock, charge, ledger] --> O[Receipt and gate pass]
```
Rent formula (proposed, depends on PD-01 to PD-05): `quantity × snapshot rate × billable periods + charges − discount + tax`, where quantity is bags or quintals by basis, and billable periods is 1 for seasonal.

### WF-12, WF-13 Billing and payment collection
```mermaid
flowchart TD
  A[Unbilled charges] --> B[Draft invoice] --> C[Finalize: number, snapshot, posting]
  C --> D[Receive payment] --> E{Method cheque?}
  E -- Yes --> F{Cleared?}
  F -- No --> G[Bounced: dues remain]
  F -- Yes --> H
  E -- No --> H[Allocate to invoices] --> I{Excess?}
  I -- Yes --> J[Keep as farmer credit]
  I -- No --> K[Receipt]
  J --> K
  C --> L{Wrong invoice?} -- Yes --> M[Unallocate, reverse, reissue]
```

### WF-14 Farmer advance
```mermaid
flowchart TD
  A[Request] --> B{Approved?}
  B -- No --> R[Rejected]
  B -- Yes --> C[Disburse and post] --> D[Interest only if a policy is set]
  D --> E[Repayment] --> F{Outstanding 0?}
  F -- No --> E
  F -- Yes --> G[Settled]
  D --> W[Authorized waiver and settlement] --> G
```

### WF-15 Accounting (posting rules, proposed)
| Event | Debit | Credit |
|---|---|---|
| Invoice finalized | Rent receivable | Rent and charge income, tax payable |
| Payment received | Cash or Bank | Rent receivable, or farmer credit for excess |
| Advance disbursed | Advance receivable | Cash or Bank |
| Advance repaid | Cash or Bank | Advance receivable |
| Advance interest | Advance receivable | Interest income |
| Expense paid | Expense | Cash or Bank |
| Reversal | Exact opposite of the original entry | |

```mermaid
flowchart TD
  A[Business event] --> B[Apply posting rule] --> C{Debit equals credit and period open?}
  C -- No --> D[Reject whole transaction]
  C -- Yes --> E[Commit source and journal together]
```

### WF-16 Season closing
```mermaid
flowchart TD
  A[Start closing] --> B{Drafts or approvals pending?}
  B -- Yes --> C[Resolve] --> B
  B -- No --> D[Review unbilled rent and dues] --> E[Backup] --> F[Carry forward stock and balances]
  F --> G{Totals match?}
  G -- No --> H[Roll back, season stays open]
  G -- Yes --> I[Closed and protected]
```

### WF-17 Backup and restore
```mermaid
flowchart TD
  A[Trigger] --> B[Dump and attachments] --> C[Encrypt] --> D{Verified?}
  D -- No --> E[Alert failure]
  D -- Yes --> F[Store and apply retention]
  F --> G[Restore request] --> H[Preview and typed confirmation] --> I[Maintenance mode and safety backup]
  I --> J[Restore into new database] --> K{Checks pass?}
  K -- No --> L[Keep current database]
  K -- Yes --> M[Switch and resume]
```

### WF-18 Database migration
```mermaid
flowchart TD
  A[Test target] --> B{Compatible and empty?}
  B -- No --> X[Stop]
  B -- Yes --> C[Maintenance and backup] --> D[Export and import] --> E[Copy attachments]
  E --> F{Counts, stock and money match?}
  F -- No --> G[Keep source, log errors]
  F -- Yes --> H[Switch configuration] --> I{Health check OK?}
  I -- No --> G
  I -- Yes --> J[Resume]
```

## 13. Business rules

| ID | Rule | Modules |
|---|---|---|
| BR-01 | Inventory must never become negative | FR-12, 13, 14 |
| BR-02 | Storage capacity must never be exceeded | FR-10, 11, 13 |
| BR-03 | Inward increases inventory | FR-10, 12 |
| BR-04 | Outward decreases inventory | FR-12, 14 |
| BR-05 | Internal transfers preserve total inventory | FR-13 |
| BR-06 | Partial and full stock release are supported | FR-14 |
| BR-07 | Duplicate transactions are prevented | All posting modules |
| BR-08 | Historical rent rates are preserved | FR-15, 24 |
| BR-09 | Duplicate rent charges are prevented | FR-15, 17 |
| BR-10 | Advance and rent ledgers are separate | FR-16, 19 |
| BR-11 | Finalized financial records are preserved | FR-17, 18, 19 |
| BR-12 | Corrections use authorized reversal transactions | FR-10, 14, 17, 18, 19 |
| BR-13 | Permissions are enforced by the backend | All |
| BR-14 | Complete audit history is kept | FR-26 |
| BR-15 | Closed seasons are protected | FR-24 |
| BR-16 | Existing data is preserved during updates | FR-01, 28 |
| BR-17 | Capacity, rent rates, tax rates and interest policies are never hardcoded | FR-05, 15, 16, 17 |

## 14. Data requirements

```mermaid
erDiagram
  BRANCH ||--o{ CHAMBER : has
  CHAMBER ||--o{ FLOOR : has
  FLOOR ||--o{ LOCATION : has
  FARMER ||--o{ INWARD : deposits
  SEASON ||--o{ INWARD : contains
  INWARD ||--|{ LOT : creates
  LOT ||--o{ STOCK_MOVEMENT : records
  LOCATION ||--o{ STOCK_MOVEMENT : at
  FARMER ||--o{ OUTWARD : collects
  OUTWARD ||--|{ OUTWARD_LINE : contains
  LOT ||--o{ OUTWARD_LINE : releases
  LOT ||--o{ CHARGE : incurs
  INVOICE ||--o{ CHARGE : bills
  FARMER ||--o{ PAYMENT : makes
  PAYMENT ||--o{ ALLOCATION : splits
  INVOICE ||--o{ ALLOCATION : receives
  FARMER ||--o{ ADVANCE : takes
  JOURNAL_ENTRY ||--|{ JOURNAL_LINE : contains
  USER }o--o{ ROLE : assigned
  ROLE }o--o{ PERMISSION : grants
```

This is a conceptual model; the full ERD and schema are separate deliverables.

- Foreign keys and unique constraints on codes, document numbers, idempotency keys and charge keys.
- Personal identity and bank numbers encrypted and masked.
- Attachments stored as files on the server with metadata and checksum in the database.
- Retention of business data: indefinite until the owner decides otherwise (PD-20).
- Go-live import of existing farmers, stock and balances (templates, validation, sign-off of totals).

## 15. API requirements

| ID | Requirement |
|---|---|
| API-01 | Versioned REST endpoints under `/api/v1/` |
| API-02 | Standard JSON: `{data, meta, error:{code, message, details}}` and correct HTTP status |
| API-03 | Authentication and permission middleware on every endpoint except login and health |
| API-04 | Request validation and centralized exception handling with stable error codes |
| API-05 | Cursor pagination, search, sort and filter |
| API-06 | Rate limiting and idempotency |
| API-07 | Request logging without secrets or sensitive values |
| API-08 | OpenAPI documentation, health endpoints and integration tests |
| API-09 | Client/server version compatibility check |

Resource groups (proposed): `auth, users, roles, dashboard, setup, masters, farmers, gate-entries, weight-slips, inwards, chambers, inventory, transfers, outwards, rent, advances, invoices, payments, accounts, expenses, staff, labour, temperatures, seasons, reports, audit-logs, backups, migrations, settings, health`.

## 16. UI requirements
Professional desktop ERP interface; sidebar navigation; dashboard; advanced data tables; search, filters and pagination; responsive desktop layouts (proposed minimum 1366×768); keyboard shortcuts (proposed: Ctrl+N new, Ctrl+S save, Ctrl+F search, Ctrl+P print, Esc close); Hindi and English; light and dark themes; form validation; loading, empty and error states; confirmation dialogs; success and failure notifications; permission-based navigation; print preview; connection status; session timeout handling; consistent design system.

## 17. Security requirements

| ID | Requirement |
|---|---|
| SEC-01 | JWT access tokens and protected refresh tokens |
| SEC-02 | RBAC enforced on the backend |
| SEC-03 | Argon2id password hashing |
| SEC-04 | Secure credential storage (Windows protection for server secrets and client tokens) |
| SEC-05 | Parameterized SQL only; input validation; injection prevention |
| SEC-06 | TLS for LAN and cloud. LAN needs a per-installation certificate that clients verify and pin at pairing |
| SEC-07 | Session management and failed-login protection |
| SEC-08 | Least-privilege database users: separate runtime, migration and backup accounts |
| SEC-09 | Secure file handling: type and size checks, random file names, no execution |
| SEC-10 | Encrypted backups and protected audit logs |
| SEC-11 | No hardcoded or default production credentials |

Personal data: farmer identity and bank details need the owner's decision on what to collect and legal advice on applicable Indian data-protection and identity-document rules (PD-15).

## 18. Scalability requirements
Capacity targets: 10,00,000 registered user records; 10,00,000 farmer records; 1,00,00,000+ transaction records; multiple concurrent clients; multiple seasons; future branches; configurable physical capacity; no unnecessary hardcoded limits. Registered users are not concurrent users.

- [ ] `SCL-01` PostgreSQL connection pooling.
- [ ] `SCL-02` Database indexing.
- [ ] `SCL-03` Cursor-based pagination.
- [ ] `SCL-04` Server-side searching.
- [ ] `SCL-05` Server-side filtering.
- [ ] `SCL-06` Server-side sorting.
- [ ] `SCL-07` Flutter lazy loading.
- [ ] `SCL-08` Bulk data processing.
- [ ] `SCL-09` Background report generation.
- [ ] `SCL-10` Memory-efficient exports.
- [ ] `SCL-11` Transaction locking.
- [ ] `SCL-12` Deadlock handling.
- [ ] `SCL-13` Idempotency.
- [ ] `SCL-14` Query optimization.
- [ ] `SCL-15` Conditional database partitioning.
- [ ] `SCL-16` One million user record testing.
- [ ] `SCL-17` One million farmer record testing.
- [ ] `SCL-18` Ten million transaction record testing.
- [ ] `SCL-19` Future horizontal scaling support.

## 19. Non-functional requirements
Targets to be verified by testing; none is a measured claim. Reference hardware must be fixed first (PD-21).

| ID | Area | Measurable requirement |
|---|---|---|
| NFR-01 | Performance | Normal API response P95 < 500 ms on reference dataset and hardware |
| NFR-02 | Performance | Normal screen load < 2 s |
| NFR-03 | Scalability | Pass tests with 10 lakh users, 10 lakh farmers, 1 crore transactions; 10–50 concurrent clients |
| NFR-04 | Reliability | No partial or duplicate posting in fault-injection tests |
| NFR-05 | Availability | Services start automatically after reboot and restart after crash; proposed ready within 2 minutes |
| NFR-06 | Maintainability | Feature modules, shared contracts, automated tests, versioned migrations |
| NFR-07 | Security | SEC-01 to SEC-11 verified; no open critical or high findings |
| NFR-08 | Data integrity | Stock, capacity and ledger reconciliation show zero difference |
| NFR-09 | Usability | Proposed: trained operator completes a single-lot inward in under 2 minutes |
| NFR-10 | Accessibility | Keyboard operable, visible focus, readable contrast, text scaling |
| NFR-11 | Localization | All labels and prints in Hindi and English; Indian number and date formats |
| NFR-12 | Backup and recovery | Default interval 4 h (up to 4 h of data may be lost); proposed restore time under 4 h for reference dataset |
| NFR-13 | Installation | Clean install with no manual dependency or command |
| NFR-14 | Upgrades | No data loss; failed upgrade recoverable |
| NFR-15 | Cloud readiness | Configuration only, no recompilation; TLS verified |

## 20. Installation requirements
Single `ColdStorageSetup.exe` with server and client modes (FR-01); supported Windows editions and minimum hardware are PD-21. The main computer should have a UPS, a fixed or reserved LAN address, sleep disabled and an external backup drive (recommendations).

## 21. Offline and multi-computer requirements
- [ ] `OFF-01` The main computer hosts the Dart backend and PostgreSQL
- [ ] `OFF-02` Additional computers connect to the central backend through LAN
- [ ] `OFF-03` No internet is required for local operations
- [ ] `OFF-04` The same installer is used for all computers
- [ ] `OFF-05` Automatic local server discovery
- [ ] `OFF-06` Manual server address configuration
- [ ] `OFF-07` Server connection monitoring
- [ ] `OFF-08` Safe network failure handling
- [ ] `OFF-09` No separate client databases
- [ ] `OFF-10` No inconsistent offline transactions
- [ ] `OFF-11` Automatic backend startup after Windows restart

If the main computer is unreachable, clients show a clear connection error and block posting. A submit with an unknown result is retried with the same idempotency key.

## 22. Backup and recovery requirements
As in FR-27. Keep at least one copy off the main computer. Restore must be tested on an isolated database before release and periodically afterwards.

## 23. Cloud migration requirements
As in FR-28. Local: `postgresql://USER:PASSWORD@localhost:5432/cold_storage`. Cloud: `postgresql://USER:PASSWORD@CLOUD_HOST:5432/cold_storage?sslmode=verify-full`. In a cloud deployment the backend runs in Docker near the database and clients use a configurable HTTPS API URL. Cloud mode needs internet; offline operation applies to local mode only.

## 24. System acceptance criteria
- [ ] All 29 modules implemented and traced to tests
- [ ] All module acceptance criteria pass
- [ ] No known critical or high defects
- [ ] Offline and multi-computer operation verified
- [ ] Large-dataset performance measured and documented
- [ ] Backup, restore and migration verified
- [ ] Installer tested on clean Windows, including upgrade and restart
- [ ] Documentation and production build delivered

## 25. Pending business decisions
"Suggestion" is a proposal only and is not approved. **Blocker** items must be decided before the related module is coded.

| ID | Question | Suggestion | Blocker for |
|---|---|---|---|
| PD-01 | Rent basis and period | **Decided 15-12-2026:** per bag and per quintal, each seasonal or monthly; rates are configured per season | – |
| PD-02 | Is capacity counted in bags or quintals? Are bag sizes mixed? | One unit for all chambers | FR-05, 11 |
| PD-03 | For monthly rent, how is a part month charged? Minimum period? | Part month = full month | FR-15 |
| PD-04 | What is charged after the season ends for stock not lifted? | Separate extension rate | FR-15, 24 |
| PD-05 | Rounding rule for money? Is rent on inward weight or outward weight? How is moisture loss treated? | Round to ₹1 on invoice total; rent on inward quantity | FR-14, 15, 17 |
| PD-06 | Release with dues pending | **Decided 15-12-2026:** allowed with Owner or Manager approval; no amount limit was specified | – |
| PD-07 | For damage or shortage, is rent reduced or compensation paid? | Manual approved credit | FR-12, 15 |
| PD-08 | When is rent billed: at inward, at outward, monthly or season end? Is advance rent taken? | At outward, plus season-end run | FR-15, 17 |
| PD-09 | Interest on farmer advances | **Decided 15-12-2026:** no interest. The configurable policy stays available, default none. Recovery of advance before release is not yet decided | – |
| PD-10 | Is GST or another tax applicable to any charge? (Confirm with CA) | Configurable, off by default | FR-17 |
| PD-11 | Can two seasons be open together? Typical season dates? | Yes, one default | FR-24 |
| PD-12 | Are gate entry and weighbridge compulsory for every inward? Weight tolerance? Is every lot weighed? | Optional, configurable | FR-09, 10 |
| PD-13 | Who may collect stock besides the farmer, and what proof? Can a lot be transferred to another owner (trader)? Ownership transfer is **not** in approved scope | Receiver name, mobile and authorization note | FR-14 |
| PD-14 | Salary rules: paid leave, half day, overtime, advance recovery | Configurable | FR-21 |
| PD-15 | Which identity documents are stored? | Store only what is needed, masked | FR-07 |
| PD-16 | How is a forgotten Owner password recovered offline? | One-time recovery key printed at setup | FR-02 |
| PD-17 | Are manual journal entries allowed? Existing chart of accounts? | Allowed for Owner and Accountant | FR-19 |
| PD-18 | What if PostgreSQL already exists on the computer? | Install a separate instance | FR-01 |
| PD-19 | Printer models and thermal width (58/80 mm)? Which prints are bilingual? | 80 mm and A4 | FR-25 |
| PD-20 | How long are audit logs and old seasons kept? | Keep all | FR-26 |
| PD-21 | Minimum Windows version and server PC specification? Actual expected volume per season and number of computers? | Decide before performance testing | NFR, FR-01 |

## 26. Out of scope
Mobile applications; Python; FastAPI; Firebase; SQLite; Electron; mandatory cloud hosting; mandatory third-party APIs; direct database access from Flutter; online payment gateways; real-time cloud synchronization; automatic refrigeration machinery control; full statutory accounting and tax filing; unnecessary microservices.

## 27. Dependencies

| ID | Dependency |
|---|---|
| DEP-01 | Module order: setup, users, masters → farmers, seasons, chambers, rent plans → gate, weighbridge, inward → inventory, transfer, outward → billing, payments, accounting → reports, dashboard. Audit is built from the start |
| DEP-02 | Rent plans (FR-15) and seasons (FR-24) are needed before inward (FR-10) |
| DEP-03 | Posting rules and accounts (FR-19) are needed before invoices, payments, advances and expenses |
| DEP-04 | Licence-checked Dart packages, including an Argon2id implementation |
| DEP-05 | A Windows build machine and test computers, printers and LAN |
| DEP-06 | Code-signing certificate for the installer (recommended, has a cost) |

## 28. Risks

| ID | Risk | Effect | Mitigation |
|---|---|---|---|
| R-01 | The Dart `pdf` package may not shape Devanagari (Hindi matras and conjuncts) correctly | Unreadable Hindi prints | Proof of concept first; render Hindi through Flutter as images if needed |
| R-02 | The `excel` package may build workbooks in memory | Large exports fail | Test early; ask permission before choosing another approach |
| R-03 | Dart server-side libraries (Argon2id, encryption) are less mature than some ecosystems | Delay or security gap | Verify and benchmark in phase 1 |
| R-04 | Main computer failure or power cut | Work stops, data risk | UPS, external backups, tested restore |
| R-05 | Lost backup passphrase | Backups unusable | Printed copy kept safely |
| R-06 | Unclear rent and advance rules | Wrong money calculations | Close PD items with worked examples |
| R-07 | Unsigned installer is flagged by Windows | Installation trouble | Code signing |
| R-08 | Partitioning conflicts with global unique constraints | Redesign | Partition only when tests justify |
| R-09 | 10 lakh user accounts is far above a typical single cold storage | Extra test effort | Confirm whether "users" meant farmers; requirement retained until changed |

## 29. Assumptions

| ID | Assumption |
|---|---|
| AS-01 | One cold storage branch at go-live; currency INR; timezone Asia/Kolkata |
| AS-02 | Farmers do not log in to the system |
| AS-03 | UPI, bank and cheque details are typed manually |
| AS-04 | Temperature and weight are entered manually |
| AS-05 | Rent basis (bag/quintal) and period (monthly/seasonal) are independent settings |
| AS-06 | All LAN computers run compatible versions |
| AS-07 | The financial year and the storage season are separate concepts |

## 30. Requirement traceability matrix
Test IDs are placeholders: each requirement must have at least one passing test before its box is ticked. Module positive, negative and acceptance items define the minimum tests.

| Requirement | Description | Module tests (planned) | Status |
|---|---|---|---|
| FR-01.01 | Single ColdStorageSetup.exe installer. | FR-01-AC, TP, TN | Not started |
| FR-01.02 | Main computer installation mode. | FR-01-AC, TP, TN | Not started |
| FR-01.03 | Additional computer installation mode. | FR-01-AC, TP, TN | Not started |
| FR-01.04 | Automatic PostgreSQL installation. | FR-01-AC, TP, TN | Not started |
| FR-01.05 | Automatic database initialization. | FR-01-AC, TP, TN | Not started |
| FR-01.06 | Automatic backend installation. | FR-01-AC, TP, TN | Not started |
| FR-01.07 | Automatic Windows service registration. | FR-01-AC, TP, TN | Not started |
| FR-01.08 | Automatic service startup. | FR-01-AC, TP, TN | Not started |
| FR-01.09 | Server discovery. | FR-01-AC, TP, TN | Not started |
| FR-01.10 | Connection testing. | FR-01-AC, TP, TN | Not started |
| FR-01.11 | Software repair and upgrade. | FR-01-AC, TP, TN | Not started |
| FR-01.12 | Existing data preservation. | FR-01-AC, TP, TN | Not started |
| FR-02.01 | Login and logout. | FR-02-AC, TP, TN | Not started |
| FR-02.02 | JWT authentication. | FR-02-AC, TP, TN | Not started |
| FR-02.03 | Refresh token management. | FR-02-AC, TP, TN | Not started |
| FR-02.04 | Password change. | FR-02-AC, TP, TN | Not started |
| FR-02.05 | Password reset. | FR-02-AC, TP, TN | Not started |
| FR-02.06 | Session management. | FR-02-AC, TP, TN | Not started |
| FR-02.07 | Automatic screen lock. | FR-02-AC, TP, TN | Not started |
| FR-02.08 | Failed login protection. | FR-02-AC, TP, TN | Not started |
| FR-02.09 | Account activation and deactivation. | FR-02-AC, TP, TN | Not started |
| FR-03.01 | User registration. | FR-03-AC, TP, TN | Not started |
| FR-03.02 | User profile management. | FR-03-AC, TP, TN | Not started |
| FR-03.03 | Owner role. | FR-03-AC, TP, TN | Not started |
| FR-03.04 | Manager role. | FR-03-AC, TP, TN | Not started |
| FR-03.05 | Operator role. | FR-03-AC, TP, TN | Not started |
| FR-03.06 | Accountant role. | FR-03-AC, TP, TN | Not started |
| FR-03.07 | Custom roles. | FR-03-AC, TP, TN | Not started |
| FR-03.08 | Module-level permissions. | FR-03-AC, TP, TN | Not started |
| FR-03.09 | Action-level permissions. | FR-03-AC, TP, TN | Not started |
| FR-03.10 | Bulk user import. | FR-03-AC, TP, TN | Not started |
| FR-03.11 | User activity history. | FR-03-AC, TP, TN | Not started |
| FR-03.12 | Support one million registered user records. | FR-03-AC, TP, TN | Not started |
| FR-04.01 | Total farmers. | FR-04-AC, TP, TN | Not started |
| FR-04.02 | Current inventory. | FR-04-AC, TP, TN | Not started |
| FR-04.03 | Available storage capacity. | FR-04-AC, TP, TN | Not started |
| FR-04.04 | Chamber occupancy. | FR-04-AC, TP, TN | Not started |
| FR-04.05 | Daily inward. | FR-04-AC, TP, TN | Not started |
| FR-04.06 | Daily outward. | FR-04-AC, TP, TN | Not started |
| FR-04.07 | Total income. | FR-04-AC, TP, TN | Not started |
| FR-04.08 | Total expenses. | FR-04-AC, TP, TN | Not started |
| FR-04.09 | Outstanding rent. | FR-04-AC, TP, TN | Not started |
| FR-04.10 | Farmer advances. | FR-04-AC, TP, TN | Not started |
| FR-04.11 | Temperature alerts. | FR-04-AC, TP, TN | Not started |
| FR-04.12 | Recent transactions. | FR-04-AC, TP, TN | Not started |
| FR-04.13 | Charts and analytics. | FR-04-AC, TP, TN | Not started |
| FR-04.14 | Season and date filters. | FR-04-AC, TP, TN | Not started |
| FR-05.01 | Company profile. | FR-05-AC, TP, TN | Not started |
| FR-05.02 | Owner information. | FR-05-AC, TP, TN | Not started |
| FR-05.03 | Registration details. | FR-05-AC, TP, TN | Not started |
| FR-05.04 | Address and contact details. | FR-05-AC, TP, TN | Not started |
| FR-05.05 | GST configuration. | FR-05-AC, TP, TN | Not started |
| FR-05.06 | Company logo. | FR-05-AC, TP, TN | Not started |
| FR-05.07 | Storage capacity. | FR-05-AC, TP, TN | Not started |
| FR-05.08 | Financial year. | FR-05-AC, TP, TN | Not started |
| FR-05.09 | Receipt numbering. | FR-05-AC, TP, TN | Not started |
| FR-05.10 | Invoice numbering. | FR-05-AC, TP, TN | Not started |
| FR-05.11 | Business settings. | FR-05-AC, TP, TN | Not started |
| FR-05.12 | Future branch expansion support. | FR-05-AC, TP, TN | Not started |
| FR-06.01 | Potato varieties. | FR-06-AC, TP, TN | Not started |
| FR-06.02 | Potato grades. | FR-06-AC, TP, TN | Not started |
| FR-06.03 | Bag types. | FR-06-AC, TP, TN | Not started |
| FR-06.04 | Bag weights. | FR-06-AC, TP, TN | Not started |
| FR-06.05 | Villages. | FR-06-AC, TP, TN | Not started |
| FR-06.06 | Districts. | FR-06-AC, TP, TN | Not started |
| FR-06.07 | Tehsils. | FR-06-AC, TP, TN | Not started |
| FR-06.08 | Vehicle types. | FR-06-AC, TP, TN | Not started |
| FR-06.09 | Payment methods. | FR-06-AC, TP, TN | Not started |
| FR-06.10 | Expense categories. | FR-06-AC, TP, TN | Not started |
| FR-06.11 | Labour categories. | FR-06-AC, TP, TN | Not started |
| FR-06.12 | Damage reasons. | FR-06-AC, TP, TN | Not started |
| FR-06.13 | Rent types. | FR-06-AC, TP, TN | Not started |
| FR-06.14 | Create, update, search and deactivate master records. | FR-06-AC, TP, TN | Not started |
| FR-06.15 | Prevent deletion of referenced records. | FR-06-AC, TP, TN | Not started |
| FR-07.01 | Unique farmer ID. | FR-07-AC, TP, TN | Not started |
| FR-07.02 | Farmer registration. | FR-07-AC, TP, TN | Not started |
| FR-07.03 | Farmer name. | FR-07-AC, TP, TN | Not started |
| FR-07.04 | Father's name. | FR-07-AC, TP, TN | Not started |
| FR-07.05 | Mobile number. | FR-07-AC, TP, TN | Not started |
| FR-07.06 | Village, district and tehsil. | FR-07-AC, TP, TN | Not started |
| FR-07.07 | Address. | FR-07-AC, TP, TN | Not started |
| FR-07.08 | Farmer photo. | FR-07-AC, TP, TN | Not started |
| FR-07.09 | Identity documents. | FR-07-AC, TP, TN | Not started |
| FR-07.10 | Bank details. | FR-07-AC, TP, TN | Not started |
| FR-07.11 | Opening balance. | FR-07-AC, TP, TN | Not started |
| FR-07.12 | Farmer search. | FR-07-AC, TP, TN | Not started |
| FR-07.13 | Duplicate farmer detection. | FR-07-AC, TP, TN | Not started |
| FR-07.14 | Bulk farmer import. | FR-07-AC, TP, TN | Not started |
| FR-07.15 | Farmer inventory. | FR-07-AC, TP, TN | Not started |
| FR-07.16 | Farmer transaction history. | FR-07-AC, TP, TN | Not started |
| FR-07.17 | Farmer payment history. | FR-07-AC, TP, TN | Not started |
| FR-07.18 | Farmer advance history. | FR-07-AC, TP, TN | Not started |
| FR-07.19 | Farmer ledger. | FR-07-AC, TP, TN | Not started |
| FR-07.20 | Farmer registration card printing. | FR-07-AC, TP, TN | Not started |
| FR-07.21 | Support one million farmer records. | FR-07-AC, TP, TN | Not started |
| FR-08.01 | Automatic gate entry number. | FR-08-AC, TP, TN | Not started |
| FR-08.02 | Farmer selection. | FR-08-AC, TP, TN | Not started |
| FR-08.03 | Vehicle registration number. | FR-08-AC, TP, TN | Not started |
| FR-08.04 | Driver details. | FR-08-AC, TP, TN | Not started |
| FR-08.05 | Expected bag quantity. | FR-08-AC, TP, TN | Not started |
| FR-08.06 | Entry date and time. | FR-08-AC, TP, TN | Not started |
| FR-08.07 | Inward and outward entry types. | FR-08-AC, TP, TN | Not started |
| FR-08.08 | Vehicle status. | FR-08-AC, TP, TN | Not started |
| FR-08.09 | Entry slip printing. | FR-08-AC, TP, TN | Not started |
| FR-08.10 | Exit time. | FR-08-AC, TP, TN | Not started |
| FR-08.11 | Gate pass verification. | FR-08-AC, TP, TN | Not started |
| FR-08.12 | Authorized cancellation. | FR-08-AC, TP, TN | Not started |
| FR-09.01 | Gross weight. | FR-09-AC, TP, TN | Not started |
| FR-09.02 | Tare weight. | FR-09-AC, TP, TN | Not started |
| FR-09.03 | Packaging weight. | FR-09-AC, TP, TN | Not started |
| FR-09.04 | Automatic net weight calculation. | FR-09-AC, TP, TN | Not started |
| FR-09.05 | Weight in kilograms and quintals. | FR-09-AC, TP, TN | Not started |
| FR-09.06 | Weight slip generation. | FR-09-AC, TP, TN | Not started |
| FR-09.07 | Gate entry linking. | FR-09-AC, TP, TN | Not started |
| FR-09.08 | Weight correction approval. | FR-09-AC, TP, TN | Not started |
| FR-09.09 | Manual weighing entry. | FR-09-AC, TP, TN | Not started |
| FR-09.10 | Future digital weighbridge integration. | FR-09-AC, TP, TN | Not started |
| FR-10.01 | Unique inward number. | FR-10-AC, TP, TN | Not started |
| FR-10.02 | Farmer selection. | FR-10-AC, TP, TN | Not started |
| FR-10.03 | Season selection. | FR-10-AC, TP, TN | Not started |
| FR-10.04 | Gate entry linking. | FR-10-AC, TP, TN | Not started |
| FR-10.05 | Weight slip linking. | FR-10-AC, TP, TN | Not started |
| FR-10.06 | Potato variety. | FR-10-AC, TP, TN | Not started |
| FR-10.07 | Potato grade. | FR-10-AC, TP, TN | Not started |
| FR-10.08 | Bag quantity. | FR-10-AC, TP, TN | Not started |
| FR-10.09 | Net weight. | FR-10-AC, TP, TN | Not started |
| FR-10.10 | Bag type. | FR-10-AC, TP, TN | Not started |
| FR-10.11 | Automatic lot number. | FR-10-AC, TP, TN | Not started |
| FR-10.12 | Chamber allocation. | FR-10-AC, TP, TN | Not started |
| FR-10.13 | Floor allocation. | FR-10-AC, TP, TN | Not started |
| FR-10.14 | Rack or stack allocation. | FR-10-AC, TP, TN | Not started |
| FR-10.15 | Rent rate. | FR-10-AC, TP, TN | Not started |
| FR-10.16 | Storage capacity validation. | FR-10-AC, TP, TN | Not started |
| FR-10.17 | Multiple lot inward. | FR-10-AC, TP, TN | Not started |
| FR-10.18 | Automatic inventory update. | FR-10-AC, TP, TN | Not started |
| FR-10.19 | Deposit receipt printing. | FR-10-AC, TP, TN | Not started |
| FR-10.20 | Authorized transaction reversal. | FR-10-AC, TP, TN | Not started |
| FR-11.01 | Chamber creation. | FR-11-AC, TP, TN | Not started |
| FR-11.02 | Chamber capacity. | FR-11-AC, TP, TN | Not started |
| FR-11.03 | Floor management. | FR-11-AC, TP, TN | Not started |
| FR-11.04 | Rack management. | FR-11-AC, TP, TN | Not started |
| FR-11.05 | Stack management. | FR-11-AC, TP, TN | Not started |
| FR-11.06 | Storage location management. | FR-11-AC, TP, TN | Not started |
| FR-11.07 | Chamber occupancy. | FR-11-AC, TP, TN | Not started |
| FR-11.08 | Available capacity. | FR-11-AC, TP, TN | Not started |
| FR-11.09 | Farmer-wise chamber inventory. | FR-11-AC, TP, TN | Not started |
| FR-11.10 | Lot-wise chamber inventory. | FR-11-AC, TP, TN | Not started |
| FR-11.11 | Visual chamber layout. | FR-11-AC, TP, TN | Not started |
| FR-11.12 | Maintenance blocking. | FR-11-AC, TP, TN | Not started |
| FR-11.13 | Overcapacity prevention. | FR-11-AC, TP, TN | Not started |
| FR-12.01 | Farmer-wise inventory. | FR-12-AC, TP, TN | Not started |
| FR-12.02 | Lot-wise inventory. | FR-12-AC, TP, TN | Not started |
| FR-12.03 | Chamber-wise inventory. | FR-12-AC, TP, TN | Not started |
| FR-12.04 | Floor-wise inventory. | FR-12-AC, TP, TN | Not started |
| FR-12.05 | Stack-wise inventory. | FR-12-AC, TP, TN | Not started |
| FR-12.06 | Variety-wise inventory. | FR-12-AC, TP, TN | Not started |
| FR-12.07 | Season-wise inventory. | FR-12-AC, TP, TN | Not started |
| FR-12.08 | Opening stock. | FR-12-AC, TP, TN | Not started |
| FR-12.09 | Current stock. | FR-12-AC, TP, TN | Not started |
| FR-12.10 | Available stock. | FR-12-AC, TP, TN | Not started |
| FR-12.11 | Damaged stock. | FR-12-AC, TP, TN | Not started |
| FR-12.12 | Stock shortage. | FR-12-AC, TP, TN | Not started |
| FR-12.13 | Stock adjustment. | FR-12-AC, TP, TN | Not started |
| FR-12.14 | Physical stock verification. | FR-12-AC, TP, TN | Not started |
| FR-12.15 | Stock movement ledger. | FR-12-AC, TP, TN | Not started |
| FR-12.16 | Negative stock prevention. | FR-12-AC, TP, TN | Not started |
| FR-12.17 | Concurrent transaction protection. | FR-12-AC, TP, TN | Not started |
| FR-13.01 | Chamber-to-chamber transfer. | FR-13-AC, TP, TN | Not started |
| FR-13.02 | Floor-to-floor transfer. | FR-13-AC, TP, TN | Not started |
| FR-13.03 | Stack-to-stack transfer. | FR-13-AC, TP, TN | Not started |
| FR-13.04 | Full lot transfer. | FR-13-AC, TP, TN | Not started |
| FR-13.05 | Partial lot transfer. | FR-13-AC, TP, TN | Not started |
| FR-13.06 | Source stock validation. | FR-13-AC, TP, TN | Not started |
| FR-13.07 | Destination capacity validation. | FR-13-AC, TP, TN | Not started |
| FR-13.08 | Transfer reason. | FR-13-AC, TP, TN | Not started |
| FR-13.09 | Transfer history. | FR-13-AC, TP, TN | Not started |
| FR-13.10 | Transfer slip. | FR-13-AC, TP, TN | Not started |
| FR-13.11 | Atomic stock updates. | FR-13-AC, TP, TN | Not started |
| FR-14.01 | Unique outward number. | FR-14-AC, TP, TN | Not started |
| FR-14.02 | Farmer selection. | FR-14-AC, TP, TN | Not started |
| FR-14.03 | Lot selection. | FR-14-AC, TP, TN | Not started |
| FR-14.04 | Available stock validation. | FR-14-AC, TP, TN | Not started |
| FR-14.05 | Full stock release. | FR-14-AC, TP, TN | Not started |
| FR-14.06 | Partial stock release. | FR-14-AC, TP, TN | Not started |
| FR-14.07 | Multiple lot release. | FR-14-AC, TP, TN | Not started |
| FR-14.08 | Release quantity. | FR-14-AC, TP, TN | Not started |
| FR-14.09 | Release weight. | FR-14-AC, TP, TN | Not started |
| FR-14.10 | Authorized receiver. | FR-14-AC, TP, TN | Not started |
| FR-14.11 | Vehicle details. | FR-14-AC, TP, TN | Not started |
| FR-14.12 | Rent calculation. | FR-14-AC, TP, TN | Not started |
| FR-14.13 | Outstanding payment verification. | FR-14-AC, TP, TN | Not started |
| FR-14.14 | Payment or credit authorization. | FR-14-AC, TP, TN | Not started |
| FR-14.15 | Manager approval. | FR-14-AC, TP, TN | Not started |
| FR-14.16 | Automatic inventory deduction. | FR-14-AC, TP, TN | Not started |
| FR-14.17 | Outward receipt. | FR-14-AC, TP, TN | Not started |
| FR-14.18 | Gate pass generation. | FR-14-AC, TP, TN | Not started |
| FR-15.01 | Per-bag rent. | FR-15-AC, TP, TN | Not started |
| FR-15.02 | Per-quintal rent. | FR-15-AC, TP, TN | Not started |
| FR-15.03 | Monthly rent. | FR-15-AC, TP, TN | Not started |
| FR-15.04 | Seasonal rent. | FR-15-AC, TP, TN | Not started |
| FR-15.05 | Season-wise rent configuration. | FR-15-AC, TP, TN | Not started |
| FR-15.06 | Farmer-specific approved rent. | FR-15-AC, TP, TN | Not started |
| FR-15.07 | Lot-wise rent. | FR-15-AC, TP, TN | Not started |
| FR-15.08 | Loading charges. | FR-15-AC, TP, TN | Not started |
| FR-15.09 | Unloading charges. | FR-15-AC, TP, TN | Not started |
| FR-15.10 | Labour charges. | FR-15-AC, TP, TN | Not started |
| FR-15.11 | Additional charges. | FR-15-AC, TP, TN | Not started |
| FR-15.12 | Discount management. | FR-15-AC, TP, TN | Not started |
| FR-15.13 | Partial outward rent calculation. | FR-15-AC, TP, TN | Not started |
| FR-15.14 | Historical rent preservation. | FR-15-AC, TP, TN | Not started |
| FR-15.15 | Duplicate rent prevention. | FR-15-AC, TP, TN | Not started |
| FR-16.01 | Advance request. | FR-16-AC, TP, TN | Not started |
| FR-16.02 | Advance approval. | FR-16-AC, TP, TN | Not started |
| FR-16.03 | Advance disbursement. | FR-16-AC, TP, TN | Not started |
| FR-16.04 | Advance repayment. | FR-16-AC, TP, TN | Not started |
| FR-16.05 | Configurable interest policy. | FR-16-AC, TP, TN | Not started |
| FR-16.06 | Outstanding advance. | FR-16-AC, TP, TN | Not started |
| FR-16.07 | Authorized settlement. | FR-16-AC, TP, TN | Not started |
| FR-16.08 | Advance receipt. | FR-16-AC, TP, TN | Not started |
| FR-16.09 | Advance ledger. | FR-16-AC, TP, TN | Not started |
| FR-16.10 | Advance history. | FR-16-AC, TP, TN | Not started |
| FR-17.01 | Automatic invoice number. | FR-17-AC, TP, TN | Not started |
| FR-17.02 | Storage rent invoice. | FR-17-AC, TP, TN | Not started |
| FR-17.03 | Labour charges. | FR-17-AC, TP, TN | Not started |
| FR-17.04 | Additional charges. | FR-17-AC, TP, TN | Not started |
| FR-17.05 | Discount. | FR-17-AC, TP, TN | Not started |
| FR-17.06 | Configurable taxes. | FR-17-AC, TP, TN | Not started |
| FR-17.07 | Partial billing. | FR-17-AC, TP, TN | Not started |
| FR-17.08 | Invoice PDF. | FR-17-AC, TP, TN | Not started |
| FR-17.09 | Invoice printing. | FR-17-AC, TP, TN | Not started |
| FR-17.10 | Invoice history. | FR-17-AC, TP, TN | Not started |
| FR-17.11 | Authorized invoice reversal. | FR-17-AC, TP, TN | Not started |
| FR-17.12 | Immutable finalized invoices. | FR-17-AC, TP, TN | Not started |
| FR-18.01 | Cash payment. | FR-18-AC, TP, TN | Not started |
| FR-18.02 | UPI payment recording. | FR-18-AC, TP, TN | Not started |
| FR-18.03 | Bank transfer recording. | FR-18-AC, TP, TN | Not started |
| FR-18.04 | Cheque payment recording. | FR-18-AC, TP, TN | Not started |
| FR-18.05 | Full payment. | FR-18-AC, TP, TN | Not started |
| FR-18.06 | Partial payment. | FR-18-AC, TP, TN | Not started |
| FR-18.07 | Multiple invoice payment allocation. | FR-18-AC, TP, TN | Not started |
| FR-18.08 | Outstanding balance. | FR-18-AC, TP, TN | Not started |
| FR-18.09 | Excess payment adjustment. | FR-18-AC, TP, TN | Not started |
| FR-18.10 | Payment receipt. | FR-18-AC, TP, TN | Not started |
| FR-18.11 | Payment history. | FR-18-AC, TP, TN | Not started |
| FR-18.12 | Authorized payment reversal. | FR-18-AC, TP, TN | Not started |
| FR-18.13 | Daily collection report. | FR-18-AC, TP, TN | Not started |
| FR-19.01 | Chart of accounts. | FR-19-AC, TP, TN | Not started |
| FR-19.02 | Double-entry accounting for supported transactions. | FR-19-AC, TP, TN | Not started |
| FR-19.03 | Farmer ledger. | FR-19-AC, TP, TN | Not started |
| FR-19.04 | Cash book. | FR-19-AC, TP, TN | Not started |
| FR-19.05 | Bank book. | FR-19-AC, TP, TN | Not started |
| FR-19.06 | Income ledger. | FR-19-AC, TP, TN | Not started |
| FR-19.07 | Expense ledger. | FR-19-AC, TP, TN | Not started |
| FR-19.08 | Rent receivable ledger. | FR-19-AC, TP, TN | Not started |
| FR-19.09 | Advance receivable ledger. | FR-19-AC, TP, TN | Not started |
| FR-19.10 | Opening balances. | FR-19-AC, TP, TN | Not started |
| FR-19.11 | Daily cash closing. | FR-19-AC, TP, TN | Not started |
| FR-19.12 | Income and expense statement. | FR-19-AC, TP, TN | Not started |
| FR-19.13 | Financial reconciliation. | FR-19-AC, TP, TN | Not started |
| FR-19.14 | Season-wise financial summary. | FR-19-AC, TP, TN | Not started |
| FR-20.01 | Electricity expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.02 | Diesel expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.03 | Maintenance expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.04 | Staff expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.05 | Labour expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.06 | Transportation expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.07 | Equipment repair expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.08 | Miscellaneous expenses. | FR-20-AC, TP, TN | Not started |
| FR-20.09 | Expense categories. | FR-20-AC, TP, TN | Not started |
| FR-20.10 | Expense entry. | FR-20-AC, TP, TN | Not started |
| FR-20.11 | Expense approval. | FR-20-AC, TP, TN | Not started |
| FR-20.12 | Expense voucher. | FR-20-AC, TP, TN | Not started |
| FR-20.13 | Supporting documents. | FR-20-AC, TP, TN | Not started |
| FR-20.14 | Expense reversal. | FR-20-AC, TP, TN | Not started |
| FR-20.15 | Expense reports. | FR-20-AC, TP, TN | Not started |
| FR-21.01 | Employee registration. | FR-21-AC, TP, TN | Not started |
| FR-21.02 | Employee ID. | FR-21-AC, TP, TN | Not started |
| FR-21.03 | Employee profile. | FR-21-AC, TP, TN | Not started |
| FR-21.04 | Designation. | FR-21-AC, TP, TN | Not started |
| FR-21.05 | Employee documents. | FR-21-AC, TP, TN | Not started |
| FR-21.06 | Attendance. | FR-21-AC, TP, TN | Not started |
| FR-21.07 | Leave management. | FR-21-AC, TP, TN | Not started |
| FR-21.08 | Salary configuration. | FR-21-AC, TP, TN | Not started |
| FR-21.09 | Salary payments. | FR-21-AC, TP, TN | Not started |
| FR-21.10 | Employee advances. | FR-21-AC, TP, TN | Not started |
| FR-21.11 | Employee status. | FR-21-AC, TP, TN | Not started |
| FR-21.12 | Salary reports. | FR-21-AC, TP, TN | Not started |
| FR-22.01 | Labour registration. | FR-22-AC, TP, TN | Not started |
| FR-22.02 | Contractor registration. | FR-22-AC, TP, TN | Not started |
| FR-22.03 | Labour group management. | FR-22-AC, TP, TN | Not started |
| FR-22.04 | Loading work. | FR-22-AC, TP, TN | Not started |
| FR-22.05 | Unloading work. | FR-22-AC, TP, TN | Not started |
| FR-22.06 | Per-bag labour rate. | FR-22-AC, TP, TN | Not started |
| FR-22.07 | Daily work calculation. | FR-22-AC, TP, TN | Not started |
| FR-22.08 | Labour payment. | FR-22-AC, TP, TN | Not started |
| FR-22.09 | Outstanding labour dues. | FR-22-AC, TP, TN | Not started |
| FR-22.10 | Labour history. | FR-22-AC, TP, TN | Not started |
| FR-22.11 | Labour reports. | FR-22-AC, TP, TN | Not started |
| FR-23.01 | Chamber-wise temperature recording. | FR-23-AC, TP, TN | Not started |
| FR-23.02 | Manual temperature entry. | FR-23-AC, TP, TN | Not started |
| FR-23.03 | Humidity recording. | FR-23-AC, TP, TN | Not started |
| FR-23.04 | Configurable temperature thresholds. | FR-23-AC, TP, TN | Not started |
| FR-23.05 | Abnormal recorded temperature alerts. | FR-23-AC, TP, TN | Not started |
| FR-23.06 | Temperature history. | FR-23-AC, TP, TN | Not started |
| FR-23.07 | Temperature charts. | FR-23-AC, TP, TN | Not started |
| FR-23.08 | Future sensor integration support. | FR-23-AC, TP, TN | Not started |
| FR-24.01 | Create season. | FR-24-AC, TP, TN | Not started |
| FR-24.02 | Season start date. | FR-24-AC, TP, TN | Not started |
| FR-24.03 | Season end date. | FR-24-AC, TP, TN | Not started |
| FR-24.04 | Season-wise rent. | FR-24-AC, TP, TN | Not started |
| FR-24.05 | Opening inventory. | FR-24-AC, TP, TN | Not started |
| FR-24.06 | Opening financial balances. | FR-24-AC, TP, TN | Not started |
| FR-24.07 | Season-wise transactions. | FR-24-AC, TP, TN | Not started |
| FR-24.08 | Season closing. | FR-24-AC, TP, TN | Not started |
| FR-24.09 | Stock carry-forward. | FR-24-AC, TP, TN | Not started |
| FR-24.10 | Outstanding balance carry-forward. | FR-24-AC, TP, TN | Not started |
| FR-24.11 | Closed season protection. | FR-24-AC, TP, TN | Not started |
| FR-24.12 | Historical season access. | FR-24-AC, TP, TN | Not started |
| FR-25.01 | Farmer report. | FR-25-AC, TP, TN | Not started |
| FR-25.02 | Farmer ledger. | FR-25-AC, TP, TN | Not started |
| FR-25.03 | Gate entry report. | FR-25-AC, TP, TN | Not started |
| FR-25.04 | Weighbridge report. | FR-25-AC, TP, TN | Not started |
| FR-25.05 | Inward report. | FR-25-AC, TP, TN | Not started |
| FR-25.06 | Outward report. | FR-25-AC, TP, TN | Not started |
| FR-25.07 | Inventory report. | FR-25-AC, TP, TN | Not started |
| FR-25.08 | Chamber report. | FR-25-AC, TP, TN | Not started |
| FR-25.09 | Stock transfer report. | FR-25-AC, TP, TN | Not started |
| FR-25.10 | Damage report. | FR-25-AC, TP, TN | Not started |
| FR-25.11 | Rent report. | FR-25-AC, TP, TN | Not started |
| FR-25.12 | Payment report. | FR-25-AC, TP, TN | Not started |
| FR-25.13 | Outstanding report. | FR-25-AC, TP, TN | Not started |
| FR-25.14 | Advance report. | FR-25-AC, TP, TN | Not started |
| FR-25.15 | Income report. | FR-25-AC, TP, TN | Not started |
| FR-25.16 | Expense report. | FR-25-AC, TP, TN | Not started |
| FR-25.17 | Staff report. | FR-25-AC, TP, TN | Not started |
| FR-25.18 | Labour report. | FR-25-AC, TP, TN | Not started |
| FR-25.19 | Temperature report. | FR-25-AC, TP, TN | Not started |
| FR-25.20 | Season report. | FR-25-AC, TP, TN | Not started |
| FR-25.21 | Audit report. | FR-25-AC, TP, TN | Not started |
| FR-25.22 | PDF export. | FR-25-AC, TP, TN | Not started |
| FR-25.23 | Excel export. | FR-25-AC, TP, TN | Not started |
| FR-25.24 | A4 printing. | FR-25-AC, TP, TN | Not started |
| FR-25.25 | Thermal receipt printing. | FR-25-AC, TP, TN | Not started |
| FR-25.26 | Print preview. | FR-25-AC, TP, TN | Not started |
| FR-25.27 | Hindi and English printing. | FR-25-AC, TP, TN | Not started |
| FR-25.28 | Background processing for large reports. | FR-25-AC, TP, TN | Not started |
| FR-26.01 | User activity logs. | FR-26-AC, TP, TN | Not started |
| FR-26.02 | Login and logout logs. | FR-26-AC, TP, TN | Not started |
| FR-26.03 | Record creation logs. | FR-26-AC, TP, TN | Not started |
| FR-26.04 | Record modification logs. | FR-26-AC, TP, TN | Not started |
| FR-26.05 | Previous and updated values. | FR-26-AC, TP, TN | Not started |
| FR-26.06 | Transaction cancellation logs. | FR-26-AC, TP, TN | Not started |
| FR-26.07 | Stock adjustment logs. | FR-26-AC, TP, TN | Not started |
| FR-26.08 | Payment reversal logs. | FR-26-AC, TP, TN | Not started |
| FR-26.09 | Database configuration logs. | FR-26-AC, TP, TN | Not started |
| FR-26.10 | Backup and restore logs. | FR-26-AC, TP, TN | Not started |
| FR-26.11 | Device information. | FR-26-AC, TP, TN | Not started |
| FR-26.12 | IP address. | FR-26-AC, TP, TN | Not started |
| FR-26.13 | Date and time. | FR-26-AC, TP, TN | Not started |
| FR-26.14 | Audit log protection. | FR-26-AC, TP, TN | Not started |
| FR-27.01 | Manual backup. | FR-27-AC, TP, TN | Not started |
| FR-27.02 | Automatic scheduled backup. | FR-27-AC, TP, TN | Not started |
| FR-27.03 | Configurable backup frequency. | FR-27-AC, TP, TN | Not started |
| FR-27.04 | Local backup. | FR-27-AC, TP, TN | Not started |
| FR-27.05 | External drive backup. | FR-27-AC, TP, TN | Not started |
| FR-27.06 | Database backup. | FR-27-AC, TP, TN | Not started |
| FR-27.07 | Document and attachment backup. | FR-27-AC, TP, TN | Not started |
| FR-27.08 | Backup encryption. | FR-27-AC, TP, TN | Not started |
| FR-27.09 | Backup retention. | FR-27-AC, TP, TN | Not started |
| FR-27.10 | Backup integrity verification. | FR-27-AC, TP, TN | Not started |
| FR-27.11 | Backup history. | FR-27-AC, TP, TN | Not started |
| FR-27.12 | Database restore. | FR-27-AC, TP, TN | Not started |
| FR-27.13 | Restore confirmation. | FR-27-AC, TP, TN | Not started |
| FR-27.14 | Maintenance mode. | FR-27-AC, TP, TN | Not started |
| FR-27.15 | Backup failure notification. | FR-27-AC, TP, TN | Not started |
| FR-27.16 | Recovery testing. | FR-27-AC, TP, TN | Not started |
| FR-28.01 | Configurable DATABASE_URL. | FR-28-AC, TP, TN | Not started |
| FR-28.02 | Secure database credentials. | FR-28-AC, TP, TN | Not started |
| FR-28.03 | Database connection testing. | FR-28-AC, TP, TN | Not started |
| FR-28.04 | PostgreSQL version compatibility. | FR-28-AC, TP, TN | Not started |
| FR-28.05 | Schema compatibility validation. | FR-28-AC, TP, TN | Not started |
| FR-28.06 | Local-to-cloud migration. | FR-28-AC, TP, TN | Not started |
| FR-28.07 | Cloud-to-local migration. | FR-28-AC, TP, TN | Not started |
| FR-28.08 | Database export and import. | FR-28-AC, TP, TN | Not started |
| FR-28.09 | Attachment migration. | FR-28-AC, TP, TN | Not started |
| FR-28.10 | Migration progress. | FR-28-AC, TP, TN | Not started |
| FR-28.11 | Migration error logs. | FR-28-AC, TP, TN | Not started |
| FR-28.12 | Record count verification. | FR-28-AC, TP, TN | Not started |
| FR-28.13 | Inventory balance verification. | FR-28-AC, TP, TN | Not started |
| FR-28.14 | Financial balance verification. | FR-28-AC, TP, TN | Not started |
| FR-28.15 | Migration rollback. | FR-28-AC, TP, TN | Not started |
| FR-28.16 | TLS certificate verification. | FR-28-AC, TP, TN | Not started |
| FR-28.17 | Configurable API base URL. | FR-28-AC, TP, TN | Not started |
| FR-28.18 | Database switching without recompilation. | FR-28-AC, TP, TN | Not started |
| FR-29.01 | Company settings. | FR-29-AC, TP, TN | Not started |
| FR-29.02 | Language settings. | FR-29-AC, TP, TN | Not started |
| FR-29.03 | Printer settings. | FR-29-AC, TP, TN | Not started |
| FR-29.04 | Database settings. | FR-29-AC, TP, TN | Not started |
| FR-29.05 | API server settings. | FR-29-AC, TP, TN | Not started |
| FR-29.06 | Backup settings. | FR-29-AC, TP, TN | Not started |
| FR-29.07 | Invoice settings. | FR-29-AC, TP, TN | Not started |
| FR-29.08 | Receipt settings. | FR-29-AC, TP, TN | Not started |
| FR-29.09 | Rent settings. | FR-29-AC, TP, TN | Not started |
| FR-29.10 | Financial settings. | FR-29-AC, TP, TN | Not started |
| FR-29.11 | Security settings. | FR-29-AC, TP, TN | Not started |
| FR-29.12 | Session settings. | FR-29-AC, TP, TN | Not started |
| FR-29.13 | Server health status. | FR-29-AC, TP, TN | Not started |
| FR-29.14 | Maintenance mode. | FR-29-AC, TP, TN | Not started |
| FR-29.15 | Software version. | FR-29-AC, TP, TN | Not started |
| FR-29.16 | Offline software updates. | FR-29-AC, TP, TN | Not started |
| SCL-01 | PostgreSQL connection pooling. | NFR-01 to NFR-03 | Not started |
| SCL-02 | Database indexing. | NFR-01 to NFR-03 | Not started |
| SCL-03 | Cursor-based pagination. | NFR-01 to NFR-03 | Not started |
| SCL-04 | Server-side searching. | NFR-01 to NFR-03 | Not started |
| SCL-05 | Server-side filtering. | NFR-01 to NFR-03 | Not started |
| SCL-06 | Server-side sorting. | NFR-01 to NFR-03 | Not started |
| SCL-07 | Flutter lazy loading. | NFR-01 to NFR-03 | Not started |
| SCL-08 | Bulk data processing. | NFR-01 to NFR-03 | Not started |
| SCL-09 | Background report generation. | NFR-01 to NFR-03 | Not started |
| SCL-10 | Memory-efficient exports. | NFR-01 to NFR-03 | Not started |
| SCL-11 | Transaction locking. | NFR-01 to NFR-03 | Not started |
| SCL-12 | Deadlock handling. | NFR-01 to NFR-03 | Not started |
| SCL-13 | Idempotency. | NFR-01 to NFR-03 | Not started |
| SCL-14 | Query optimization. | NFR-01 to NFR-03 | Not started |
| SCL-15 | Conditional database partitioning. | NFR-01 to NFR-03 | Not started |
| SCL-16 | One million user record testing. | NFR-01 to NFR-03 | Not started |
| SCL-17 | One million farmer record testing. | NFR-01 to NFR-03 | Not started |
| SCL-18 | Ten million transaction record testing. | NFR-01 to NFR-03 | Not started |
| SCL-19 | Future horizontal scaling support. | NFR-01 to NFR-03 | Not started |
| OFF-01 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-02 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-03 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-04 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-05 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-06 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-07 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-08 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-09 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-10 | See section 21 | Multi-computer and offline tests | Not started |
| OFF-11 | See section 21 | Multi-computer and offline tests | Not started |

## 31. Final approval checklist
- [ ] Module scope confirmed (29 modules)
- [ ] Proposed fields and workflows reviewed
- [ ] Permission matrix approved
- [ ] All blocker PD items decided
- [ ] Rent and advance calculations confirmed with worked examples
- [ ] Assumptions accepted or corrected
- [ ] Non-functional targets and reference hardware agreed
- [ ] Owner sign-off: name ______  signature ______  date ______

**No software implementation begins until this document is reviewed and approved.**
