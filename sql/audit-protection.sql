-- ============================================================
-- Reasoning Resource Accounting Protocol (RRAP)
-- PostgreSQL Reference Protection Layer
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
--   Protect accepted records and enforce ledger invariants.
--
-- Trust model:
--   Application validation and database authorization
--   remain mandatory.
-- ============================================================

BEGIN;

SET LOCAL search_path TO rrap, public;

-- ============================================================
-- 1. Append-only Record Protection
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.reject_record_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
BEGIN

    RAISE EXCEPTION
        'RRAP append-only violation: % on %.%',
        TG_OP,
        TG_TABLE_SCHEMA,
        TG_TABLE_NAME
    USING ERRCODE = '55000';

END;
$$;


-- ============================================================
-- 2. Trusted Resource Independence Evidence
--
-- This table stores independently established boundary
-- decisions supplied through a trusted verification path.
--
-- Different identifiers alone do not prove independence.
--
-- Do not grant INSERT on this table to ordinary agents
-- or untrusted observation producers.
-- ============================================================

CREATE TABLE rrap.resource_independence_evidence (

    ledger_id rrap.identifier NOT NULL,

    accounting_basis_hash rrap.sha256_hash NOT NULL,

    existing_event_id rrap.identifier NOT NULL,

    existing_observation_hash rrap.sha256_hash NOT NULL,

    candidate_event_id rrap.identifier NOT NULL,

    candidate_observation_hash rrap.sha256_hash NOT NULL,

    decision TEXT NOT NULL
        CHECK (
            decision IN (
                'disjoint',
                'overlapping',
                'unknown'
            )
        ),

    verifier_id rrap.identifier NOT NULL,

    verified_at TIMESTAMPTZ NOT NULL,

    evidence_reference TEXT NOT NULL
        CHECK (
            length(btrim(evidence_reference)) > 0
        ),

    PRIMARY KEY (
        ledger_id,
        accounting_basis_hash,
        existing_event_id,
        candidate_event_id
    ),

    FOREIGN KEY (ledger_id)
        REFERENCES rrap.ledgers(ledger_id),

    FOREIGN KEY (accounting_basis_hash)
        REFERENCES rrap.accounting_bases(
            accounting_basis_hash
        ),

    FOREIGN KEY (
        existing_event_id,
        existing_observation_hash
    )
        REFERENCES rrap.observation_events(
            event_id,
            observation_hash
        ),

    FOREIGN KEY (
        candidate_event_id,
        candidate_observation_hash
    )
        REFERENCES rrap.observation_events(
            event_id,
            observation_hash
        ),

    CHECK (
        existing_event_id <> candidate_event_id
    )

);


-- ============================================================
-- 3. Adjustment Authority Registry
--
-- Bind database login identities to authorized operators.
--
-- JSON authorized_by values are not independently trusted.
--
-- Registry administration must remain separate from
-- ordinary ledger writers.
-- ============================================================

CREATE TABLE rrap.adjustment_authorities (

    database_principal NAME NOT NULL,

    authority_id rrap.identifier NOT NULL,

    ledger_id rrap.identifier NOT NULL,

    adjustment_type TEXT NOT NULL
        CHECK (
            adjustment_type IN (
                'correction',
                'reversal',
                'observation_correction',
                'administrative'
            )
        ),

    PRIMARY KEY (
        database_principal,
        authority_id,
        ledger_id,
        adjustment_type
    ),

    FOREIGN KEY (ledger_id)
        REFERENCES rrap.ledgers(ledger_id)

);


-- ============================================================
-- 4. Trusted Verifier Registry
--
-- Bind database login identities to permitted verifier IDs.
-- ============================================================

CREATE TABLE rrap.trusted_verifiers (

    database_principal NAME NOT NULL,

    verifier_id rrap.identifier NOT NULL,

    PRIMARY KEY (
        database_principal,
        verifier_id
    )

);


-- ============================================================
-- 5. Transaction Isolation Guard
--
-- Reference admission uses READ COMMITTED with explicit
-- transaction-scoped locking.
--
-- Other isolation modes require a separately validated
-- concurrency strategy.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.require_read_committed()
RETURNS VOID
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
BEGIN

    IF current_setting('transaction_isolation')
        <> 'read committed'
    THEN

        RAISE EXCEPTION
            'RRAP reference admission requires READ COMMITTED'
        USING ERRCODE = '25000';

    END IF;

END;
$$;


-- ============================================================
-- 6. Observation Admission Guard
--
-- Protect execution hierarchy and correction lineage.
--
-- A global transaction advisory lock serializes observation
-- admission in this minimal reference implementation.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.guard_observation_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
DECLARE

    v_previous rrap.observation_events%ROWTYPE;

    v_existing rrap.observation_events%ROWTYPE;

    v_cycle BOOLEAN;

