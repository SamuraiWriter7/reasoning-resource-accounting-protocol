-- ============================================================
-- Reasoning Resource Accounting Protocol (RRAP)
-- PostgreSQL Audit and Accounting Protection
-- Version: 0.1
--
-- File: sql/audit-protection.sql
--
-- Dependencies:
--   sql/schema.sql
--   sql/views.sql
--
-- Target: PostgreSQL 15+
--
-- Purpose:
--   Append-only protection, trusted admission,
--   accounting invariant enforcement, authorization
--   and concurrent ledger admission control.
-- ============================================================

BEGIN;

SET LOCAL search_path TO pg_catalog, rrap, public;

-- ============================================================
-- 1. Reference Authorization Roles
--
-- Roles are group roles without login credentials.
--
-- Deployment administrators must explicitly assign
-- authenticated service accounts to these roles.
--
-- Run installation with sufficient database privileges.
-- ============================================================

DO $$
BEGIN

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_reader'
    ) THEN
        CREATE ROLE rrap_reader NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_observer'
    ) THEN
        CREATE ROLE rrap_observer NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_profile_registrar'
    ) THEN
        CREATE ROLE rrap_profile_registrar NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_calculator'
    ) THEN
        CREATE ROLE rrap_calculator NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_verifier'
    ) THEN
        CREATE ROLE rrap_verifier NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_boundary_verifier'
    ) THEN
        CREATE ROLE rrap_boundary_verifier NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_accountant'
    ) THEN
        CREATE ROLE rrap_accountant NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'rrap_adjuster'
    ) THEN
        CREATE ROLE rrap_adjuster NOLOGIN;
    END IF;

END;
$$;


-- ============================================================
-- 2. Stabilize Hash Function Search Path
--
-- pgcrypto may be installed in a schema other than public.
-- Resolve its actual extension schema.
--
-- The extension schema must be controlled by trusted
-- database administrators.
-- ============================================================

DO $$
DECLARE
    v_extension_schema TEXT;
BEGIN

    SELECT n.nspname
    INTO STRICT v_extension_schema

    FROM pg_extension AS e

    JOIN pg_namespace AS n
        ON n.oid = e.extnamespace

    WHERE e.extname = 'pgcrypto';

    EXECUTE format(
        'ALTER FUNCTION rrap.sha256_bytes(bytea)
         SET search_path TO pg_catalog, %I',
        v_extension_schema
    );

END;
$$;


-- ============================================================
-- 3. Authenticated Principal Registry
--
-- Database login identities are mapped to protocol identities
-- by a trusted deployment administrator.
--
-- session_user is used instead of current_user because
-- SECURITY DEFINER functions change current_user.
--
-- This is local deployment metadata, not a normative
-- RRAP protocol record.
-- ============================================================

CREATE TABLE rrap.authorized_principals (

    database_login NAME NOT NULL,

    principal_id rrap.identifier NOT NULL,

    permission TEXT NOT NULL
        CHECK (
            permission IN (
                'audit.verify',
                'boundary.verify',
                'ledger.adjustment.create',
                'ledger.observation_correction.apply',
                'ledger.reversal.create'
            )
        ),

    enabled BOOLEAN NOT NULL DEFAULT TRUE,

    registered_at TIMESTAMPTZ NOT NULL
        DEFAULT clock_timestamp(),

    PRIMARY KEY (
        database_login,
        principal_id,
        permission
    )

);


-- ============================================================
-- 4. Local Ledger Policy
--
-- Experimental test-only profiles must not be admitted
-- into ordinary operational ledgers.
--
-- Test profile admission requires explicit local policy.
-- ============================================================

CREATE TABLE rrap.ledger_policies (

    ledger_id rrap.identifier PRIMARY KEY,

    allow_test_profiles BOOLEAN NOT NULL
        DEFAULT FALSE,

    description TEXT NOT NULL,

    FOREIGN KEY (ledger_id)
        REFERENCES rrap.ledgers(ledger_id)

);


-- ============================================================
-- 5. Trusted Resource Independence Evidence
--
-- Different identifiers do not establish resource independence.
--
-- Evidence binds an exact candidate receipt, an exact
-- reference receipt and an exact accounting basis.
--
-- The candidate and reference hashes prevent stale evidence
-- from being silently reused after observation correction.
--
-- Evidence is supplied by a trusted boundary verifier.
-- It does not constitute independent physical measurement.
-- ============================================================

CREATE TABLE rrap.boundary_evidence (

    evidence_id rrap.identifier PRIMARY KEY,

    ledger_id rrap.identifier NOT NULL,

    accounting_basis_hash rrap.sha256_hash NOT NULL,

    candidate_receipt_id rrap.identifier NOT NULL,

    candidate_receipt_hash rrap.sha256_hash NOT NULL,

    reference_receipt_id rrap.identifier NOT NULL,

    reference_receipt_hash rrap.sha256_hash NOT NULL,

    resource_overlap TEXT NOT NULL
        CHECK (
            resource_overlap IN (
                'disjoint',
                'overlapping',
                'unknown'
            )
        ),

    verifier_id rrap.identifier NOT NULL,

    evidence_reference rrap.identifier NOT NULL,

    explanation TEXT NOT NULL
        CHECK (
            length(btrim(explanation)) > 0
        ),

    verified_at TIMESTAMPTZ NOT NULL,

    FOREIGN KEY (ledger_id)
        REFERENCES rrap.ledgers(ledger_id),

    FOREIGN KEY (accounting_basis_hash)
        REFERENCES rrap.accounting_bases(
            accounting_basis_hash
        ),

    FOREIGN KEY (
        candidate_receipt_id,
        candidate_receipt_hash
    )
        REFERENCES rrap.calculation_receipts(
            receipt_id,
            receipt_hash
        ),

    FOREIGN KEY (
        reference_receipt_id,
        reference_receipt_hash
    )
        REFERENCES rrap.calculation_receipts(
            receipt_id,
            receipt_hash
        ),

    CHECK (
        candidate_receipt_id <>
        reference_receipt_id
    )

);

CREATE INDEX boundary_evidence_lookup_idx

    ON rrap.boundary_evidence(

        ledger_id,

        accounting_basis_hash,

        candidate_receipt_id,

        candidate_receipt_hash,

        reference_receipt_id,

        reference_receipt_hash

    );


-- ============================================================
-- 6. Append-only Protection
--
-- UPDATE, DELETE and TRUNCATE are prohibited for accepted
-- protocol records and boundary evidence.
--
-- Local authorization configuration is intentionally
-- excluded so administrators can revoke permissions.
-- ============================================================

CREATE FUNCTION rrap.reject_record_mutation()

RETURNS TRIGGER

LANGUAGE plpgsql

SET search_path TO pg_catalog, rrap

AS $$
BEGIN

    RAISE EXCEPTION

        'RRAP-P001: % prohibited on append-only table %.%',

        TG_OP,

        TG_TABLE_SCHEMA,

        TG_TABLE_NAME

        USING ERRCODE = '42501';

    RETURN NULL;

END;
$$;


DO $$
DECLARE

    v_table TEXT;

