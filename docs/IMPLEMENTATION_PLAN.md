# Implementation plan

A box is ticked only after implementation **and** testing.

## Phase 1: analysis, architecture, schema
- [x] FRD approved
- [x] SRS, architecture, ERD, database schema documents
- [x] Migrations 0001–0004 and database integrity tests
- [ ] Project setup for Dart and Flutter (needs a build environment)
- [ ] Dart package compatibility and licence check
- [ ] Hindi PDF proof of concept

## Phase 2: Backend foundation, authentication, permissions

- [ ] Runtime, migration and backup database users
- [ ] Migration runner inside the backend or installer (the shell script is for development)
- [ ] Default role permissions for Manager, Operator, Accountant

### FR-02 Authentication
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
- [ ] `FR-02.01` Login and logout.
- [ ] `FR-02.02` JWT authentication.
- [ ] `FR-02.03` Refresh token management.
- [ ] `FR-02.04` Password change.
- [ ] `FR-02.05` Password reset.
- [ ] `FR-02.06` Session management.
- [ ] `FR-02.07` Automatic screen lock.
- [ ] `FR-02.08` Failed login protection.
- [ ] `FR-02.09` Account activation and deactivation.

### FR-03 User and Role Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

## Phase 3: Flutter foundation, navigation, design system, API client

- [ ] App shell, theme, localization, shared table and form widgets
- [ ] Dio client, token refresh, connection indicator

## Phase 4: Setup, masters, farmers, users, seasons


### FR-05 Cold Storage Setup
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-06 Master Data Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-07 Farmer Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-24 Season Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

## Phase 5: Gate, weighbridge, chambers, inward, inventory, transfer, outward

- Rent plans (FR-15) are placed before inward because inward depends on them.

### FR-08 Gate Entry Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-09 Weighbridge Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-11 Chamber Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-15 Rent Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-10 Potato Inward Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-12 Inventory Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-13 Stock Transfer
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-14 Potato Outward Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

## Phase 6: Advance, billing, payments, accounting, expenses


### FR-19 Accounting Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-16 Farmer Advance Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-17 Billing and Invoice Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-18 Payment Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-20 Expense Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

## Phase 7: Staff, labour, temperature, dashboard, reports


### FR-21 Staff Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-22 Labour Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-23 Temperature Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
- [ ] `FR-23.01` Chamber-wise temperature recording.
- [ ] `FR-23.02` Manual temperature entry.
- [ ] `FR-23.03` Humidity recording.
- [ ] `FR-23.04` Configurable temperature thresholds.
- [ ] `FR-23.05` Abnormal recorded temperature alerts.
- [ ] `FR-23.06` Temperature history.
- [ ] `FR-23.07` Temperature charts.
- [ ] `FR-23.08` Future sensor integration support.

### FR-04 Dashboard
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-25 Reports and Printing
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

## Phase 8: Audit, backup, restore, database migration, settings


### FR-26 Audit Logs
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-27 Backup and Restore
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-28 Database Migration
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

### FR-29 System Settings
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

## Phase 9: Windows services, networking, installer


### FR-01 Installation Management
Each item needs: database changes · service · API · screens · automated tests · tests pass · docs updated.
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

## Phase 10: full testing

### Offline and multi-computer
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

### Scalability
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

- [ ] Security, performance and installation testing

## Phase 11: release
- [ ] Defect fixing, documentation, production build, release verification