BEGIN

    PERFORM rrap.require_read_committed();

    PERFORM pg_advisory_xact_lock(741001, 1);


    -- --------------------------------------------------------
    -- Idempotent replay and immutable observation identity
    -- --------------------------------------------------------

    SELECT o.*
    INTO v_existing

    FROM rrap.observation_events AS o

    WHERE o.event_id = NEW.event_id;


    IF FOUND THEN

        IF v_existing.observation_hash =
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
            'RPLOG-E003: Observation identity conflict: %',
            NEW.event_id;

    END IF;


    -- --------------------------------------------------------
    -- Execution parent consistency
    -- --------------------------------------------------------

    IF NEW.parent_execution_id =
        NEW.execution_id
    THEN

        RAISE EXCEPTION
            'RPLOG-E010: Self-parent execution';

    END IF;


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


    -- --------------------------------------------------------
    -- Detect execution hierarchy cycles
    -- --------------------------------------------------------

    IF NEW.parent_execution_id IS NOT NULL THEN

        WITH RECURSIVE ancestors(execution_id) AS (

            SELECT NEW.parent_execution_id::TEXT

            UNION

            SELECT o.parent_execution_id::TEXT

            FROM rrap.observation_events AS o

            JOIN ancestors AS a

                ON o.execution_id =
                   a.execution_id

            WHERE o.parent_execution_id IS NOT NULL

        )

        SELECT EXISTS (

            SELECT 1

            FROM ancestors

            WHERE execution_id =
                  NEW.execution_id

        )

        INTO v_cycle;


        IF v_cycle THEN

            RAISE EXCEPTION
                'RPLOG-E010: Execution hierarchy cycle';

        END IF;

    END IF;


    -- --------------------------------------------------------
    -- Original observation
    -- --------------------------------------------------------

    IF NEW.event_type = 'observation' THEN

        IF NEW.root_observation_event_id
            IS DISTINCT FROM NEW.event_id
        THEN

            RAISE EXCEPTION
                'RPLOG-E013: Invalid observation root';

        END IF;

        RETURN NEW;

    END IF;


    -- --------------------------------------------------------
    -- Correction reference and identity
    -- --------------------------------------------------------

    IF NEW.event_type = 'correction' THEN

        SELECT o.*

        INTO v_previous

        FROM rrap.observation_events AS o

        WHERE o.event_id =
              NEW.supersedes_event_id;


        IF NOT FOUND THEN

            RAISE EXCEPTION
                'RPLOG-E013: Missing correction target';

        END IF;


        IF NEW.execution_id
            IS DISTINCT FROM v_previous.execution_id

            OR NEW.boundary_id
                IS DISTINCT FROM v_previous.boundary_id

            OR NEW.root_observation_event_id
                IS DISTINCT FROM
                v_previous.root_observation_event_id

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
                'RPLOG-E014: Conflicting correction branch';

        END IF;


        RETURN NEW;

    END IF;


    RAISE EXCEPTION
        'RPLOG-E001: Unsupported observation event type';

END;
$$;


-- ============================================================
-- 7. Formula Profile Identity Guard
--
-- Historical definitions cannot be replaced.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.guard_profile_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
DECLARE

    v_existing rrap.formula_profiles%ROWTYPE;

BEGIN

    PERFORM rrap.require_read_committed();

    PERFORM pg_advisory_xact_lock(741001, 2);


    SELECT p.*

    INTO v_existing

    FROM rrap.formula_profiles AS p

    WHERE
        p.profile_id = NEW.profile_id

        AND p.profile_version =
            NEW.profile_version;


    IF FOUND THEN

        IF v_existing.profile_hash =
            NEW.profile_hash

            AND v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.payload =
                NEW.payload

        THEN

            RETURN NULL;

        END IF;


        RAISE EXCEPTION
            'RRAP-E005: Conflicting formula profile identity';

    END IF;


    RETURN NEW;

END;
$$;


-- ============================================================
-- 8. Calculation Receipt Identity Guard
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.guard_receipt_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
DECLARE

    v_existing rrap.calculation_receipts%ROWTYPE;

BEGIN

    PERFORM rrap.require_read_committed();

    PERFORM pg_advisory_xact_lock(741001, 3);


    SELECT r.*

    INTO v_existing

    FROM rrap.calculation_receipts AS r

    WHERE r.receipt_id = NEW.receipt_id;


    IF FOUND THEN

        IF v_existing.receipt_hash =
            NEW.receipt_hash

            AND v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.input_snapshot_bytes =
                NEW.input_snapshot_bytes

            AND v_existing.payload =
                NEW.payload

        THEN

            RETURN NULL;

        END IF;


        RAISE EXCEPTION
            'RPA-E004: Calculation receipt identity conflict';

    END IF;


    RETURN NEW;

END;
$$;


-- ============================================================
-- 9. Trusted Audit Registration
--
-- session_user is the authenticated database login.
--
-- This guard verifies authorization to record an audit.
-- It does not independently execute the formula.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.guard_audit_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
BEGIN

    IF NOT EXISTS (

        SELECT 1

        FROM rrap.trusted_verifiers AS v

        WHERE
            v.database_principal = session_user

            AND v.verifier_id = NEW.verifier_id

    ) THEN

        RAISE EXCEPTION
            'RRAP: Unauthorized audit verifier'
        USING ERRCODE = '42501';

    END IF;


    RETURN NEW;

END;
$$;


