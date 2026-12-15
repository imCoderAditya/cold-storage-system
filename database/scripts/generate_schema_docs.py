#!/usr/bin/env python3
"""Writes docs/DATABASE_SCHEMA.md and docs/ERD.md from a migrated database (DATABASE_URL)."""
import os, pathlib, subprocess, collections
url = os.environ["DATABASE_URL"]; out = pathlib.Path(os.environ.get("DOCS_DIR", "docs"))
def q(sql):
    r = subprocess.run(["psql", url, "-XqtA", "-F", "\x1f", "-R", "\x1e", "-c", sql], check=True, capture_output=True, text=True).stdout
    return [row.split("\x1f") for row in r.rstrip("\n").split("\x1e") if row]
tables = [r[0] for r in q("select tablename from pg_tables where schemaname='public' and tablename<>'schema_migration' order by 1")]
cols = q("""select c.relname, a.attname, format_type(a.atttypid,a.atttypmod), case when a.attnotnull then 'no' else 'yes' end
  from pg_attribute a join pg_class c on c.oid=a.attrelid join pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relkind='r' and a.attnum>0 and not a.attisdropped order by c.relname,a.attnum""")
cons = q("select conrelid::regclass::text, pg_get_constraintdef(oid) from pg_constraint where connamespace='public'::regnamespace and conrelid<>0 and contype in ('p','u','f','c') order by 1, contype, conname")
idx = q("select tablename, indexname, indexdef from pg_indexes where schemaname='public' order by 1,2")
trg = q("select tgrelid::regclass::text, tgname from pg_trigger where not tgisinternal and tgname not like '%\\_touch' order by 1,2")
fks = q("select conrelid::regclass::text, confrelid::regclass::text, (select attname from pg_attribute where attrelid=conrelid and attnum=conkey[1]) from pg_constraint where contype='f' and connamespace='public'::regnamespace order by 1,2,3")
def group(rows):
    g = collections.defaultdict(list)
    for t, *rest in rows: g[t].append(rest)
    return g
C, K, I, T = map(group, (cols, cons, idx, trg))
s = ["# Database schema", "", f"Generated from the migrated database by `database/scripts/generate_schema_docs.py`. {len(tables)} tables.", ""]
for t in tables:
    s += [f"## {t}", "", "| Column | Type | Null |", "|---|---|---|"] + [f"| {a} | {b} | {c} |" for a, b, c in C[t]] + [""]
    s += ["Constraints:", ""] + [f"- `{d}`" for d, in K[t]] + [""]
    extra = [d for n, d in I[t] if not n.endswith(("_pkey", "_key"))]
    if extra: s += ["Indexes:", ""] + [f"- `{d}`" for d in extra] + [""]
    if T[t]: s += ["Triggers: " + ", ".join(f"`{n}`" for n, in T[t]), ""]
(out / "DATABASE_SCHEMA.md").write_text("\n".join(s))
groups = {"Identity and audit": "branch app_user role permission role_permission user_role session audit_log company app_setting document_sequence",
 "Masters, farmers, storage": "master_item season farmer attachment chamber chamber_floor storage_location temperature_threshold temperature_reading",
 "Operations and stock": "gate_entry weight_slip rent_plan inward lot stock_movement stock_balance stock_adjustment stock_verification stock_verification_line stock_transfer outward outward_line",
 "Finance": "account cash_day journal_entry journal_line tax_code invoice invoice_line charge payment payment_allocation interest_policy advance advance_transaction expense",
 "People, system": "employee employee_salary attendance leave_request salary_payment employee_advance labour_party labour_group_member labour_work labour_payment backup_history data_migration report_job"}
listed = " ".join(groups.values()).split()
assert sorted(listed) == tables, set(listed) ^ set(tables)
hidden = {"app_user", "branch"}  # referenced almost everywhere; drawn only in the identity diagram
e = ["# Entity relationship diagrams", "", "Generated from foreign keys. Links to `app_user` and `branch` are shown only in the first diagram.", ""]
for title, names in groups.items():
    names = names.split(); e += [f"## {title}", "", "```mermaid", "erDiagram"]
    e += [f"  {n}" for n in names]
    e += [f'  {p} ||--o{{ {c} : "{col}"' for c, p, col in fks if c in names and (title.startswith("Identity") or p not in hidden)]
    e += ["```", ""]
(out / "ERD.md").write_text("\n".join(e))