BEGIN

    FOREACH v_table IN ARRAY ARRAY[

        'observation_events',

        'formula_profiles',

        'calculation_receipts',

        'audit_results',

        'accounting_bases',

        'ledgers',

        'ledger_events',

        'boundary_evidence'

    ]

    LOOP

        EXECUTE format(

            'CREATE TRIGGER rrap_append_only_guard
             BEFORE UPDATE OR DELETE
             ON rrap.%I
             FOR EACH ROW
             EXECUTE FUNCTION
                 rrap.reject_record_mutation()',

            v_table

        );

        EXECUTE format(

            'CREATE TRIGGER rrap_truncate_guard
             BEFORE TRUNCATE
             ON rrap.%I
             FOR EACH STATEMENT
             EXECUTE FUNCTION
                 rrap.reject_record_mutation()',

            v_table

        );

    END LOOP;

END;
$$;


-- ============================================================
-- 7. Role and Principal Authorization
-- ============================================================

CREATE FUNCTION rrap.require_login_role(

    p_role TEXT

)

RETURNS VOID

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
BEGIN

    IF NOT pg_has_role(

        session_user,

        p_role,

        'MEMBER'

    ) THEN

        RAISE EXCEPTION

            'RRAP-P002: Login % lacks required role %',

            session_user,

            p_role

            USING ERRCODE = '42501';

    END IF;

END;
$$;


CREATE FUNCTION rrap.require_principal_permission(

    p_principal_id TEXT,

    p_permission TEXT

)

RETURNS VOID

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
BEGIN

    IF NOT EXISTS (

        SELECT 1

        FROM rrap.authorized_principals AS a

        WHERE

            a.database_login = session_user

            AND a.principal_id = p_principal_id

            AND a.permission = p_permission

            AND a.enabled

    ) THEN

        RAISE EXCEPTION

            'RRAP-P003: Principal % lacks permission %',

            p_principal_id,

            p_permission

            USING ERRCODE = '42501';

    END IF;

END;
$$;


-- ============================================================
-- 8. Transaction Isolation Requirement
--
-- Reference admission guards require READ COMMITTED.
--
-- Locks are acquired before subsequent database reads.
-- VOLATILE PL/pgSQL functions obtain fresh snapshots for
-- their internal SQL statements under READ COMMITTED.
--
-- Other isolation strategies require separate validation.
-- ============================================================

CREATE FUNCTION rrap.require_admission_isolation()

RETURNS VOID

LANGUAGE plpgsql

SET search_path TO pg_catalog, rrap

AS $$
BEGIN

    IF current_setting(
        'transaction_isolation'
    ) <> 'read committed'

    THEN

        RAISE EXCEPTION

            'RRAP-P004: Reference admission requires READ COMMITTED';

    END IF;

END;
$$;


-- ============================================================
-- 9. Transaction-scoped Ledger Lock
--
-- All ledger and boundary evidence admissions use the same
-- ledger-row lock.
--
-- No mutable ledger balance is required.
--
-- Concurrent admissions to the same ledger are serialized.
-- ============================================================

CREATE FUNCTION rrap.lock_ledger(

    p_ledger_id TEXT

)

RETURNS VOID

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
BEGIN

    PERFORM rrap.require_admission_isolation();

    PERFORM 1

    FROM rrap.ledgers AS l

    WHERE l.ledger_id = p_ledger_id

    FOR UPDATE;

    IF NOT FOUND THEN

        RAISE EXCEPTION

            'RRAP-P005: Unknown ledger %',

            p_ledger_id;

    END IF;

END;
$$;


-- ============================================================
-- 10. Observation Admission Guard
--
-- Protect observation identities, correction lineage
-- and execution hierarchy.
--
-- Observation admission is serialized in the reference
-- implementation to avoid concurrent lineage conflicts.
-- ============================================================

CREATE FUNCTION rrap.guard_observation_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_existing rrap.observation_events%ROWTYPE;

    v_target rrap.observation_events%ROWTYPE;

BEGIN

    PERFORM rrap.require_login_role(
        'rrap_observer'
    );

    PERFORM rrap.require_admission_isolation();

    PERFORM pg_advisory_xact_lock(
        1381122384,
        1
    );


    -- Identity replay and identity conflict.

    SELECT *

    INTO v_existing

    FROM rrap.observation_events

    WHERE event_id = NEW.event_id;


    IF FOUND THEN

        IF

            v_existing.observation_hash =
                NEW.observation_hash

            AND v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.payload =
                NEW.payload

            AND v_existing.root_observation_event_id =
                NEW.root_observation_event_id

        THEN

            RETURN NULL;

        END IF;

        RAISE EXCEPTION

            'RPLOG-E003: Conflicting observation identity %',

            NEW.event_id;

    END IF;


    -- Execution hierarchy self-reference.

    IF NEW.parent_execution_id =
       NEW.execution_id

    THEN

        RAISE EXCEPTION

            'RPLOG-E010: Self-parent execution';

    END IF;


    -- Existing execution identity must not acquire
    -- a conflicting parent.

    IF EXISTS (

        SELECT 1

        FROM rrap.observation_events AS o

        WHERE

            o.execution_id = NEW.execution_id

            AND o.parent_execution_id
                IS DISTINCT FROM
                NEW.parent_execution_id

    ) THEN

        RAISE EXCEPTION

            'RPLOG-E010: Conflicting execution parent';

    END IF;


    -- Reject cycles, including cycles closed by a
    -- previously unresolved parent reference.

    IF NEW.parent_execution_id IS NOT NULL THEN

        IF EXISTS (

            WITH RECURSIVE ancestors(execution_id) AS (

                SELECT NEW.parent_execution_id::TEXT

                UNION

                SELECT o.parent_execution_id

                FROM rrap.observation_events AS o

                JOIN ancestors AS a

                    ON o.execution_id = a.execution_id

                WHERE o.parent_execution_id IS NOT NULL

            )

            SELECT 1

            FROM ancestors

            WHERE execution_id = NEW.execution_id

        ) THEN

            RAISE EXCEPTION

                'RPLOG-E010: Execution hierarchy cycle';

        END IF;

    END IF;


    -- Basic temporal consistency.

    IF

        (
            NEW.payload #>>
                '{execution,started_at}'
        )::TIMESTAMPTZ

        >

        (
            NEW.payload #>>
                '{execution,ended_at}'
        )::TIMESTAMPTZ

    THEN

        RAISE EXCEPTION

            'RPLOG-E011: Invalid execution interval';

    END IF;


    IF

        (
            NEW.payload #>>
                '{boundary,observed_from}'
        )::TIMESTAMPTZ

        >

        (
            NEW.payload #>>
                '{boundary,observed_until}'
        )::TIMESTAMPTZ

    THEN

        RAISE EXCEPTION

            'RPLOG-E011: Invalid observation interval';

    END IF;


    -- Correction lineage.

    IF NEW.event_type = 'correction' THEN

        SELECT *

        INTO v_target

        FROM rrap.observation_events

        WHERE event_id =
              NEW.supersedes_event_id;


        IF NOT FOUND THEN

            RAISE EXCEPTION

                'RPLOG-E013: Correction target unavailable';

        END IF;


        IF

            NEW.execution_id <>
                v_target.execution_id

            OR NEW.boundary_id <>
                v_target.boundary_id

            OR NEW.root_observation_event_id <>
                v_target.root_observation_event_id

        THEN

            RAISE EXCEPTION

                'RPLOG-E013: Correction identity mismatch';

        END IF;


        IF EXISTS (

            SELECT 1

            FROM rrap.observation_events AS o

            WHERE o.supersedes_event_id =
                  NEW.supersedes_event_id

        ) THEN

            RAISE EXCEPTION

                'RPLOG-E014: Competing correction branch';

        END IF;


        IF NEW.observed_at < v_target.observed_at THEN

            RAISE EXCEPTION

                'RPLOG-E011: Correction precedes its target';

        END IF;

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_observation_insert_guard