-- ============================================================
-- 10. Trusted Boundary Evidence Registration
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.guard_independence_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
BEGIN

    IF NOT EXISTS (

        SELECT 1

        FROM rrap.trusted_verifiers AS v

        WHERE
            v.database_principal = session_user

            AND v.verifier_id = NEW.verifier_id

    ) THEN

        RAISE EXCEPTION
            'RRAP: Unauthorized resource boundary verifier'
        USING ERRCODE = '42501';

    END IF;


    RETURN NEW;

END;
$$;


-- ============================================================
-- 11. Receipt and Accounting Basis Compatibility
--
-- Verify the exact profile and measurement semantics.
--
-- RP-J uses the effective energy boundary and an explicit
-- provenance method as the reference attribution method.
--
-- Missing attribution evidence prevents admission.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.receipt_matches_basis(

    p_receipt_id TEXT,

    p_basis_hash TEXT

)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SET search_path TO pg_catalog, rrap
AS $$
DECLARE

    v_receipt rrap.calculation_receipts%ROWTYPE;

    v_basis rrap.accounting_bases%ROWTYPE;

    v_semantics JSONB;

    v_expected JSONB;

    v_energy_method TEXT;

    v_energy_scope TEXT;

BEGIN

    SELECT r.*

    INTO v_receipt

    FROM rrap.calculation_receipts AS r

    WHERE r.receipt_id = p_receipt_id;


    IF NOT FOUND THEN

        RETURN FALSE;

    END IF;


    SELECT b.*

    INTO v_basis

    FROM rrap.accounting_bases AS b

    WHERE b.accounting_basis_hash =
          p_basis_hash;


    IF NOT FOUND THEN

        RETURN FALSE;

    END IF;


    IF v_receipt.calculation_status <> 'complete'

        OR v_receipt.aggregation_policy <> 'additive'

        OR v_receipt.result_numeric IS NULL

        OR v_receipt.profile_id <>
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

        RETURN FALSE;

    END IF;


    v_semantics :=
        v_receipt.input_snapshot
            -> 'measurement_semantics';


    IF v_basis.indicator = 'RP-E' THEN

        v_expected := jsonb_build_object(

            'tokenizer_id',
            v_semantics -> 'tokenizer_id',

            'token_definition_id',
            v_semantics -> 'token_definition_id',

            'token_overlap',
            v_semantics -> 'token_overlap',

            'tool_call_scope',
            v_semantics -> 'tool_call_scope'

        );


        RETURN
            v_expected = v_basis.resource_semantics;

    END IF;


    IF v_basis.indicator = 'RP-J' THEN

        v_energy_method :=

            v_receipt.input_snapshot #>>
            '{effective_provenance,energy_joule,metric_provenance,method}';


        v_energy_scope :=

            v_receipt.input_snapshot #>>
            '{effective_boundaries,energy_joule,coverage}';


        IF v_energy_method IS NULL

            OR length(btrim(v_energy_method)) = 0

            OR v_energy_scope IS NULL

            OR v_energy_scope NOT IN (
                'self_only',
                'inclusive',
                'partial'
            )

        THEN

            RETURN FALSE;

        END IF;


        v_expected := jsonb_build_object(

            'energy_boundary',
            v_semantics -> 'energy_boundary',

            'attribution_method',
            v_energy_method,

            'measurement_scope',
            v_energy_scope

        );


        RETURN
            v_expected = v_basis.resource_semantics;

    END IF;


    RETURN FALSE;

END;
$$;


-- ============================================================
-- 12. Ledger Admission Guard
--
-- Serialize all accepted insertions using a per-ledger
-- transaction-scoped advisory lock.
--
-- Hash collisions in the lock key can cause additional
-- serialization but cannot permit concurrent admission
-- for the same ledger.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.guard_ledger_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO pg_catalog, rrap
AS $$
DECLARE

    v_existing rrap.ledger_events%ROWTYPE;

    v_target rrap.ledger_events%ROWTYPE;

    v_prior rrap.ledger_events%ROWTYPE;

    v_basis rrap.accounting_bases%ROWTYPE;

    v_receipt rrap.calculation_receipts%ROWTYPE;

    v_observation rrap.observation_events%ROWTYPE;

    v_corrected rrap.observation_events%ROWTYPE;

    v_evidence_receipt rrap.calculation_receipts%ROWTYPE;

    v_head BIGINT;

    v_effective NUMERIC;

    v_expected_delta NUMERIC;

    v_evidence_event_id TEXT;

    v_evidence_hash TEXT;

    v_previous_observation_id TEXT;

    v_overlap_decision TEXT;

