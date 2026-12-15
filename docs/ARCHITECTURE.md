# Architecture

## Overview
API-first, local-first modular monolith (FRD section 9).

```mermaid
flowchart LR
  subgraph PC["Desktop client"]
    V[Screen] --> C[GetX controller] --> R[Repository] --> D[Dio client]
  end
  subgraph S["Main computer"]
    M[Middleware: request id, rate limit, auth, permission] --> H[Route handler] --> B[Service] --> Q[Repository] --> P[Pool] --> DB[(PostgreSQL)]
  end
  D -- HTTPS --> M
```

## Repository layout
`apps/desktop`, `backend`, `packages/shared_contracts`, `database/{migrations,seeds,scripts,tests}`, `tools/{backup,restore,migration,performance}`, `installer`, `deployment`, `docs`. Only `database` and `docs` have content so far.

Each backend feature is a folder `backend/lib/features/<module>/` with `routes`, `service`, `repository`, `models`. The desktop app mirrors it under `apps/desktop/lib/features/<module>/`. Request and response types live in `shared_contracts`.

## Posting transaction (all stock and money operations)
1. Check permission and validate input.
2. Begin a transaction (READ COMMITTED).
3. Return the stored result if the idempotency key already exists.
4. Lock rows in a fixed order: season, chambers by id, farmer, invoices by id.
5. Get the document number with `next_document_number`.
6. Write document, ledger rows, journal and audit log.
7. Commit. Retry a deadlock or serialization error a limited number of times.

## Where rules are enforced
| Rule | Database | Service layer (to be built) |
|---|---|---|
| No negative stock | check constraint on `stock_balance` | friendly error |
| Location, floor, chamber capacity | trigger on `stock_movement` | pre-check |
| Company total capacity, child capacities within parent, reducing capacity below occupancy | – | required |
| Transfer is balanced | – | both movements in one transaction |
| Balanced journal | deferred trigger | posting rules |
| Immutable ledgers, audit, finalized invoices | triggers | reversal workflows |
| Duplicate charge, disbursement, salary, idempotency | unique indexes | charge key construction |
| Allocation and advance limits | triggers | invoice and advance status updates |
| Closed season | trigger on gate entry, inward, outward | advances, charges, adjustments, transfers |
| Permissions | – | required |

## Security
- Argon2id hashes, short access token, rotating hashed refresh token.
- PostgreSQL listens on localhost; only the HTTPS API is exposed to the LAN, with a per-installation certificate pinned by clients at pairing.
- Separate database users for runtime, migration and backup (not yet created). The runtime user must not own tables, so it cannot disable triggers, and must not write `stock_balance` directly.

## Schema notes
- `branch_id` is stored on root records; child rows inherit it through their parent. FRD section 10 asks for it on every table, so this needs the owner's approval or a further migration.
- No partitioning until load tests justify it.

## Not yet verified
Dart package compatibility and licences (Argon2id, `pdf` Hindi shaping, `excel` memory use).