BEFORE INSERT

ON rrap.observation_events

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_observation_insert();


-- ============================================================
-- 11. Formula Profile Registration Guard
--
-- Existing identities cannot be overwritten.
--
-- Identical canonical replay creates no additional record.
-- ============================================================

CREATE FUNCTION rrap.guard_profile_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_existing rrap.formula_profiles%ROWTYPE;

BEGIN

    PERFORM rrap.require_login_role(
        'rrap_profile_registrar'
    );

    PERFORM rrap.require_admission_isolation();

    PERFORM pg_advisory_xact_lock(
        1381122384,
        2
    );


    SELECT *

    INTO v_existing

    FROM rrap.formula_profiles

    WHERE

        profile_id = NEW.profile_id

        AND profile_version =
            NEW.profile_version;


    IF FOUND THEN

        IF

            v_existing.profile_hash =
                NEW.profile_hash

            AND v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.payload =
                NEW.payload

        THEN

            RETURN NULL;

        END IF;


        RAISE EXCEPTION

            'RRAP-E005: Conflicting formula identity %.%',

            NEW.profile_id,

            NEW.profile_version;

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_profile_insert_guard

BEFORE INSERT

ON rrap.formula_profiles

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_profile_insert();


-- ============================================================
-- 12. Calculation Receipt Registration Guard
--
-- Prevent conflicting receipt identities.
--
-- Full formula evaluation and independent reproduction
-- must be performed by the trusted application layer.
-- ============================================================

CREATE FUNCTION rrap.guard_receipt_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_existing rrap.calculation_receipts%ROWTYPE;

BEGIN

    PERFORM rrap.require_login_role(
        'rrap_calculator'
    );

    PERFORM rrap.require_admission_isolation();

    PERFORM pg_advisory_xact_lock(
        1381122384,
        3
    );


    SELECT *

    INTO v_existing

    FROM rrap.calculation_receipts

    WHERE receipt_id = NEW.receipt_id;


    IF FOUND THEN

        IF

            v_existing.receipt_hash =
                NEW.receipt_hash

            AND v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.payload =
                NEW.payload

            AND v_existing.input_snapshot_bytes =
                NEW.input_snapshot_bytes

        THEN

            RETURN NULL;

        END IF;


        RAISE EXCEPTION

            'RPA-E004: Conflicting receipt identity %',

            NEW.receipt_id;

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_receipt_insert_guard

BEFORE INSERT

ON rrap.calculation_receipts

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_receipt_insert();


-- ============================================================
-- 13. Trusted Audit Admission
--
-- A verifier_id contained in JSON is not authentication.
--
-- The authenticated login must possess both the verifier
-- role and a matching principal permission.
-- ============================================================

CREATE FUNCTION rrap.guard_audit_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
BEGIN

    PERFORM rrap.require_login_role(
        'rrap_verifier'
    );

    PERFORM rrap.require_principal_permission(

        NEW.verifier_id,

        'audit.verify'

    );


    IF EXISTS (

        SELECT 1

        FROM rrap.calculation_receipts AS r

        WHERE

            r.receipt_id = NEW.receipt_id

            AND r.receipt_hash =
                NEW.receipt_hash

            AND NEW.verified_at < r.created_at

    ) THEN

        RAISE EXCEPTION

            'RRAP-P006: Audit precedes its receipt';

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_audit_insert_guard

BEFORE INSERT

ON rrap.audit_results

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_audit_insert();


-- ============================================================
-- 14. Verify Receipt Compatibility With Accounting Basis
--
-- This helper validates:
--
--   Exact profile identity
--   Complete calculation
--   Additive indicator
--   Output unit
--   Calibration scope
--   Measurement semantics
--   Verified audit reference
--
-- It does not independently reproduce the formula.
-- ============================================================

CREATE FUNCTION rrap.require_compatible_receipt(

    p_receipt_id TEXT,

    p_receipt_hash TEXT,

    p_audit_id TEXT,

    p_accounting_basis_hash TEXT

)

RETURNS VOID

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_receipt rrap.calculation_receipts%ROWTYPE;

    v_basis rrap.accounting_bases%ROWTYPE;

    v_expected_semantics JSONB;

    v_energy_method TEXT;

    v_measurement_scope TEXT;

BEGIN

    SELECT *

    INTO v_receipt

    FROM rrap.calculation_receipts

    WHERE

        receipt_id = p_receipt_id

        AND receipt_hash = p_receipt_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION

            'RRAP-P007: Receipt unavailable';

    END IF;


    SELECT *

    INTO v_basis

    FROM rrap.accounting_bases

    WHERE accounting_basis_hash =
          p_accounting_basis_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION

            'RRAP-P008: Accounting basis unavailable';

    END IF;


    IF

        v_receipt.calculation_status <>
            'complete'

        OR v_receipt.result_numeric IS NULL

        OR v_receipt.result_numeric < 0

    THEN

        RAISE EXCEPTION

            'RRAP-P009: Incomplete calculation cannot enter ledger';

    END IF;


    IF

        v_receipt.aggregation_policy <>
            'additive'

        OR v_receipt.indicator = 'RP-I'

    THEN

        RAISE EXCEPTION

            'RRAP-P010: Non-additive receipt';

    END IF;


    IF

        v_receipt.profile_id <>
            v_basis.profile_id

        OR v_receipt.profile_version <>
            v_basis.profile_version

        OR v_receipt.profile_hash <>
            v_basis.profile_hash

        OR v_receipt.indicator <>
            v_basis.indicator

        OR v_receipt.output_unit <>
            v_basis.output_unit

        OR v_receipt.calibration_scope_id <>
            v_basis.calibration_scope_id

    THEN

        RAISE EXCEPTION

            'RRAP-P011: Incompatible accounting basis';

    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM rrap.audit_results AS a

        WHERE

            a.audit_id = p_audit_id

            AND a.receipt_id = p_receipt_id

            AND a.receipt_hash = p_receipt_hash

            AND a.outcome = 'verified'

    ) THEN

        RAISE EXCEPTION

            'RRAP-P012: Verified audit reference required';

    END IF;


    -- Derive accounting semantics from audited inputs.

    IF v_basis.indicator = 'RP-E' THEN

        v_expected_semantics :=
            jsonb_build_object(

                'tokenizer_id',

                v_receipt.input_snapshot #>
                    '{measurement_semantics,tokenizer_id}',

                'token_definition_id',

                v_receipt.input_snapshot #>
                    '{measurement_semantics,token_definition_id}',

                'token_overlap',

                v_receipt.input_snapshot #>
                    '{measurement_semantics,token_overlap}',

                'tool_call_scope',

                v_receipt.input_snapshot #>
                    '{measurement_semantics,tool_call_scope}'

            );


    ELSIF v_basis.indicator = 'RP-J' THEN

        -- Local conservative derivation rule:
        -- require explicit metric-level attribution evidence.

        v_energy_method :=

            v_receipt.input_snapshot #>>
            '{effective_provenance,energy_joule,metric_provenance,method}';


        v_measurement_scope :=

            v_receipt.input_snapshot #>>
            '{effective_boundaries,energy_joule,coverage}';


        IF

            v_energy_method IS NULL

            OR length(btrim(v_energy_method)) = 0

            OR v_measurement_scope IS NULL

            OR v_measurement_scope = 'unknown'

        THEN

            RAISE EXCEPTION

                'RRAP-P013: Energy attribution evidence insufficient';

        END IF;


        v_expected_semantics :=
            jsonb_build_object(

                'energy_boundary',

                v_receipt.input_snapshot #>
                    '{measurement_semantics,energy_boundary}',

                'attribution_method',

                v_energy_method,

                'measurement_scope',

                v_measurement_scope

            );

    ELSE

        RAISE EXCEPTION

            'RRAP-P010: Unsupported additive indicator';

    END IF;


    IF v_expected_semantics
        IS DISTINCT FROM v_basis.resource_semantics

    THEN

        RAISE EXCEPTION

            'RRAP-P011: Resource measurement semantics mismatch';

    END IF;