BEGIN

    PERFORM rrap.require_read_committed();

    PERFORM pg_advisory_xact_lock(
        741002,
        hashtext(NEW.ledger_id::TEXT)
    );


    -- --------------------------------------------------------
    -- 12.1. Immutable ledger event identity
    -- --------------------------------------------------------

    SELECT e.*

    INTO v_existing

    FROM rrap.ledger_events AS e

    WHERE
        e.ledger_id = NEW.ledger_id

        AND e.ledger_event_id =
            NEW.ledger_event_id;


    IF FOUND THEN

        IF v_existing.ledger_event_hash =
            NEW.ledger_event_hash

            AND v_existing.canonical_bytes =
                NEW.canonical_bytes

            AND v_existing.payload =
                NEW.payload

        THEN

            RETURN NULL;

        END IF;


        RAISE EXCEPTION
            'RPL-E004: Ledger event identity conflict';

    END IF;


    -- --------------------------------------------------------
    -- 12.2. Contiguous sequence
    -- --------------------------------------------------------

    SELECT COALESCE(MAX(e.sequence), 0)

    INTO v_head

    FROM rrap.ledger_events AS e

    WHERE e.ledger_id = NEW.ledger_id;


    IF NEW.sequence <> v_head + 1 THEN

        RAISE EXCEPTION
            'RPL-E005: Expected sequence %, received %',
            v_head + 1,
            NEW.sequence;

    END IF;


    -- --------------------------------------------------------
    -- 12.3. Accounting basis binding
    -- --------------------------------------------------------

    SELECT b.*

    INTO v_basis

    FROM rrap.accounting_bases AS b

    WHERE b.accounting_basis_hash =
          NEW.accounting_basis_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION
            'RPL-E012: Unknown accounting basis';

    END IF;


    IF NEW.payload -> 'accounting_basis'
        IS DISTINCT FROM v_basis.payload
    THEN

        RAISE EXCEPTION
            'RPL-E013: Accounting basis mismatch';

    END IF;


    -- --------------------------------------------------------
    -- 12.4. Original consumption
    -- --------------------------------------------------------

    IF NEW.event_type = 'consumption' THEN

        SELECT r.*

        INTO v_receipt

        FROM rrap.calculation_receipts AS r

        WHERE
            r.receipt_id = NEW.receipt_id

            AND r.receipt_hash =
                NEW.receipt_hash;


        IF NOT FOUND THEN

            RAISE EXCEPTION
                'RPL-E007: Calculation receipt unavailable';

        END IF;


        IF v_receipt.calculation_status <>
            'complete'
        THEN

            RAISE EXCEPTION
                'RPL-E010: Incomplete calculation';

        END IF;


        IF v_receipt.aggregation_policy <>
            'additive'
        THEN

            RAISE EXCEPTION
                'RPL-E011: Non-additive indicator';

        END IF;


        IF NOT COALESCE(

            rrap.receipt_matches_basis(
                NEW.receipt_id,
                NEW.accounting_basis_hash
            ),

            FALSE

        ) THEN

            RAISE EXCEPTION
                'RPL-E013: Incompatible receipt basis';

        END IF;


        IF NEW.amount_text
            IS DISTINCT FROM v_receipt.result_text
        THEN

            RAISE EXCEPTION
                'RPL-E015: Consumption amount mismatch';

        END IF;


        IF NOT EXISTS (

            SELECT 1

            FROM rrap.audit_results AS a

            WHERE
                a.audit_id = NEW.audit_id

                AND a.receipt_id =
                    NEW.receipt_id

                AND a.receipt_hash =
                    NEW.receipt_hash

                AND a.outcome = 'verified'

        ) THEN

            RAISE EXCEPTION
                'RPL-E009: Receipt is not verified';

        END IF;


        SELECT o.*

        INTO v_observation

        FROM rrap.observation_events AS o

        WHERE
            o.event_id =
                NEW.observation_event_id

            AND o.observation_hash =
                NEW.observation_hash;


        IF NOT FOUND THEN

            RAISE EXCEPTION
                'RPL-E006: Observation unavailable';

        END IF;


        IF NEW.root_observation_event_id
            IS DISTINCT FROM
            v_observation.root_observation_event_id
        THEN

            RAISE EXCEPTION
                'RPL-E026: Observation lineage mismatch';

        END IF;


        -- An observation correction must not be admitted
        -- as independent original consumption.

        IF v_observation.event_type <> 'observation'
        THEN

            RAISE EXCEPTION
                'RPL-E026: Correction requires adjustment';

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
                'RPL-E016: Duplicate resource consumption';

        END IF;


        -- ----------------------------------------------------
        -- 12.5. Resource independence
        --
        -- Compare the candidate against every original
        -- consumption entry in the same accounting basis.
        --
        -- Use the latest accepted observation correction
        -- when evaluating existing resource evidence.
        --
        -- Fully reversed entries remain in the history.
        -- ----------------------------------------------------

        FOR v_prior IN

            SELECT e.*

            FROM rrap.ledger_events AS e

            WHERE
                e.ledger_id = NEW.ledger_id

                AND e.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND e.event_type = 'consumption'

            ORDER BY e.sequence

        LOOP

            v_evidence_event_id :=
                v_prior.observation_event_id;

            v_evidence_hash :=
                v_prior.observation_hash;


            SELECT
                r.observation_event_id,
                r.observation_hash

            INTO
                v_evidence_event_id,
                v_evidence_hash

            FROM rrap.ledger_events AS a

            JOIN rrap.calculation_receipts AS r

                ON r.receipt_id =
                   a.correction_receipt_id

                AND r.receipt_hash =
                    a.correction_receipt_hash

            WHERE

                a.ledger_id = NEW.ledger_id

                AND a.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND a.target_ledger_event_id =
                    v_prior.ledger_event_id

                AND a.event_type = 'adjustment'

                AND a.adjustment_type =
                    'observation_correction'

            ORDER BY a.sequence DESC

            LIMIT 1;


            IF NOT FOUND THEN

                v_evidence_event_id :=
                    v_prior.observation_event_id;

                v_evidence_hash :=
                    v_prior.observation_hash;

            END IF;


            -- Identical execution and boundary establish
            -- a conservative overlap rejection.

            IF EXISTS (

                SELECT 1

                FROM rrap.observation_events AS o

                WHERE
                    o.event_id =
                        v_evidence_event_id

                    AND o.execution_id =
                        v_observation.execution_id

                    AND o.boundary_id =
                        v_observation.boundary_id

            ) THEN

                RAISE EXCEPTION
                    'RPL-E017: Overlapping resource boundary';

            END IF;


            SELECT CASE

                WHEN COUNT(*) FILTER (
                    WHERE x.decision = 'overlapping'
                ) > 0
                    THEN 'overlapping'

                WHEN COUNT(*) FILTER (
                    WHERE x.decision = 'unknown'
                ) > 0
                    THEN 'unknown'

                WHEN COUNT(*) FILTER (
                    WHERE x.decision = 'disjoint'
                ) > 0
                    THEN 'disjoint'

                ELSE 'unknown'

            END

            INTO v_overlap_decision

            FROM rrap.resource_independence_evidence AS x

            WHERE

                x.ledger_id = NEW.ledger_id

                AND x.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND (

                    (

                        x.existing_event_id =
                            v_evidence_event_id

                        AND x.existing_observation_hash =
                            v_evidence_hash

                        AND x.candidate_event_id =
                            NEW.observation_event_id

                        AND x.candidate_observation_hash =
                            NEW.observation_hash

                    )

                    OR

                    (

                        x.candidate_event_id =
                            v_evidence_event_id

                        AND x.candidate_observation_hash =
                            v_evidence_hash

                        AND x.existing_event_id =
                            NEW.observation_event_id

                        AND x.existing_observation_hash =
                            NEW.observation_hash

                    )

                );


            IF v_overlap_decision = 'overlapping'
            THEN

                RAISE EXCEPTION
                    'RPL-E017: Resource overlap detected';

            END IF;


            IF v_overlap_decision
                IS DISTINCT FROM 'disjoint'
            THEN

                RAISE EXCEPTION
                    'RPL-E018: Resource independence unavailable';

            END IF;

        END LOOP;


        RETURN NEW;

    END IF;


    -- --------------------------------------------------------
    -- 12.6. Adjustment authorization
    -- --------------------------------------------------------

    IF NEW.event_type <> 'adjustment' THEN

        RAISE EXCEPTION
            'RPL-E002: Invalid ledger event type';

    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM rrap.adjustment_authorities AS a

        WHERE
            a.database_principal = session_user

            AND a.authority_id =
                NEW.authorized_by

            AND a.ledger_id =
                NEW.ledger_id

            AND a.adjustment_type =
                NEW.adjustment_type

    ) THEN

        RAISE EXCEPTION
            'RPL-E023: Unauthorized adjustment'
        USING ERRCODE = '42501';

    END IF;


    -- --------------------------------------------------------
    -- 12.7. Adjustment target validation
    -- --------------------------------------------------------

    SELECT e.*

    INTO v_target

    FROM rrap.ledger_events AS e

    WHERE

        e.ledger_id = NEW.ledger_id

        AND e.ledger_event_id =
            NEW.target_ledger_event_id

        AND e.ledger_event_hash =
            NEW.target_ledger_event_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION
            'RPL-E019: Invalid adjustment target';

    END IF;


    IF v_target.event_type <> 'consumption'

        OR v_target.sequence >= NEW.sequence

    THEN

        RAISE EXCEPTION
            'RPL-E019: Adjustment target must be earlier consumption';

    END IF;


    IF v_target.accounting_basis_hash
        IS DISTINCT FROM
        NEW.accounting_basis_hash
    THEN

        RAISE EXCEPTION
            'RPL-E020: Adjustment basis mismatch';

    END IF;


    -- --------------------------------------------------------
    -- 12.8. Current effective consumption
    --
    -- Do not read NEW.amount_numeric here.
    -- Generated columns are calculated after BEFORE triggers.
    -- --------------------------------------------------------

    SELECT

        v_target.amount_numeric

        + COALESCE(

            SUM(e.amount_numeric),

            0.000000::NUMERIC

        )

    INTO v_effective

    FROM rrap.ledger_events AS e

    WHERE

        e.ledger_id = NEW.ledger_id

        AND e.accounting_basis_hash =
            NEW.accounting_basis_hash

        AND e.event_type = 'adjustment'

        AND e.target_ledger_event_id =
            v_target.ledger_event_id;


    IF NEW.amount_text::NUMERIC = 0 THEN

        RAISE EXCEPTION
            'RPL-E021: Zero adjustment is not permitted';

    END IF;


    IF v_effective + NEW.amount_text::NUMERIC < 0
    THEN

        RAISE EXCEPTION
            'RPL-E022: Negative effective consumption';

    END IF;


    -- --------------------------------------------------------
    -- 12.9. Full reversal
    -- --------------------------------------------------------

    IF NEW.adjustment_type = 'reversal' THEN

        IF v_effective <= 0

            OR NEW.amount_text::NUMERIC <>
                -v_effective

        THEN

            RAISE EXCEPTION
                'RPL-E032: Invalid full reversal';

        END IF;

    END IF;


    -- --------------------------------------------------------
    -- 12.10. Required correction evidence
    -- --------------------------------------------------------

    IF NEW.correction_receipt_id IS NULL THEN

        IF NEW.amount_text::NUMERIC > 0

            OR NEW.adjustment_type =
                'observation_correction'

        THEN

            RAISE EXCEPTION
                'RPL-E024: Correction evidence required';

        END IF;


        RETURN NEW;

    END IF;


    -- --------------------------------------------------------
    -- 12.11. Correction receipt reuse
    -- --------------------------------------------------------

    IF EXISTS (

        SELECT 1

        FROM rrap.ledger_events AS e

        WHERE

            e.ledger_id = NEW.ledger_id

            AND e.accounting_basis_hash =
                NEW.accounting_basis_hash

            AND e.correction_receipt_id =
                NEW.correction_receipt_id

    ) THEN

        RAISE EXCEPTION
            'RPL-E025: Correction receipt already applied';

    END IF;


    SELECT r.*

    INTO v_evidence_receipt

    FROM rrap.calculation_receipts AS r

    WHERE

        r.receipt_id =
            NEW.correction_receipt_id

        AND r.receipt_hash =
            NEW.correction_receipt_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION
            'RPL-E024: Correction receipt unavailable';

    END IF;


    IF NOT COALESCE(

        rrap.receipt_matches_basis(

            NEW.correction_receipt_id,

            NEW.accounting_basis_hash

        ),

        FALSE

    ) THEN

        RAISE EXCEPTION
            'RPL-E024: Incompatible correction evidence';

    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM rrap.audit_results AS a

        WHERE

            a.audit_id =
                NEW.correction_audit_id

            AND a.receipt_id =
                NEW.correction_receipt_id

            AND a.receipt_hash =
                NEW.correction_receipt_hash

            AND a.outcome = 'verified'

    ) THEN

        RAISE EXCEPTION
            'RPL-E024: Correction receipt is not verified';

    END IF;


    -- --------------------------------------------------------
    -- 12.12. Correction lineage validation
    -- --------------------------------------------------------

    SELECT o.*

    INTO v_corrected

    FROM rrap.observation_events AS o

    WHERE

        o.event_id =
            v_evidence_receipt.observation_event_id

        AND o.observation_hash =
            v_evidence_receipt.observation_hash;


    IF NOT FOUND THEN

        RAISE EXCEPTION
            'RPL-E024: Corrected observation unavailable';

    END IF;


    IF v_corrected.root_observation_event_id
        IS DISTINCT FROM
        v_target.root_observation_event_id
    THEN

        RAISE EXCEPTION
            'RPL-E026: Correction lineage mismatch';

    END IF;


    IF NEW.adjustment_type =
        'observation_correction'
    THEN

        IF v_corrected.event_type <> 'correction'
        THEN

            RAISE EXCEPTION
                'RPL-E026: Expected corrected observation';

        END IF;


        SELECT r.observation_event_id

        INTO v_previous_observation_id

        FROM rrap.ledger_events AS a

        JOIN rrap.calculation_receipts AS r

            ON r.receipt_id =
               a.correction_receipt_id

            AND r.receipt_hash =
                a.correction_receipt_hash

        WHERE

            a.ledger_id = NEW.ledger_id

            AND a.accounting_basis_hash =
                NEW.accounting_basis_hash

            AND a.target_ledger_event_id =
                v_target.ledger_event_id

            AND a.adjustment_type =
                'observation_correction'

        ORDER BY a.sequence DESC

        LIMIT 1;


        IF NOT FOUND THEN

            v_previous_observation_id :=
                v_target.observation_event_id;

        END IF;


        IF v_corrected.supersedes_event_id
            IS DISTINCT FROM
            v_previous_observation_id
        THEN

            RAISE EXCEPTION
                'RPL-E026: Correction is not the next accepted lineage revision';

        END IF;


        -- Conservative reference policy:
        -- Revalidate corrected resource independence
        -- against all other consumption entries.

        FOR v_prior IN

            SELECT e.*

            FROM rrap.ledger_events AS e

            WHERE

                e.ledger_id = NEW.ledger_id

                AND e.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND e.event_type = 'consumption'

                AND e.ledger_event_id <>
                    v_target.ledger_event_id

        LOOP

            SELECT
                r.observation_event_id,
                r.observation_hash

            INTO
                v_evidence_event_id,
                v_evidence_hash

            FROM rrap.ledger_events AS a

            JOIN rrap.calculation_receipts AS r

                ON r.receipt_id =
                   a.correction_receipt_id

                AND r.receipt_hash =
                    a.correction_receipt_hash

            WHERE

                a.ledger_id = NEW.ledger_id

                AND a.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND a.target_ledger_event_id =
                    v_prior.ledger_event_id

                AND a.adjustment_type =
                    'observation_correction'

            ORDER BY a.sequence DESC

            LIMIT 1;


            IF NOT FOUND THEN

                v_evidence_event_id :=
                    v_prior.observation_event_id;

                v_evidence_hash :=
                    v_prior.observation_hash;

            END IF;


            IF EXISTS (

                SELECT 1

                FROM rrap.observation_events AS o

                WHERE

                    o.event_id =
                        v_evidence_event_id

                    AND o.execution_id =
                        v_corrected.execution_id

                    AND o.boundary_id =
                        v_corrected.boundary_id

            ) THEN

                RAISE EXCEPTION
                    'RPL-E017: Corrected resource boundary overlaps';

            END IF;


            SELECT CASE

                WHEN COUNT(*) FILTER (
                    WHERE x.decision = 'overlapping'
                ) > 0
                    THEN 'overlapping'

                WHEN COUNT(*) FILTER (
                    WHERE x.decision = 'unknown'
                ) > 0
                    THEN 'unknown'

                WHEN COUNT(*) FILTER (
                    WHERE x.decision = 'disjoint'
                ) > 0
                    THEN 'disjoint'

                ELSE 'unknown'

            END

            INTO v_overlap_decision

            FROM rrap.resource_independence_evidence AS x

            WHERE

                x.ledger_id = NEW.ledger_id

                AND x.accounting_basis_hash =
                    NEW.accounting_basis_hash

                AND (

                    (

                        x.existing_event_id =
                            v_evidence_event_id

                        AND x.existing_observation_hash =
                            v_evidence_hash

                        AND x.candidate_event_id =
                            v_corrected.event_id

                        AND x.candidate_observation_hash =
                            v_corrected.observation_hash

                    )

                    OR

                    (

                        x.candidate_event_id =
                            v_evidence_event_id

                        AND x.candidate_observation_hash =
                            v_evidence_hash

                        AND x.existing_event_id =
                            v_corrected.event_id

                        AND x.existing_observation_hash =
                            v_corrected.observation_hash

                    )

                );


            IF v_overlap_decision = 'overlapping'
            THEN

                RAISE EXCEPTION
                    'RPL-E017: Corrected resources overlap';

            END IF;


            IF v_overlap_decision
                IS DISTINCT FROM 'disjoint'
            THEN

                RAISE EXCEPTION
                    'RPL-E018: Corrected resource independence unavailable';

            END IF;

        END LOOP;

    ELSE

        -- Evidence-backed non-observation adjustments may
        -- reconcile the current observation only.
        -- New observation revisions must use the explicit
        -- observation_correction adjustment type.

        SELECT r.observation_event_id

        INTO v_previous_observation_id

        FROM rrap.ledger_events AS a

        JOIN rrap.calculation_receipts AS r

            ON r.receipt_id =
               a.correction_receipt_id

            AND r.receipt_hash =
                a.correction_receipt_hash

        WHERE

            a.ledger_id = NEW.ledger_id

            AND a.accounting_basis_hash =
                NEW.accounting_basis_hash

            AND a.target_ledger_event_id =
                v_target.ledger_event_id

            AND a.adjustment_type =
                'observation_correction'

        ORDER BY a.sequence DESC

        LIMIT 1;


        IF NOT FOUND THEN

            v_previous_observation_id :=
                v_target.observation_event_id;

        END IF;


        IF v_corrected.event_id
            IS DISTINCT FROM
            v_previous_observation_id
        THEN

            RAISE EXCEPTION
                'RPL-E026: New observation revision requires explicit correction';

        END IF;

    END IF;


    -- --------------------------------------------------------
    -- 12.13. Exact correction delta
    -- --------------------------------------------------------

    v_expected_delta :=

        v_evidence_receipt.result_numeric

        - v_effective;


    IF NEW.amount_text::NUMERIC
        IS DISTINCT FROM v_expected_delta
    THEN

        RAISE EXCEPTION
            'RPL-E021: Incorrect adjustment delta';

    END IF;


    RETURN NEW;

