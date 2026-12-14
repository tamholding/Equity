-- Integrity guards enforced by PostgreSQL itself (not only by the application).

-- Money is always positive; direction carries the sign.
ALTER TABLE "FinancialTransaction" ADD CONSTRAINT "tx_amount_positive" CHECK (amount > 0);
ALTER TABLE "DepositRequest" ADD CONSTRAINT "dep_amount_positive" CHECK (amount > 0);
ALTER TABLE "WithdrawalRequest" ADD CONSTRAINT "wd_amount_positive" CHECK (amount > 0);

-- Financial transactions: never deleted; once POSTED or REJECTED never changed;
-- while pending, only status / approval fields may change.
CREATE OR REPLACE FUNCTION fcp_tx_guard() RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'financial transactions cannot be deleted';
  END IF;
  IF OLD.status <> 'PENDING_APPROVAL' THEN
    RAISE EXCEPTION 'posted or rejected transactions are immutable (%)', OLD.reference;
  END IF;
  IF NEW."accountId" IS DISTINCT FROM OLD."accountId"
     OR NEW.amount IS DISTINCT FROM OLD.amount
     OR NEW.type IS DISTINCT FROM OLD.type
     OR NEW."effectiveType" IS DISTINCT FROM OLD."effectiveType"
     OR NEW.direction IS DISTINCT FROM OLD.direction
     OR NEW.currency IS DISTINCT FROM OLD.currency
     OR NEW."occurredAt" IS DISTINCT FROM OLD."occurredAt"
     OR NEW.reference IS DISTINCT FROM OLD.reference
     OR NEW."relatedId" IS DISTINCT FROM OLD."relatedId" THEN
    RAISE EXCEPTION 'transaction core fields are immutable (%)', OLD.reference;
  END IF;
  RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER fcp_tx_guard_upd BEFORE UPDATE ON "FinancialTransaction"
  FOR EACH ROW EXECUTE FUNCTION fcp_tx_guard();
CREATE TRIGGER fcp_tx_guard_del BEFORE DELETE ON "FinancialTransaction"
  FOR EACH ROW EXECUTE FUNCTION fcp_tx_guard();

-- Corrections links are permanent.
CREATE OR REPLACE FUNCTION fcp_append_only() RETURNS trigger AS $$
BEGIN
  RAISE EXCEPTION '% is append-only', TG_TABLE_NAME;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER fcp_adjustment_append_only BEFORE UPDATE OR DELETE ON "FinancialAdjustment"
  FOR EACH ROW EXECUTE FUNCTION fcp_append_only();

-- Audit log and request history: append-only.
CREATE TRIGGER fcp_audit_append_only BEFORE UPDATE OR DELETE ON "AuditLog"
  FOR EACH ROW EXECUTE FUNCTION fcp_append_only();
CREATE TRIGGER fcp_request_event_append_only BEFORE UPDATE OR DELETE ON "RequestEvent"
  FOR EACH ROW EXECUTE FUNCTION fcp_append_only();
CREATE TRIGGER fcp_audit_no_truncate BEFORE TRUNCATE ON "AuditLog"
  FOR EACH STATEMENT EXECUTE FUNCTION fcp_append_only();
CREATE TRIGGER fcp_tx_no_truncate BEFORE TRUNCATE ON "FinancialTransaction"
  FOR EACH STATEMENT EXECUTE FUNCTION fcp_append_only();
