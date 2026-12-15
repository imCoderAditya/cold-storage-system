# cold-storage-system

Potato Cold Storage Management System

Status: design and database stage. See `docs/PROJECT_PROGRESS.md`.

## Database
    DATABASE_URL=postgresql://USER:PASSWORD@127.0.0.1:5432/cold_storage database/scripts/migrate.sh
    psql "$DATABASE_URL" -f database/seeds/0001_permissions_roles.sql

Tests (PostgreSQL 16, non-root user): `database/tests/run_tests.sh`

## Backend
Settings come from environment variables: `DATABASE_URL`, `JWT_SECRET` (32+ characters), and optionally `PORT` (8443), `BIND_ADDRESS` (127.0.0.1), `TLS_CERT`, `TLS_KEY`. Listening on the network requires TLS.

    cd backend && dart pub get
    OWNER_USERNAME=... OWNER_NAME=... OWNER_PASSWORD=... dart run bin/create_owner.dart
    dart run bin/server.dart

| Method and path | Permission |
|---|---|
| GET /api/v1/health | none |
| POST /api/v1/auth/login, /auth/refresh | none |
| POST /api/v1/auth/logout, /auth/password; GET /api/v1/me | signed in |
| GET /api/v1/users, /roles | user.view |
| POST /api/v1/users | user.create |
| PATCH /api/v1/users/{id}/status | user.activate |