END;
$$;


-- ============================================================
-- 13. Install Admission Triggers
-- ============================================================

CREATE TRIGGER observation_insert_guard

BEFORE INSERT

ON rrap.observation_events

FOR EACH ROW

EXECUTE FUNCTION rrap.guard_observation_insert();


CREATE TRIGGER formula_profile_insert_guard

BEFORE INSERT

ON rrap.formula_profiles

FOR EACH ROW

EXECUTE FUNCTION rrap.guard_profile_insert();


CREATE TRIGGER calculation_receipt_insert_guard

BEFORE INSERT

ON rrap.calculation_receipts

FOR EACH ROW

EXECUTE FUNCTION rrap.guard_receipt_insert();


CREATE TRIGGER audit_result_insert_guard

BEFORE INSERT

ON rrap.audit_results

FOR EACH ROW

EXECUTE FUNCTION rrap.guard_audit_insert();


CREATE TRIGGER resource_independence_insert_guard

BEFORE INSERT

ON rrap.resource_independence_evidence

FOR EACH ROW

EXECUTE FUNCTION rrap.guard_independence_insert();


CREATE TRIGGER ledger_event_insert_guard

BEFORE INSERT

ON rrap.ledger_events

FOR EACH ROW

EXECUTE FUNCTION rrap.guard_ledger_insert();