END;
$$;


-- ============================================================
-- 15. Boundary Evidence Admission Guard
--
-- Evidence is append-only and must originate from an
-- authenticated boundary verifier.
--
-- Serialize evidence changes with ledger admission.
-- ============================================================

CREATE FUNCTION rrap.guard_boundary_evidence_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_basis rrap.accounting_bases%ROWTYPE;

    v_candidate rrap.calculation_receipts%ROWTYPE;

    v_reference rrap.calculation_receipts%ROWTYPE;

BEGIN

    PERFORM rrap.require_login_role(
        'rrap_boundary_verifier'
    );

    PERFORM rrap.require_principal_permission(

        NEW.verifier_id,

        'boundary.verify'

    );

    PERFORM rrap.lock_ledger(
        NEW.ledger_id
    );


    SELECT *

    INTO STRICT v_basis

    FROM rrap.accounting_bases

    WHERE accounting_basis_hash =
          NEW.accounting_basis_hash;


    SELECT *

    INTO STRICT v_candidate

    FROM rrap.calculation_receipts

    WHERE

        receipt_id =
            NEW.candidate_receipt_id

        AND receipt_hash =
            NEW.candidate_receipt_hash;


    SELECT *

    INTO STRICT v_reference

    FROM rrap.calculation_receipts

    WHERE

        receipt_id =
            NEW.reference_receipt_id

        AND receipt_hash =
            NEW.reference_receipt_hash;


    IF

        v_candidate.profile_id <>
            v_basis.profile_id

        OR v_candidate.profile_version <>
            v_basis.profile_version

        OR v_candidate.profile_hash <>
            v_basis.profile_hash

        OR v_reference.profile_id <>
            v_basis.profile_id

        OR v_reference.profile_version <>
            v_basis.profile_version

        OR v_reference.profile_hash <>
            v_basis.profile_hash

    THEN

        RAISE EXCEPTION

            'RRAP-P011: Boundary evidence basis mismatch';

    END IF;


    IF NEW.verified_at < GREATEST(

        v_candidate.created_at,

        v_reference.created_at

    ) THEN

        RAISE EXCEPTION

            'RRAP-P014: Boundary evidence precedes referenced receipts';

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_boundary_evidence_insert_guard

BEFORE INSERT

ON rrap.boundary_evidence

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_boundary_evidence_insert();


-- ============================================================
-- 16. Resolve Effective Observation Evidence
--
-- Return the latest observation-correction receipt
-- applied to an original consumption entry.
--
-- Reversals and administrative adjustments do not erase
-- the original or corrected resource evidence.
-- ============================================================

CREATE FUNCTION rrap.effective_receipt_for_entry(

    p_ledger_id TEXT,

    p_original_ledger_event_id TEXT

)

RETURNS TEXT

LANGUAGE SQL

STABLE

SECURITY INVOKER

SET search_path TO pg_catalog, rrap

AS $$

    SELECT COALESCE(

        (

            SELECT a.correction_receipt_id

            FROM rrap.ledger_events AS a

            WHERE

                a.ledger_id = c.ledger_id

                AND a.target_ledger_event_id =
                    c.ledger_event_id

                AND a.target_ledger_event_hash =
                    c.ledger_event_hash

                AND a.accounting_basis_hash =
                    c.accounting_basis_hash

                AND a.adjustment_type =
                    'observation_correction'

                AND a.sequence > c.sequence

            ORDER BY a.sequence DESC

            LIMIT 1

        ),

        c.receipt_id

    )

    FROM rrap.ledger_events AS c

    WHERE

        c.ledger_id = p_ledger_id

        AND c.ledger_event_id =
            p_original_ledger_event_id

        AND c.event_type = 'consumption';

$$;


-- ============================================================
-- 17. Execution Ancestry Helper
--
-- Unresolved parent references remain valid observations.
-- They do not independently establish resource independence.
-- ============================================================

CREATE FUNCTION rrap.execution_is_ancestor(

    p_ancestor_id TEXT,

    p_descendant_id TEXT

)

RETURNS BOOLEAN

LANGUAGE SQL

STABLE

SECURITY INVOKER

SET search_path TO pg_catalog, rrap

AS $$

    WITH RECURSIVE ancestors(execution_id) AS (

        SELECT o.parent_execution_id

        FROM rrap.observation_events AS o

        WHERE

            o.execution_id = p_descendant_id

            AND o.parent_execution_id IS NOT NULL

        UNION

        SELECT o.parent_execution_id

        FROM rrap.observation_events AS o

        JOIN ancestors AS a

            ON o.execution_id =
                a.execution_id

        WHERE o.parent_execution_id IS NOT NULL

    )

    SELECT EXISTS (

        SELECT 1

        FROM ancestors

        WHERE execution_id = p_ancestor_id

    );

$$;


-- ============================================================
-- 18. Resource Independence Guard
--
-- Compare a candidate receipt against all accepted original
-- entries under the same ledger and accounting basis.
--
-- Fully reversed original entries remain included.
--
-- The reference implementation requires explicit trusted
-- evidence for otherwise unresolved resource relationships.
--
-- Any conflicting overlapping or unknown evidence blocks
-- admission. Evidence cannot silently overwrite history.
-- ============================================================

CREATE FUNCTION rrap.require_resource_independence(

    p_ledger_id TEXT,

    p_accounting_basis_hash TEXT,

    p_candidate_receipt_id TEXT,

    p_excluded_original_entry_id TEXT DEFAULT NULL

)

RETURNS VOID

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_candidate rrap.calculation_receipts%ROWTYPE;

    v_reference rrap.calculation_receipts%ROWTYPE;

    v_candidate_observation
        rrap.observation_events%ROWTYPE;

    v_reference_observation
        rrap.observation_events%ROWTYPE;

    v_entry RECORD;

    v_reference_receipt_id TEXT;

    v_has_disjoint BOOLEAN;

    v_has_overlapping BOOLEAN;

    v_has_unknown BOOLEAN;

