# cold-storage-system

Potato Cold Storage Management System

Status: design and database stage. See `docs/PROJECT_PROGRESS.md`.

## Database
    DATABASE_URL=postgresql://USER:PASSWORD@127.0.0.1:5432/cold_storage database/scripts/migrate.sh
    psql "$DATABASE_URL" -f database/seeds/0001_permissions_roles.sql

Tests (PostgreSQL 16, non-root user): `database/tests/run_tests.sh`