-- ============================================================
-- 14. Install Append-only Protection
--
-- Authorization registries are intentionally excluded.
-- Trusted administrators must be able to revoke permissions.
--
-- Revocation does not rewrite historical ledger events.
-- ============================================================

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

        'resource_independence_evidence'

    ]

    LOOP

        EXECUTE format(

            'CREATE TRIGGER reject_update_delete
             BEFORE UPDATE OR DELETE ON rrap.%I
             FOR EACH ROW
             EXECUTE FUNCTION
                 rrap.reject_record_mutation()',

            v_table

        );


        EXECUTE format(

            'CREATE TRIGGER reject_truncate
             BEFORE TRUNCATE ON rrap.%I
             FOR EACH STATEMENT
             EXECUTE FUNCTION
                 rrap.reject_record_mutation()',

            v_table

        );

    END LOOP;

END;
$$;


-- ============================================================
-- 15. Default-deny Access Boundary
--
-- Do not create deployment-specific roles automatically.
--
-- The database administrator must explicitly provision
-- least-privilege service roles.
--
-- Table owners and superusers remain trusted administrators.
-- ============================================================

REVOKE ALL

ON SCHEMA rrap

FROM PUBLIC;


REVOKE ALL

ON ALL TABLES IN SCHEMA rrap

FROM PUBLIC;