BEGIN

    SELECT *

    INTO STRICT v_candidate

    FROM rrap.calculation_receipts

    WHERE receipt_id =
          p_candidate_receipt_id;


    SELECT *

    INTO STRICT v_candidate_observation

    FROM rrap.observation_events

    WHERE event_id =
          v_candidate.observation_event_id;


    FOR v_entry IN

        SELECT e.ledger_event_id

        FROM rrap.ledger_events AS e

        WHERE

            e.ledger_id = p_ledger_id

            AND e.accounting_basis_hash =
                p_accounting_basis_hash

            AND e.event_type = 'consumption'

            AND e.ledger_event_id
                IS DISTINCT FROM
                p_excluded_original_entry_id

    LOOP

        v_reference_receipt_id :=

            rrap.effective_receipt_for_entry(

                p_ledger_id,

                v_entry.ledger_event_id

            );


        SELECT *

        INTO STRICT v_reference

        FROM rrap.calculation_receipts

        WHERE receipt_id =
              v_reference_receipt_id;


        SELECT *

        INTO STRICT v_reference_observation

        FROM rrap.observation_events

        WHERE event_id =
              v_reference.observation_event_id;


        -- Same lineage must not be counted twice.

        IF

            v_candidate_observation.root_observation_event_id

            =

            v_reference_observation.root_observation_event_id

        THEN

            RAISE EXCEPTION

                'RRAP-P015: Duplicate observation lineage';

        END IF;


        -- Same execution and identical metric boundaries.

        IF

            v_candidate_observation.execution_id

            =

            v_reference_observation.execution_id

            AND

            v_candidate.input_snapshot ->
                'effective_boundaries'

            =

            v_reference.input_snapshot ->
                'effective_boundaries'

        THEN

            RAISE EXCEPTION

                'RRAP-P016: Overlapping execution resource boundary';

        END IF;


        -- Inclusive parent/child overlap.
        -- A conservative reference rule also examines
        -- metric-level boundary overrides.

        IF

            (

                rrap.execution_is_ancestor(

                    v_candidate_observation.execution_id,

                    v_reference_observation.execution_id

                )

                AND (

                    v_candidate_observation.boundary_coverage =
                        'inclusive'

                    OR EXISTS (

                        SELECT 1

                        FROM jsonb_each(

                            v_candidate.input_snapshot ->
                                'effective_boundaries'

                        ) AS m(metric_name, boundary_value)

                        WHERE

                            m.boundary_value ->> 'coverage' =
                                'inclusive'

                    )

                )

            )

            OR

            (

                rrap.execution_is_ancestor(

                    v_reference_observation.execution_id,

                    v_candidate_observation.execution_id

                )

                AND (

                    v_reference_observation.boundary_coverage =
                        'inclusive'

                    OR EXISTS (

                        SELECT 1

                        FROM jsonb_each(

                            v_reference.input_snapshot ->
                                'effective_boundaries'

                        ) AS m(metric_name, boundary_value)

                        WHERE

                            m.boundary_value ->> 'coverage' =
                                'inclusive'

                    )

                )

            )

        THEN

            RAISE EXCEPTION

                'RRAP-P016: Inclusive parent-child resource overlap';

        END IF;


        -- Explicitly unresolved metric coverage cannot
        -- establish independent admission in this reference
        -- implementation.

        IF

            EXISTS (

                SELECT 1

                FROM jsonb_each(

                    v_candidate.input_snapshot ->
                        'effective_boundaries'

                ) AS m(metric_name, boundary_value)

                WHERE

                    m.boundary_value ->> 'coverage' =
                        'unknown'

            )

            OR EXISTS (

                SELECT 1

                FROM jsonb_each(

                    v_reference.input_snapshot ->
                        'effective_boundaries'

                ) AS m(metric_name, boundary_value)

                WHERE

                    m.boundary_value ->> 'coverage' =
                        'unknown'

            )

        THEN

            RAISE EXCEPTION

                'RRAP-P017: HELD: Unknown resource boundary';

        END IF;


        -- Resolve trusted pairwise boundary evidence.
        -- Overlap is symmetric, so either pair orientation
        -- is accepted.

        SELECT

            COALESCE(

                bool_or(resource_overlap = 'disjoint'),

                FALSE

            ),

            COALESCE(

                bool_or(resource_overlap = 'overlapping'),

                FALSE

            ),

            COALESCE(

                bool_or(resource_overlap = 'unknown'),

                FALSE

            )

        INTO

            v_has_disjoint,

            v_has_overlapping,

            v_has_unknown

        FROM rrap.boundary_evidence AS b

        WHERE

            b.ledger_id = p_ledger_id

            AND b.accounting_basis_hash =
                p_accounting_basis_hash

            AND (

                (

                    b.candidate_receipt_id =
                        v_candidate.receipt_id

                    AND b.candidate_receipt_hash =
                        v_candidate.receipt_hash

                    AND b.reference_receipt_id =
                        v_reference.receipt_id

                    AND b.reference_receipt_hash =
                        v_reference.receipt_hash

                )

                OR

                (

                    b.reference_receipt_id =
                        v_candidate.receipt_id

                    AND b.reference_receipt_hash =
                        v_candidate.receipt_hash

                    AND b.candidate_receipt_id =
                        v_reference.receipt_id

                    AND b.candidate_receipt_hash =
                        v_reference.receipt_hash

                )

            );


        IF v_has_overlapping THEN

            RAISE EXCEPTION

                'RRAP-P016: Verified resource overlap';

        END IF;


        IF v_has_unknown OR NOT v_has_disjoint THEN

            RAISE EXCEPTION

                'RRAP-P017: HELD: Resource independence not established';

        END IF;

    END LOOP;

END;
$$;


-- ============================================================
-- 19. Ledger Admission Guard
--
-- All accepted ledger insertions pass through this guard.
--
-- Responsibilities:
--
--   Identity replay
--   Sequence continuity
--   Exact accounting basis
--   Test-profile isolation
--   Receipt and audit compatibility
--   Consumption amount equality
--   Duplicate prevention
--   Resource independence
--   Adjustment authorization
--   Correction lineage
--   Nonnegative effective consumption
--   Exact full reversal
--
-- Accepted events remain immutable.
-- ============================================================

CREATE FUNCTION rrap.guard_ledger_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_existing rrap.ledger_events%ROWTYPE;

    v_target rrap.ledger_events%ROWTYPE;

    v_basis rrap.accounting_bases%ROWTYPE;

    v_receipt rrap.calculation_receipts%ROWTYPE;

    v_corrected_receipt
        rrap.calculation_receipts%ROWTYPE;

    v_previous_receipt
        rrap.calculation_receipts%ROWTYPE;

    v_observation rrap.observation_events%ROWTYPE;

    v_corrected_observation
        rrap.observation_events%ROWTYPE;

    v_head BIGINT;

    v_amount NUMERIC;

    v_current_effective NUMERIC;

    v_new_effective NUMERIC;

    v_expected_delta NUMERIC;

    v_previous_receipt_id TEXT;

    v_allow_test_profiles BOOLEAN;

