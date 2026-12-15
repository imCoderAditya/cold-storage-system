# Software Requirements Specification

This SRS adds system-level detail to `FRD.md`, which remains the source for module behaviour. Requirement IDs are the FRD's.

## 1. Product
Windows desktop system for one potato cold storage business, offline on a LAN, branch-ready.

## 2. Operating environment
Main computer: Windows, PostgreSQL, Dart backend as a Windows service, desktop client. Other computers: desktop client only. Minimum Windows version and hardware: pending (PD-21).

## 3. External interfaces
| Interface | Detail |
|---|---|
| User | Flutter Desktop, Hindi and English |
| API | REST JSON under `/api/v1/` over HTTPS (API-01 to API-09) |
| Database | PostgreSQL, reached only by the backend, configured by `DATABASE_URL` |
| Printers | A4 and thermal (width pending, PD-19) |
| Hardware | Manual weighing and temperature entry; sensor and weighbridge integration reserved |

## 4. Functional requirements
FR-01 to FR-29 with their numbered items (FRD section 11), workflows (12), business rules BR-01 to BR-17 (13) and offline requirements OFF-01 to OFF-11 (21).

## 5. Quality requirements
NFR-01 to NFR-15, SEC-01 to SEC-11, SCL-01 to SCL-19. All performance figures are targets until measured.

## 6. Data
See `ERD.md` and `DATABASE_SCHEMA.md`.

## 7. Decisions recorded on 15-12-2026
Rent per bag and per quintal, seasonal and monthly. Release with dues pending needs Owner or Manager approval. No interest on farmer advances.

## 8. Open decisions
See FRD section 25. Needed before the related module: PD-02 (capacity unit), PD-03 (part month), PD-04 (rent after season), PD-05 (rounding and weight basis).