REVOKE ALL

ON ALL FUNCTIONS IN SCHEMA rrap

FROM PUBLIC;


REVOKE ALL

ON ALL SEQUENCES IN SCHEMA rrap

FROM PUBLIC;


ALTER DEFAULT PRIVILEGES IN SCHEMA rrap

REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;


ALTER DEFAULT PRIVILEGES IN SCHEMA rrap

REVOKE ALL ON TABLES FROM PUBLIC;


-- ============================================================
-- 16. Deployment Authorization Guidance
--
-- Recommended separation:
--
--   A. Observation writer
--      INSERT observation_events
--
--   B. Profile registry administrator
--      INSERT formula_profiles
--
--   C. Calculation writer
--      INSERT calculation_receipts
--
--   D. Trusted verifier
--      INSERT audit_results
--      INSERT resource_independence_evidence
--
--   E. Ledger admission service
--      INSERT accounting_bases
--      INSERT ledger_events
--
--   F. Read-only analyst
--      SELECT explicitly approved reporting views
--
--   G. Authorization administrator
--      Manage trusted_verifiers
--      Manage adjustment_authorities
--
-- Security-invoker functions require explicit EXECUTE
-- permissions and the minimum required SELECT permissions.
--
-- No ordinary service role should receive:
--
--      UPDATE or DELETE on immutable tables
--      TRUNCATE
--      TRIGGER
--      Table ownership
--      Schema CREATE
--      Superuser privileges
--
-- Existing explicit grants must also be reviewed.
--
-- The application must not expose unrestricted SQL access
-- through a trusted verifier or ledger-writer account.
-- ============================================================