BEGIN

    PERFORM rrap.require_login_role(
        'rrap_accountant'
    );

    PERFORM rrap.lock_ledger(
        NEW.ledger_id
    );


    -- BEFORE INSERT triggers must derive the amount from
    -- amount_text rather than generated amount_numeric.

    v_amount := NEW.amount_text::NUMERIC;


    -- Adjustment replay also requires adjustment privileges.

    IF NEW.event_type = 'adjustment' THEN

        PERFORM rrap.require_login_role(
            'rrap_adjuster'
        );

        PERFORM rrap.require_principal_permission(

            NEW.authorized_by,

            'ledger.adjustment.create'

        );


        IF NEW.adjustment_type =
           'observation_correction'

        THEN

            PERFORM rrap.require_principal_permission(

                NEW.authorized_by,

                'ledger.observation_correction.apply'

            );

        END IF;


        IF NEW.adjustment_type = 'reversal' THEN

            PERFORM rrap.require_principal_permission(

                NEW.authorized_by,

                'ledger.reversal.create'

            );

        END IF;

    END IF;


    -- Identity replay must be evaluated before sequence checks.

    SELECT *

    INTO v_existing

    FROM rrap.ledger_events

    WHERE

        ledger_id = NEW.ledger_id

        AND ledger_event_id =
            NEW.ledger_event_id;


    IF FOUND THEN

        IF

            v_existing.ledger_event_hash =
                NEW.ledger_event_hash

            AND v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.payload =
                NEW.payload

        THEN

            RETURN NULL;

        END IF;


        RAISE EXCEPTION

            'RPL-E004: Conflicting ledger event identity';

    END IF;


    -- Sequence continuity.

    SELECT COALESCE(

        MAX(e.sequence),

        0

    )

    INTO v_head

    FROM rrap.ledger_events AS e

    WHERE e.ledger_id =
          NEW.ledger_id;


    IF NEW.sequence <> v_head + 1 THEN

        RAISE EXCEPTION

            'RPL-E005: Expected sequence %, received %',

            v_head + 1,

            NEW.sequence;

    END IF;


    -- Exact accounting basis.

    SELECT *

    INTO v_basis

    FROM rrap.accounting_bases

    WHERE accounting_basis_hash =
          NEW.accounting_basis_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION

            'RRAP-P008: Accounting basis unavailable';

    END IF;


    IF

        NEW.payload -> 'accounting_basis'

        IS DISTINCT FROM v_basis.payload

        OR NEW.profile_id <>
            v_basis.profile_id

        OR NEW.profile_version <>
            v_basis.profile_version

        OR NEW.profile_hash <>
            v_basis.profile_hash

    THEN

        RAISE EXCEPTION

            'RRAP-P011: Accounting basis mismatch';

    END IF;


    -- Test-only profile isolation.
    -- RP-E-001 v1.1.0 is the test-only profile registered
    -- in the RRAP v0.1 reference registry.

    SELECT COALESCE(

        (

            SELECT p.allow_test_profiles

            FROM rrap.ledger_policies AS p

            WHERE p.ledger_id =
                  NEW.ledger_id

        ),

        FALSE

    )

    INTO v_allow_test_profiles;


    IF

        NEW.profile_id = 'RP-E-001'

        AND NEW.profile_version = '1.1.0'

        AND NOT v_allow_test_profiles

    THEN

        RAISE EXCEPTION

            'RRAP-P018: Test-only profile prohibited in operational ledger';

    END IF;


    -- ========================================================
    -- 19-A. Consumption Admission
    -- ========================================================

    IF NEW.event_type = 'consumption' THEN

        IF v_amount < 0 THEN

            RAISE EXCEPTION

                'RRAP-P019: Negative original consumption';

        END IF;


        PERFORM rrap.require_compatible_receipt(

            NEW.receipt_id,

            NEW.receipt_hash,

            NEW.audit_id,

            NEW.accounting_basis_hash

        );


        SELECT *

        INTO STRICT v_receipt

        FROM rrap.calculation_receipts

        WHERE receipt_id =
              NEW.receipt_id;


        SELECT *

        INTO STRICT v_observation

        FROM rrap.observation_events

        WHERE event_id =
              NEW.observation_event_id;


        IF

            v_receipt.observation_event_id

            IS DISTINCT FROM
                NEW.observation_event_id

            OR v_receipt.observation_hash

            IS DISTINCT FROM
                NEW.observation_hash

            OR v_observation.root_observation_event_id

            IS DISTINCT FROM
                NEW.root_observation_event_id

        THEN

            RAISE EXCEPTION

                'RRAP-P020: Observation binding mismatch';

        END IF;


        IF v_amount IS DISTINCT FROM
           v_receipt.result_numeric

        THEN

            RAISE EXCEPTION

                'RRAP-P021: Consumption amount differs from receipt';

        END IF;


        IF EXISTS (

            SELECT 1

            FROM rrap.audit_results AS a

            WHERE

                a.audit_id = NEW.audit_id

                AND a.verified_at >
                    NEW.recorded_at

        ) THEN

            RAISE EXCEPTION

                'RRAP-P022: Ledger recording precedes audit';

        END IF;


        -- Reference policy:
        -- correction records enter accounting through an
        -- adjustment, not as independent original consumption.

        IF v_observation.event_type <>
           'observation'

        THEN

            RAISE EXCEPTION

                'RRAP-P015: Correction cannot enter as original consumption';

        END IF;


        IF EXISTS (

            SELECT 1

            FROM rrap.ledger_events AS e

            WHERE

                e.ledger_id = NEW.ledger_id

                AND e.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND e.event_type = 'consumption'

                AND (

                    e.observation_event_id =
                        NEW.observation_event_id

                    OR e.root_observation_event_id =
                        NEW.root_observation_event_id

                )

        ) THEN

            RAISE EXCEPTION

                'RRAP-P015: Duplicate consumption';

        END IF;


        -- Even the first consumption must have a declared
        -- usable resource boundary.

        IF EXISTS (

            SELECT 1

            FROM jsonb_each(

                v_receipt.input_snapshot ->
                    'effective_boundaries'

            ) AS m(metric_name, boundary_value)

            WHERE

                m.boundary_value ->> 'coverage' =
                    'unknown'

        ) THEN

            RAISE EXCEPTION

                'RRAP-P017: HELD: Unknown effective resource boundary';

        END IF;


        PERFORM rrap.require_resource_independence(

            NEW.ledger_id,

            NEW.accounting_basis_hash,

            NEW.receipt_id,

            NULL

        );


        RETURN NEW;

    END IF;


    -- ========================================================
    -- 19-B. Adjustment Admission
    -- ========================================================

    IF NEW.event_type <> 'adjustment' THEN

        RAISE EXCEPTION

            'RRAP-P023: Unsupported ledger event type';

    END IF;


    IF v_amount = 0 THEN

        RAISE EXCEPTION

            'RRAP-P024: Zero adjustment is prohibited';

    END IF;


    SELECT *

    INTO v_target

    FROM rrap.ledger_events

    WHERE

        ledger_id = NEW.ledger_id

        AND ledger_event_id =
            NEW.target_ledger_event_id

        AND ledger_event_hash =
            NEW.target_ledger_event_hash

        AND accounting_basis_hash =
            NEW.accounting_basis_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION

            'RRAP-P025: Invalid adjustment target';

    END IF;


    IF

        v_target.event_type <>
            'consumption'

        OR v_target.sequence >=
            NEW.sequence

    THEN

        RAISE EXCEPTION

            'RRAP-P025: Adjustment must target earlier original consumption';

    END IF;


    -- Compute current effective consumption exactly.

    SELECT

        v_target.amount_numeric

        +

        COALESCE(

            SUM(a.amount_numeric),

            0.000000::NUMERIC

        )

    INTO v_current_effective

    FROM rrap.ledger_events AS a

    WHERE

        a.ledger_id = NEW.ledger_id

        AND a.accounting_basis_hash =
            NEW.accounting_basis_hash

        AND a.event_type = 'adjustment'

        AND a.target_ledger_event_id =
            v_target.ledger_event_id

        AND a.target_ledger_event_hash =
            v_target.ledger_event_hash

        AND a.sequence < NEW.sequence;


    v_new_effective :=

        v_current_effective + v_amount;


    IF

        v_current_effective < 0

        OR v_new_effective < 0

    THEN

        RAISE EXCEPTION

            'RRAP-P026: Negative effective consumption';

    END IF;


    -- ========================================================
    -- 19-C. Full Reversal
    -- ========================================================

    IF NEW.adjustment_type = 'reversal' THEN

        IF

            v_amount >= 0

            OR v_amount <>
                -v_current_effective

            OR v_new_effective <> 0

        THEN

            RAISE EXCEPTION

                'RRAP-P027: Invalid full reversal amount';

        END IF;


        -- Reference policy: reversal is an authorized
        -- accounting cancellation, not a new observation.

        IF

            NEW.correction_receipt_id IS NOT NULL

            OR NEW.correction_receipt_hash IS NOT NULL

            OR NEW.correction_audit_id IS NOT NULL

        THEN

            RAISE EXCEPTION

                'RRAP-P027: Reversal must not introduce correction evidence';

        END IF;


        RETURN NEW;

    END IF;


    -- ========================================================
    -- 19-D. Correction Evidence
    -- ========================================================

    IF

        v_amount > 0

        OR NEW.adjustment_type =
            'observation_correction'

    THEN

        IF

            NEW.correction_receipt_id IS NULL

            OR NEW.correction_receipt_hash IS NULL

            OR NEW.correction_audit_id IS NULL

        THEN

            RAISE EXCEPTION

                'RRAP-P028: Verified correction evidence required';

        END IF;

    END IF;


    -- Prevent correction receipt reuse.

    IF NEW.correction_receipt_id IS NOT NULL THEN

        IF EXISTS (

            SELECT 1

            FROM rrap.ledger_events AS a

            WHERE

                a.ledger_id = NEW.ledger_id

                AND a.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND a.correction_receipt_id =
                    NEW.correction_receipt_id

        ) THEN

            RAISE EXCEPTION

                'RRAP-P029: Correction receipt already applied';

        END IF;


        PERFORM rrap.require_compatible_receipt(

            NEW.correction_receipt_id,

            NEW.correction_receipt_hash,

            NEW.correction_audit_id,

            NEW.accounting_basis_hash

        );


        SELECT *

        INTO STRICT v_corrected_receipt

        FROM rrap.calculation_receipts

        WHERE receipt_id =
              NEW.correction_receipt_id;


        SELECT *

        INTO STRICT v_corrected_observation

        FROM rrap.observation_events

        WHERE event_id =
              v_corrected_receipt.observation_event_id;


        IF

            v_corrected_observation.root_observation_event_id

            IS DISTINCT FROM
                v_target.root_observation_event_id

            OR v_corrected_observation.event_type <>
                'correction'

        THEN

            RAISE EXCEPTION

                'RRAP-P030: Correction observation lineage mismatch';

        END IF;


        IF EXISTS (

            SELECT 1

            FROM rrap.audit_results AS a

            WHERE

                a.audit_id =
                    NEW.correction_audit_id

                AND a.verified_at >
                    NEW.recorded_at

        ) THEN

            RAISE EXCEPTION

                'RRAP-P022: Adjustment precedes correction audit';

        END IF;


        -- A receipt-supported correction must use the
        -- exact difference from current effective amount.

        v_expected_delta :=

            v_corrected_receipt.result_numeric

            -

            v_current_effective;


        IF v_amount IS DISTINCT FROM
           v_expected_delta

        THEN

            RAISE EXCEPTION

                'RRAP-P031: Incorrect correction delta';

        END IF;


        -- Conservative local policy:
        -- corrections supported by new observation evidence
        -- must be classified as observation_correction.

        IF NEW.adjustment_type <>
           'observation_correction'

        THEN

            RAISE EXCEPTION

                'RRAP-P032: Observation correction classification required';

        END IF;


        -- Resolve the latest applied observation evidence.

        v_previous_receipt_id :=

            rrap.effective_receipt_for_entry(

                NEW.ledger_id,

                v_target.ledger_event_id

            );


        SELECT *

        INTO STRICT v_previous_receipt

        FROM rrap.calculation_receipts

        WHERE receipt_id =
              v_previous_receipt_id;


        -- Apply correction lineage in order.

        IF

            v_corrected_observation.supersedes_event_id

            IS DISTINCT FROM

            v_previous_receipt.observation_event_id

        THEN

            RAISE EXCEPTION

                'RRAP-P030: Correction does not extend applied lineage';

        END IF;


        -- Reference implementation accepts ordinary value
        -- corrections without expanding measurement scope.
        --
        -- Boundary-changing corrections require a separate
        -- reconciliation workflow outside this SQL profile.

        IF

            v_corrected_receipt.input_snapshot ->
                'effective_boundaries'

            IS DISTINCT FROM

            v_previous_receipt.input_snapshot ->
                'effective_boundaries'

        THEN

            RAISE EXCEPTION

                'RRAP-P033: HELD: Boundary-changing correction requires reconciliation';

        END IF;


        -- Re-establish independence against other entries
        -- using the corrected receipt.

        PERFORM rrap.require_resource_independence(

            NEW.ledger_id,

            NEW.accounting_basis_hash,

            NEW.correction_receipt_id,

            v_target.ledger_event_id

        );

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_ledger_insert_guard

