-- Database integrity tests. Run on a freshly migrated, empty database. Everything is rolled back.
\set ON_ERROR_STOP on
\set QUIET on
BEGIN;
CREATE FUNCTION pg_temp.must_fail(label text, stmt text, expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN
    EXECUTE stmt;
    SET CONSTRAINTS ALL IMMEDIATE;
  EXCEPTION WHEN OTHERS THEN
    SET CONSTRAINTS ALL DEFERRED;
    IF SQLERRM NOT ILIKE '%' || expected || '%' THEN RAISE EXCEPTION 'FAIL %: wrong error: %', label, SQLERRM; END IF;
    RAISE NOTICE 'PASS %', label; RETURN;
  END;
  RAISE EXCEPTION 'FAIL %: statement was accepted', label;
END $$;
CREATE FUNCTION pg_temp.must_equal(label text, stmt text, expected text) RETURNS void LANGUAGE plpgsql AS $$
DECLARE got text;
BEGIN
  EXECUTE stmt INTO got;
  IF got IS DISTINCT FROM expected THEN RAISE EXCEPTION 'FAIL %: got %, expected %', label, got, expected; END IF;
  RAISE NOTICE 'PASS %', label;
END $$;

-- fixtures (fixed ids keep the statements short)
INSERT INTO branch(id,code,name) VALUES ('10000000-0000-0000-0000-000000000001','B1','Test');
INSERT INTO app_user(id,username,full_name,password_hash) VALUES ('20000000-0000-0000-0000-000000000001','tester','Tester','$argon2id$test');
INSERT INTO company(branch_id,name,owner_name,address,phone,capacity_qty,capacity_unit,fy_start_month)
  VALUES ('10000000-0000-0000-0000-000000000001','C','O','A','9999999999',1000,'bag',4);
INSERT INTO master_item(id,master_type,name_en) VALUES
 ('30000000-0000-0000-0000-000000000001','district','D'), ('30000000-0000-0000-0000-000000000002','tehsil','T'),
 ('30000000-0000-0000-0000-000000000003','village','V'), ('30000000-0000-0000-0000-000000000004','variety','Jyoti'),
 ('30000000-0000-0000-0000-000000000005','grade','A'), ('30000000-0000-0000-0000-000000000006','bag_type','50kg');
INSERT INTO season(id,branch_id,name,start_date,end_date,status)
  VALUES ('40000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','S1','2026-02-01','2026-11-30','open');
INSERT INTO farmer(id,branch_id,farmer_code,name,father_name,mobile,district_id,tehsil_id,village_id)
  VALUES ('50000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','F1','Ram','Shyam','9876543210',
  '30000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000003');
INSERT INTO chamber(id,branch_id,code,capacity) VALUES ('60000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','CH1',150);
INSERT INTO chamber_floor(id,chamber_id,floor_no,capacity) VALUES ('61000000-0000-0000-0000-000000000001','60000000-0000-0000-0000-000000000001',1,150);
INSERT INTO storage_location(id,floor_id,code,location_type,capacity) VALUES
 ('62000000-0000-0000-0000-000000000001','61000000-0000-0000-0000-000000000001','R1','rack',100),
 ('62000000-0000-0000-0000-000000000002','61000000-0000-0000-0000-000000000001','R2','rack',100);
INSERT INTO rent_plan(id,season_id,name,basis,period,rate,effective_from,status)
  VALUES ('70000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','P','per_bag','seasonal',100,'2026-02-01','active');
INSERT INTO inward(id,branch_id,season_id,inward_no,inward_date,farmer_id,status,idempotency_key,created_by)
  VALUES ('80000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','IN-1','2026-03-01',
  '50000000-0000-0000-0000-000000000001','posted','80000000-0000-0000-0000-0000000000aa','20000000-0000-0000-0000-000000000001');
INSERT INTO lot(id,branch_id,inward_id,lot_no,variety_id,grade_id,bag_type_id,bags,net_kg,rent_plan_id,rent_basis,rent_period,rate_snapshot)
  VALUES ('90000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001','L1',
  '30000000-0000-0000-0000-000000000004','30000000-0000-0000-0000-000000000005','30000000-0000-0000-0000-000000000006',120,6000,
  '70000000-0000-0000-0000-000000000001','per_bag','seasonal',100);

CREATE FUNCTION pg_temp.move(loc int, kind text, n int) RETURNS void LANGUAGE sql AS $$
  INSERT INTO stock_movement(lot_id,location_id,movement_type,bags,weight_kg,source_type,source_id,created_by)
  VALUES ('90000000-0000-0000-0000-000000000001', ('62000000-0000-0000-0000-00000000000'||loc)::uuid, kind, n, n*50,
          'test', gen_random_uuid(), '20000000-0000-0000-0000-000000000001') $$;
\o /dev/null
SELECT pg_temp.move(1,'inward',80);
\o
SELECT pg_temp.must_equal('inward increases stock', 'SELECT bags::text FROM stock_balance', '80') \g /dev/null
SELECT pg_temp.must_fail('outward above stock rejected', $q$SELECT pg_temp.move(1,'outward',-81)$q$, 'violates check constraint') \g /dev/null
SELECT pg_temp.must_fail('rack capacity enforced', $q$SELECT pg_temp.move(1,'inward',21)$q$, 'capacity exceeded') \g /dev/null
SELECT pg_temp.must_fail('chamber capacity enforced', $q$SELECT pg_temp.move(2,'inward',71)$q$, 'capacity exceeded') \g /dev/null
SELECT pg_temp.move(1,'transfer_out',-30), pg_temp.move(2,'transfer_in',30) \g /dev/null
SELECT pg_temp.must_equal('transfer preserves total', 'SELECT sum(bags)::text FROM stock_balance', '80') \g /dev/null
SELECT pg_temp.must_fail('stock ledger is append-only', 'UPDATE stock_movement SET bags = 1', 'append-only') \g /dev/null

SELECT pg_temp.must_equal('document numbers are sequential',
 $q$SELECT next_document_number('10000000-0000-0000-0000-000000000001','INV','2026-27')||','||next_document_number('10000000-0000-0000-0000-000000000001','INV','2026-27')$q$, '1,2') \g /dev/null

INSERT INTO account(id,branch_id,code,name,account_type) VALUES
 ('a0000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','1','Cash','asset'),
 ('a0000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000001','2','Income','income');
SELECT pg_temp.must_fail('unbalanced journal rejected', $q$
 WITH e AS (INSERT INTO journal_entry(branch_id,entry_date,source_type,source_id,created_by)
   VALUES ('10000000-0000-0000-0000-000000000001','2026-03-01','t',gen_random_uuid(),'20000000-0000-0000-0000-000000000001') RETURNING id)
 INSERT INTO journal_line(entry_id,account_id,debit) SELECT id,'a0000000-0000-0000-0000-000000000001',10 FROM e$q$, 'not balanced') \g /dev/null
SELECT pg_temp.must_fail('journal entry without lines rejected', $q$
 INSERT INTO journal_entry(branch_id,entry_date,source_type,source_id,created_by)
 VALUES ('10000000-0000-0000-0000-000000000001','2026-03-01','t',gen_random_uuid(),'20000000-0000-0000-0000-000000000001')$q$, 'not balanced') \g /dev/null

INSERT INTO charge(id,season_id,farmer_id,charge_type,charge_key,quantity,rate,amount) VALUES
 ('b0000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','rent','k1',10,100,1000);
SELECT pg_temp.must_fail('duplicate rent charge rejected', $q$
 INSERT INTO charge(season_id,farmer_id,charge_type,charge_key,quantity,rate,amount) VALUES
 ('40000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','rent','k1',10,100,1000)$q$, 'charge_no_duplicate') \g /dev/null

INSERT INTO invoice(id,branch_id,farmer_id,invoice_date,subtotal,total,idempotency_key,created_by) VALUES
 ('c0000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','2026-03-02',1000,1000,gen_random_uuid(),'20000000-0000-0000-0000-000000000001');
INSERT INTO invoice_line(invoice_id,charge_id,amount) VALUES ('c0000000-0000-0000-0000-000000000001','b0000000-0000-0000-0000-000000000001',1000);
UPDATE invoice SET status='finalized', invoice_no='INV-1', snapshot='{}';
SELECT pg_temp.must_fail('finalized invoice immutable', 'UPDATE invoice SET subtotal=900, total=900', 'immutable') \g /dev/null
SELECT pg_temp.must_fail('finalized invoice lines immutable', 'DELETE FROM invoice_line', 'immutable') \g /dev/null

INSERT INTO payment(id,branch_id,receipt_no,farmer_id,payment_date,method,amount,idempotency_key,created_by) VALUES
 ('d0000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','R1','50000000-0000-0000-0000-000000000001','2026-03-03','cash',600,gen_random_uuid(),'20000000-0000-0000-0000-000000000001');
INSERT INTO payment_allocation(payment_id,invoice_id,amount) VALUES ('d0000000-0000-0000-0000-000000000001','c0000000-0000-0000-0000-000000000001',500);
SELECT pg_temp.must_fail('allocation above payment rejected', $q$INSERT INTO payment_allocation(payment_id,invoice_id,amount)
 VALUES ('d0000000-0000-0000-0000-000000000001','c0000000-0000-0000-0000-000000000001',101)$q$, 'exceeds payment') \g /dev/null

INSERT INTO advance(id,branch_id,season_id,advance_no,farmer_id,requested_amount,approved_amount,disbursed_amount,disbursed_on,status,idempotency_key,created_by) VALUES
 ('e0000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','A1','50000000-0000-0000-0000-000000000001',500,500,500,'2026-03-01','disbursed',gen_random_uuid(),'20000000-0000-0000-0000-000000000001');
INSERT INTO advance_transaction(advance_id,txn_type,amount,txn_date,idempotency_key,created_by) VALUES
 ('e0000000-0000-0000-0000-000000000001','disbursement',500,'2026-03-01',gen_random_uuid(),'20000000-0000-0000-0000-000000000001');
SELECT pg_temp.must_fail('advance disbursed only once', $q$INSERT INTO advance_transaction(advance_id,txn_type,amount,txn_date,idempotency_key,created_by)
 VALUES ('e0000000-0000-0000-0000-000000000001','disbursement',1,'2026-03-01',gen_random_uuid(),'20000000-0000-0000-0000-000000000001')$q$, 'advance_one_disbursement') \g /dev/null
SELECT pg_temp.must_fail('over-repayment rejected', $q$INSERT INTO advance_transaction(advance_id,txn_type,amount,txn_date,idempotency_key,created_by)
 VALUES ('e0000000-0000-0000-0000-000000000001','repayment',-501,'2026-03-05',gen_random_uuid(),'20000000-0000-0000-0000-000000000001')$q$, 'exceeds outstanding') \g /dev/null

INSERT INTO audit_log(action,entity_type) VALUES ('test','test');
SELECT pg_temp.must_fail('audit log cannot be deleted', 'DELETE FROM audit_log', 'append-only') \g /dev/null
UPDATE season SET status='closed';
SELECT pg_temp.must_fail('closed season rejects inward', 'UPDATE inward SET inward_date = inward_date', 'season is closed') \g /dev/null
ROLLBACK;