-- ============================================================
-- 17. Documentation
-- ============================================================

COMMENT ON TABLE rrap.resource_independence_evidence IS

    'Trusted boundary decisions bound to exact observation hashes and accounting context.';


COMMENT ON TABLE rrap.trusted_verifiers IS

    'Deployment authorization registry binding database logins to verifier identities.';


COMMENT ON TABLE rrap.adjustment_authorities IS

    'Deployment authorization registry for ledger adjustment operations.';


COMMENT ON FUNCTION rrap.guard_observation_insert() IS

    'Protects accepted observation identity, execution hierarchy and correction lineage.';


COMMENT ON FUNCTION rrap.guard_ledger_insert() IS

    'Serializes ledger admission and enforces local accounting invariants.';


COMMENT ON FUNCTION rrap.reject_record_mutation() IS

    'Rejects normal UPDATE, DELETE and TRUNCATE operations on protected tables.';


-- ============================================================
-- 18. Implementation Boundaries
--
-- This protection layer does not independently establish:
--
--   1. Strict JSON parsing conformance.
--   2. Complete JSON Schema validation.
--   3. RP-CANON-001 canonicalization conformance.
--   4. Correct independent formula evaluation.
--   5. Physical truth of resource observations.
--   6. Correctness of trusted boundary evidence.
--   7. External record authenticity.
--   8. Protection against privileged database administrators.
--   9. Protection against coordinated record replacement.
--  10. Detection of an unanchored deleted history suffix.
--
-- An independence-unavailable exception must be mapped
-- to a held admission by the application.
--
-- Rejected and held candidates must not be committed
-- to the accepted ledger event stream.
--
-- This file is an initial installation script, not a
-- repeatable migration.
-- ============================================================

COMMIT;

-- End of sql/audit-protection.sql