BEFORE INSERT

ON rrap.ledger_events

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_ledger_insert();


-- ============================================================
-- 20. Accounting Basis Registration Guard
-- ============================================================

CREATE FUNCTION rrap.guard_basis_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
DECLARE

    v_existing rrap.accounting_bases%ROWTYPE;

BEGIN

    PERFORM rrap.require_login_role(
        'rrap_accountant'
    );

    PERFORM rrap.require_admission_isolation();

    PERFORM pg_advisory_xact_lock(
        1381122384,
        4
    );


    SELECT *

    INTO v_existing

    FROM rrap.accounting_bases

    WHERE accounting_basis_hash =
          NEW.accounting_basis_hash;


    IF FOUND THEN

        IF

            v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.payload =
                NEW.payload

        THEN

            RETURN NULL;

        END IF;


        RAISE EXCEPTION

            'RRAP-P034: Conflicting accounting basis identity';

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_basis_insert_guard

BEFORE INSERT

ON rrap.accounting_bases

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_basis_insert();


-- ============================================================
-- 21. Ledger Container Registration Guard
-- ============================================================

CREATE FUNCTION rrap.guard_ledger_container_insert()

RETURNS TRIGGER

LANGUAGE plpgsql

SECURITY DEFINER

SET search_path TO pg_catalog, rrap

AS $$
BEGIN

    PERFORM rrap.require_login_role(
        'rrap_accountant'
    );

    RETURN NEW;

END;
$$;


CREATE TRIGGER rrap_ledger_container_insert_guard

BEFORE INSERT

ON rrap.ledgers

FOR EACH ROW

EXECUTE FUNCTION
    rrap.guard_ledger_container_insert();


-- ============================================================
-- 22. Privilege Reset
--
-- Reference roles must not own RRAP tables or functions.
--
-- Remove default public access before granting the
-- minimum required privileges.
--
-- Existing privileges granted to unrelated database roles
-- must be reviewed separately by the deployment administrator.
-- ============================================================

REVOKE ALL ON SCHEMA rrap FROM PUBLIC;

REVOKE ALL ON ALL TABLES
    IN SCHEMA rrap
    FROM PUBLIC;

REVOKE ALL ON ALL FUNCTIONS
    IN SCHEMA rrap
    FROM PUBLIC;

REVOKE ALL ON SCHEMA rrap

    FROM

        rrap_reader,

        rrap_observer,

        rrap_profile_registrar,

        rrap_calculator,

        rrap_verifier,

        rrap_boundary_verifier,

        rrap_accountant,

        rrap_adjuster;


