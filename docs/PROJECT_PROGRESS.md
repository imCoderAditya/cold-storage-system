# Project progress (15-12-2026)

| Area | State |
|---|---|
| FRD 2.0 | Approved; some business decisions open |
| Database schema | 4 migrations; integrity and concurrency tests pass |
| Backend | Foundation, login, refresh, logout, password change, user create/list/activate, permission checks. 17 tests pass in GitHub Actions; Windows executables build |
| Flutter desktop app, installer | Not started |
| Modules complete | 0 of 29 (a module needs screens and all its items) |

## Backend still open in FR-02 and FR-03
Password reset by an administrator, forgotten Owner recovery (PD-16), editing users, custom role management, bulk import, activity history, default permissions for Manager, Operator and Accountant.

## Not yet verified
TLS start-up with a real certificate, running the Windows executables against PostgreSQL, performance, restricted database users.