REVOKE ALL ON ALL TABLES IN SCHEMA rrap

    FROM

        rrap_reader,

        rrap_observer,

        rrap_profile_registrar,

        rrap_calculator,

        rrap_verifier,

        rrap_boundary_verifier,

        rrap_accountant,

        rrap_adjuster;


REVOKE ALL ON ALL FUNCTIONS IN SCHEMA rrap

    FROM

        rrap_reader,

        rrap_observer,

        rrap_profile_registrar,

        rrap_calculator,

        rrap_verifier,

        rrap_boundary_verifier,

        rrap_accountant,

        rrap_adjuster;


-- ============================================================
-- 23. Schema Usage
-- ============================================================

GRANT USAGE ON SCHEMA rrap

    TO

        rrap_reader,

        rrap_observer,

        rrap_profile_registrar,

        rrap_calculator,

        rrap_verifier,

        rrap_boundary_verifier,

        rrap_accountant,

        rrap_adjuster;


-- ============================================================
-- 24. Reader Privileges
--
-- Grant only explicitly selected protocol records and views.
-- Local authorization tables are not exposed to readers.
-- ============================================================

GRANT SELECT ON

    rrap.observation_events,

    rrap.formula_profiles,

    rrap.calculation_receipts,

    rrap.audit_results,

    rrap.accounting_bases,

    rrap.ledgers,

    rrap.ledger_events

TO rrap_reader;


GRANT SELECT ON

    rrap.v_observation_metrics,

    rrap.v_measurement_coverage,

    rrap.v_current_observations,

    rrap.v_calculation_results,

    rrap.v_audit_history,

    rrap.v_latest_audit_results,

    rrap.v_verified_receipts,

    rrap.v_ledger_receipt_candidates,

    rrap.v_ledger_event_history,

    rrap.v_effective_consumption,

    rrap.v_ledger_basis_totals,

    rrap.v_daily_resource_accounting,

    rrap.v_execution_outcome_totals,

    rrap.v_receipt_measurement_classes,

    rrap.v_effective_consumption_evidence,

    rrap.v_measurement_class_totals,

    rrap.v_ledger_running_history,

    rrap.v_entry_running_history,

    rrap.v_ledger_integrity_summary

TO rrap_reader;


GRANT EXECUTE ON FUNCTION

    rrap.project_basis_at(
        TEXT,
        TEXT,
        BIGINT
    ),

    rrap.project_basis_json_at(
        TEXT,
        TEXT,
        BIGINT
    ),

    rrap.sha256_bytes(BYTEA),

    rrap.matches_json_payload(BYTEA, JSONB)

TO rrap_reader;


-- ============================================================
-- 25. Trusted Writer Privileges
--
-- No UPDATE, DELETE, TRUNCATE or ownership privileges
-- are granted to operational roles.
-- ============================================================

GRANT SELECT, INSERT

    ON rrap.observation_events

    TO rrap_observer;


GRANT SELECT, INSERT

    ON rrap.formula_profiles

    TO rrap_profile_registrar;


GRANT SELECT

    ON

        rrap.observation_events,

        rrap.formula_profiles

    TO rrap_calculator;


GRANT SELECT, INSERT

    ON rrap.calculation_receipts

    TO rrap_calculator;


GRANT SELECT

    ON

        rrap.observation_events,

        rrap.formula_profiles,

        rrap.calculation_receipts

    TO rrap_verifier;


GRANT SELECT, INSERT

    ON rrap.audit_results

    TO rrap_verifier;


GRANT SELECT

    ON

        rrap.observation_events,

        rrap.calculation_receipts,

        rrap.accounting_bases,

        rrap.ledgers,

        rrap.ledger_events

    TO rrap_boundary_verifier;


GRANT SELECT, INSERT

    ON rrap.boundary_evidence

    TO rrap_boundary_verifier;


GRANT SELECT

    ON

        rrap.observation_events,

        rrap.formula_profiles,

        rrap.calculation_receipts,

        rrap.audit_results,

        rrap.boundary_evidence

    TO rrap_accountant;


GRANT SELECT, INSERT

    ON

        rrap.accounting_bases,

        rrap.ledgers,

        rrap.ledger_events

    TO rrap_accountant;


GRANT SELECT

    ON rrap.ledger_events

    TO rrap_adjuster;


-- Constraint helpers must remain executable by roles
-- that insert records subject to hash checks.

GRANT EXECUTE ON FUNCTION

    rrap.sha256_bytes(BYTEA),

    rrap.matches_json_payload(BYTEA, JSONB)

TO

    rrap_observer,

    rrap_profile_registrar,

    rrap_calculator,

    rrap_accountant;


-- ============================================================
-- 26. Documentation
-- ============================================================

COMMENT ON TABLE rrap.authorized_principals IS

    'Local authenticated login-to-principal permission registry.';


COMMENT ON TABLE rrap.ledger_policies IS

    'Local deployment policy controlling test-only profile admission.';


COMMENT ON TABLE rrap.boundary_evidence IS

    'Append-only trusted pairwise resource independence evidence.';


COMMENT ON FUNCTION rrap.reject_record_mutation() IS

    'Reject UPDATE, DELETE and TRUNCATE of accepted records.';


COMMENT ON FUNCTION rrap.lock_ledger(TEXT) IS

    'Serialize ledger admission using a transaction-scoped row lock.';


COMMENT ON FUNCTION rrap.guard_observation_insert() IS

    'Protect observation identity, correction lineage and execution hierarchy.';


COMMENT ON FUNCTION rrap.guard_audit_insert() IS

    'Require an authenticated and locally authorized audit verifier.';


COMMENT ON FUNCTION rrap.guard_ledger_insert() IS

    'Enforce reference ledger admission and adjustment invariants.';


-- ============================================================
-- 27. Deployment Requirements
--
-- Before operational use:
--
--   1. Use a dedicated UTF-8 PostgreSQL database.
--
--   2. Install schema.sql, views.sql and this file in order.
--
--   3. Ensure a trusted non-operational owner controls
--      all SECURITY DEFINER functions and RRAP tables.
--
--   4. Review existing roles, inherited privileges and
--      schema CREATE privileges.
--
--   5. Assign operational roles to authenticated login
--      accounts. Do not grant administrative ownership.
--
--   6. Register verifier and adjustment principal mappings.
--
--   7. Validate complete normative JSON schemas and strict
--      RP-CANON-001 canonicalization before insertion.
--
--   8. Independently reproduce receipts in the trusted
--      verifier service.
--
--   9. Establish resource independence evidence before
--      admitting additional consumption.
--
--  10. Use one ledger admission per transaction for the
--      reference deployment. Retry aborted transactions
--      only after repeating all required checks.
--
--  11. Treat HELD exceptions as non-admission outcomes.
--      Roll back the failed transaction or savepoint.
--
--  12. Revalidate any records imported before installation
--      of the protection layer.
--
--  13. Maintain external backups and trusted checkpoints.
--
--  14. Run database integration and concurrency tests
--      before declaring operational conformance.
--
-- This file does not protect against database superusers,
-- privileged owners, compromised trusted services or
-- coordinated replacement of all trusted records.
--
-- It is a conservative PostgreSQL reference profile,
-- not a complete implementation of every RRAP requirement.
-- ============================================================

COMMIT;

-- End of sql/audit-protection.sql
