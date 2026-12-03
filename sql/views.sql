-- ============================================================
-- Reasoning Resource Accounting Protocol (RRAP)
-- PostgreSQL Reference Views
-- Version: 0.1
--
-- File: sql/views.sql
--
-- Dependencies:
--   sql/schema.sql
--
-- Purpose:
--   Reconstruct resource accounting projections from
--   immutable observations, receipts and ledger events.
--
-- Target: PostgreSQL 15+
-- ============================================================

BEGIN;

SET LOCAL search_path TO rrap, public;

-- ============================================================
-- 1. Observation Metrics
--
-- Expand the seven mandatory observation metrics.
--
-- Unknown values remain NULL.
-- Known zero values remain numeric zero.
--
-- This view includes original observations and corrections.
-- It is not an additive resource accounting view.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_observation_metrics AS

SELECT
    o.event_id,
    o.event_type,
    o.root_observation_event_id,
    o.supersedes_event_id,
    o.observed_at,
    o.actor_id,
    o.execution_id,
    o.parent_execution_id,
    o.execution_scope,
    o.execution_outcome,

    m.metric_name,
    m.metric_order,

    (
        o.payload -> 'metrics'
                  -> m.metric_name
                  ->> 'value'
    )::NUMERIC AS metric_value,

    o.payload -> 'metrics'
              -> m.metric_name
              ->> 'state' AS measurement_state,

    o.payload -> 'metrics'
              -> m.metric_name
              ->> 'unit' AS measurement_unit,

    COALESCE(
        NULLIF(
            o.payload -> 'metrics'
                      -> m.metric_name
                      -> 'boundary_override',
            'null'::JSONB
        ),
        o.payload -> 'boundary'
    ) AS effective_boundary,

    o.payload -> 'source'
        AS event_source,

    o.payload -> 'metrics'
              -> m.metric_name
              -> 'provenance'
        AS metric_provenance,

    o.payload -> 'metrics'
              -> m.metric_name
              -> 'estimation_method'
        AS estimation_method,

    o.payload -> 'measurement_semantics'
        AS measurement_semantics,

    o.observation_hash

FROM rrap.observation_events AS o

CROSS JOIN (
    VALUES
        ('input_tokens', 1),
        ('visible_output_tokens', 2),
        ('reasoning_tokens', 3),
        ('latency_ms', 4),
        ('tool_calls', 5),
        ('accelerator_seconds', 6),
        ('energy_joule', 7)
) AS m(metric_name, metric_order);


-- ============================================================
-- 2. Measurement Coverage
--
-- Coverage is based on the number of known metrics,
-- not the percentage of actual resources measured.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_measurement_coverage AS

SELECT
    event_id,
    event_type,
    root_observation_event_id,
    execution_id,
    execution_outcome,

    COUNT(*) AS required_metric_count,

    COUNT(*) FILTER (
        WHERE measurement_state IN (
            'measured',
            'provider_reported',
            'estimated'
        )
        AND metric_value IS NOT NULL
    ) AS known_metric_count,

    COUNT(*) FILTER (
        WHERE measurement_state = 'unknown'
    ) AS unknown_metric_count,

    COUNT(*) FILTER (
        WHERE measurement_state = 'measured'
    ) AS measured_metric_count,

    COUNT(*) FILTER (
        WHERE measurement_state = 'provider_reported'
    ) AS provider_reported_metric_count,

    COUNT(*) FILTER (
        WHERE measurement_state = 'estimated'
    ) AS estimated_metric_count,

    COUNT(*) FILTER (
        WHERE metric_value = 0
        AND measurement_state IN (
            'measured',
            'provider_reported',
            'estimated'
        )
    ) AS known_zero_count,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE measurement_state IN (
                'measured',
                'provider_reported',
                'estimated'
            )
            AND metric_value IS NOT NULL
        ) / NULLIF(COUNT(*), 0),
        6
    ) AS coverage_percent

FROM rrap.v_observation_metrics

GROUP BY
    event_id,
    event_type,
    root_observation_event_id,
    execution_id,
    execution_outcome;


-- ============================================================
-- 3. Current Observation Lineage Heads
--
-- Select observations that have no accepted successor.
--
-- A current lineage head does not automatically replace
-- an existing receipt or ledger consumption event.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_current_observations AS

SELECT
    o.*

FROM rrap.observation_events AS o

WHERE NOT EXISTS (
    SELECT 1

    FROM rrap.observation_events AS successor

    WHERE successor.supersedes_event_id = o.event_id
);


-- ============================================================
-- 4. Calculation Results
--
-- Preserve profile identity, measurement completeness,
-- calibration metadata and calculation availability.
--
-- RP-I results must not be summed as resource consumption.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_calculation_results AS

SELECT
    r.receipt_id,
    r.receipt_hash,
    r.created_at,

    r.observation_event_id,
    r.observation_hash,

    o.root_observation_event_id,
    o.actor_id,
    o.execution_id,
    o.execution_outcome,

    r.profile_id,
    r.profile_version,
    r.profile_hash,

    r.indicator,
    r.calculation_status,
    r.result_text,
    r.result_numeric,
    r.output_unit,
    r.reason,
    r.aggregation_policy,

    p.classification,

    r.calibration_scope_id,

    r.payload -> 'calibration_scope'
        AS calibration_scope,

    r.payload -> 'measurement_completeness'
        AS measurement_completeness,

    (
        r.payload #>> '{
            measurement_completeness,
            required_count
        }'
    )::INTEGER AS required_input_count,

    (
        r.payload #>> '{
            measurement_completeness,
            known_count
        }'
    )::INTEGER AS known_input_count,

    r.input_snapshot_hash,
    r.normalization_version,
    r.canonicalization,
    r.hash_algorithm

FROM rrap.calculation_receipts AS r

JOIN rrap.observation_events AS o
    ON o.event_id = r.observation_event_id
    AND o.observation_hash = r.observation_hash

JOIN rrap.formula_profiles AS p
    ON p.profile_id = r.profile_id
    AND p.profile_version = r.profile_version
    AND p.profile_hash = r.profile_hash;


-- ============================================================
-- 5. Audit Result History
--
-- Audit history remains independent of receipt history.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_audit_history AS

SELECT
    a.audit_id,
    a.receipt_id,
    a.receipt_hash,
    a.verifier_id,
    a.verified_at,
    a.outcome AS audit_outcome,
    a.authenticity,
    a.checks,
    a.errors,

    r.observation_event_id,
    r.profile_id,
    r.profile_version,
    r.profile_hash,
    r.indicator,
    r.calculation_status,
    r.result_text,
    r.output_unit

FROM rrap.audit_results AS a

JOIN rrap.calculation_receipts AS r
    ON r.receipt_id = a.receipt_id
    AND r.receipt_hash = a.receipt_hash;


-- ============================================================
-- 6. Latest Recorded Audit
--
-- Deterministic ordering for presentation.
--
-- The latest recorded audit is not necessarily the
-- latest trustworthy audit or an authoritative decision.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_latest_audit_results AS

SELECT DISTINCT ON (
    receipt_id,
    receipt_hash
)
    *

FROM rrap.v_audit_history

ORDER BY
    receipt_id,
    receipt_hash,
    verified_at DESC,
    audit_id DESC;


-- ============================================================
-- 7. Verified Receipts
--
-- Receipts whose latest recorded audit is verified.
--
-- This view is a reporting convenience only.
-- It does not establish verifier authorization,
-- resource independence or ledger admission eligibility.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_verified_receipts AS

SELECT
    r.*,

    a.audit_id,
    a.verifier_id,
    a.verified_at,
    a.audit_outcome,
    a.authenticity

FROM rrap.v_calculation_results AS r

JOIN rrap.v_latest_audit_results AS a
    ON a.receipt_id = r.receipt_id
    AND a.receipt_hash = r.receipt_hash

WHERE a.audit_outcome = 'verified';


-- ============================================================
-- 8. Ledger Receipt Candidates
--
-- Identify receipts satisfying the basic calculation
-- and recorded audit requirements.
--
-- Additional trusted admission checks are mandatory.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_ledger_receipt_candidates AS

SELECT
    v.*

FROM rrap.v_verified_receipts AS v

WHERE
    v.calculation_status = 'complete'
    AND v.result_numeric IS NOT NULL
    AND v.result_numeric >= 0
    AND v.aggregation_policy = 'additive'
    AND v.indicator IN ('RP-E', 'RP-J');


-- ============================================================
-- 9. Ledger Event History
--
-- Preserve accounting basis identity on every event.
--
-- Adjustment events inherit the execution attribution
-- of their original consumption target.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_ledger_event_history AS

SELECT
    e.ledger_id,
    e.ledger_event_id,
    e.sequence,
    e.event_type,
    e.recorded_at,

    e.accounting_basis_hash,

    b.accounting_scope_id,
    b.indicator,
    b.output_unit,
    b.profile_id,
    b.profile_version,
    b.profile_hash,
    b.calibration_scope_id,
    b.resource_semantics,

    e.amount_text,
    e.amount_numeric,

    CASE
        WHEN e.event_type = 'consumption'
            THEN e.amount_numeric
        ELSE 0.000000::NUMERIC
    END AS consumption_amount,

    CASE
        WHEN e.event_type = 'adjustment'
            THEN e.amount_numeric
        ELSE 0.000000::NUMERIC
    END AS adjustment_amount,

    CASE
        WHEN e.event_type = 'consumption'
            THEN e.ledger_event_id
        ELSE e.target_ledger_event_id
    END AS original_ledger_event_id,

    COALESCE(
        e.observation_event_id,
        target.observation_event_id
    ) AS original_observation_event_id,

    COALESCE(
        e.root_observation_event_id,
        target.root_observation_event_id
    ) AS root_observation_event_id,

    o.execution_id,
    o.actor_id,

    o.execution_outcome
        AS original_execution_outcome,

    e.receipt_id,
    e.receipt_hash,
    e.audit_id,

    e.target_ledger_event_id,
    e.adjustment_type,
    e.adjustment_reason,
    e.authorized_by,

    e.correction_receipt_id,
    e.correction_receipt_hash,
    e.correction_audit_id,

    e.ledger_event_hash

FROM rrap.ledger_events AS e

JOIN rrap.accounting_bases AS b
    ON b.accounting_basis_hash =
       e.accounting_basis_hash

LEFT JOIN rrap.ledger_events AS target
    ON target.ledger_id = e.ledger_id
    AND target.ledger_event_id =
        e.target_ledger_event_id
    AND target.ledger_event_hash =
        e.target_ledger_event_hash
    AND target.accounting_basis_hash =
        e.accounting_basis_hash
    AND target.event_type = 'consumption'

LEFT JOIN rrap.observation_events AS o
    ON o.event_id = COALESCE(
        e.observation_event_id,
        target.observation_event_id
    );


-- ============================================================
-- 10. Effective Consumption
--
-- Reconstruct the current effective consumption of each
-- original consumption entry.
--
-- A fully reversed entry remains visible.
-- Negative effective consumption indicates invalid history.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_effective_consumption AS

SELECT
    c.ledger_id,
    c.accounting_basis_hash,

    c.ledger_event_id AS original_ledger_event_id,
    c.sequence AS original_sequence,
    c.recorded_at AS original_recorded_at,

    c.observation_event_id,
    c.root_observation_event_id,
    c.receipt_id,
    c.audit_id,

    b.accounting_scope_id,
    b.indicator,
    b.output_unit,
    b.profile_id,
    b.profile_version,
    b.profile_hash,
    b.calibration_scope_id,

    o.execution_id,
    o.actor_id,

    o.execution_outcome
        AS original_execution_outcome,

    c.amount_numeric
        AS gross_consumption,

    COALESCE(
        a.net_adjustment,
        0.000000::NUMERIC
    ) AS net_adjustment,

    c.amount_numeric + COALESCE(
        a.net_adjustment,
        0.000000::NUMERIC
    ) AS effective_consumption,

    COALESCE(
        a.adjustment_count,
        0::BIGINT
    ) AS adjustment_count,

    GREATEST(
        c.sequence,
        COALESCE(a.latest_sequence, c.sequence)
    ) AS latest_entry_sequence,

    CASE
        WHEN c.amount_numeric + COALESCE(
            a.net_adjustment,
            0.000000::NUMERIC
        ) < 0
            THEN 'invalid_negative'

        WHEN COALESCE(a.adjustment_count, 0) > 0

            AND c.amount_numeric + COALESCE(
                a.net_adjustment,
                0.000000::NUMERIC
            ) = 0
            THEN 'zero_after_adjustment'

        WHEN COALESCE(a.adjustment_count, 0) > 0
            THEN 'adjusted'

        ELSE 'original'
    END AS accounting_state

FROM rrap.ledger_events AS c

JOIN rrap.accounting_bases AS b
    ON b.accounting_basis_hash =
       c.accounting_basis_hash

JOIN rrap.observation_events AS o
    ON o.event_id = c.observation_event_id

LEFT JOIN LATERAL (
    SELECT
        SUM(e.amount_numeric) AS net_adjustment,
        COUNT(*) AS adjustment_count,
        MAX(e.sequence) AS latest_sequence

    FROM rrap.ledger_events AS e

    WHERE
        e.ledger_id = c.ledger_id

        AND e.accounting_basis_hash =
            c.accounting_basis_hash

        AND e.event_type = 'adjustment'

        AND e.target_ledger_event_id =
            c.ledger_event_id

        AND e.target_ledger_event_hash =
            c.ledger_event_hash

        AND e.sequence > c.sequence

) AS a ON TRUE

WHERE c.event_type = 'consumption';


-- ============================================================
-- 11. Ledger Basis Totals
--
-- Standard additive projection.
--
-- Grouping by ledger ID and accounting basis hash is
-- mandatory. No cross-basis total is produced.
--
-- An empty ledger or unused basis produces no total row.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_ledger_basis_totals AS

WITH stream_heads AS (

    SELECT
        ledger_id,
        MAX(sequence) AS source_sequence

    FROM rrap.ledger_events

    GROUP BY ledger_id

)

SELECT
    e.ledger_id,
    e.accounting_basis_hash,

    b.accounting_scope_id,
    b.indicator,
    b.output_unit,
    b.profile_id,
    b.profile_version,
    b.profile_hash,
    b.calibration_scope_id,

    h.source_sequence,

    COUNT(*) FILTER (
        WHERE e.event_type = 'consumption'
    ) AS original_entry_count,

    COUNT(*) FILTER (
        WHERE e.event_type = 'adjustment'
    ) AS adjustment_count,

    SUM(e.consumption_amount)
        AS gross_consumption,

    SUM(e.adjustment_amount)
        AS net_adjustment,

    SUM(e.amount_numeric)
        AS effective_consumption

FROM rrap.v_ledger_event_history AS e

JOIN rrap.accounting_bases AS b
    ON b.accounting_basis_hash =
       e.accounting_basis_hash

JOIN stream_heads AS h
    ON h.ledger_id = e.ledger_id

GROUP BY
    e.ledger_id,
    e.accounting_basis_hash,
    b.accounting_scope_id,
    b.indicator,
    b.output_unit,
    b.profile_id,
    b.profile_version,
    b.profile_hash,
    b.calibration_scope_id,
    h.source_sequence;


-- ============================================================
-- 12. Daily Resource Accounting
--
-- Accounting day is derived from recorded_at in UTC.
--
-- Adjustments are attributed to the day on which they
-- are recorded, not retroactively to the original day.
--
-- Daily net movements may be negative.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_daily_resource_accounting AS

SELECT
    ledger_id,
    accounting_basis_hash,

    accounting_scope_id,
    indicator,
    output_unit,
    profile_id,
    profile_version,
    profile_hash,

    (recorded_at AT TIME ZONE 'UTC')::DATE
        AS accounting_date,

    COUNT(*) FILTER (
        WHERE event_type = 'consumption'
    ) AS original_entry_count,

    COUNT(*) FILTER (
        WHERE event_type = 'adjustment'
    ) AS adjustment_count,

    SUM(consumption_amount)
        AS gross_consumption,

    SUM(adjustment_amount)
        AS net_adjustment,

    SUM(amount_numeric)
        AS net_accounting_movement,

    MIN(sequence) AS first_sequence,
    MAX(sequence) AS last_sequence

FROM rrap.v_ledger_event_history

GROUP BY
    ledger_id,
    accounting_basis_hash,
    accounting_scope_id,
    indicator,
    output_unit,
    profile_id,
    profile_version,
    profile_hash,
    (recorded_at AT TIME ZONE 'UTC')::DATE;


-- ============================================================
-- 13. Execution Outcome Totals
--
-- Resource consumption is grouped by the outcome recorded
-- on the original observation.
--
-- Later corrections do not silently rewrite the original
-- execution outcome classification.
--
-- Failed execution does not imply wasted resources.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_execution_outcome_totals AS

SELECT
    ledger_id,
    accounting_basis_hash,

    accounting_scope_id,
    indicator,
    output_unit,
    profile_id,
    profile_version,
    profile_hash,

    original_execution_outcome,

    COUNT(*) AS original_entry_count,

    SUM(adjustment_count)
        AS adjustment_count,

    SUM(gross_consumption)
        AS gross_consumption,

    SUM(net_adjustment)
        AS net_adjustment,

    SUM(effective_consumption)
        AS effective_consumption

FROM rrap.v_effective_consumption

GROUP BY
    ledger_id,
    accounting_basis_hash,
    accounting_scope_id,
    indicator,
    output_unit,
    profile_id,
    profile_version,
    profile_hash,
    original_execution_outcome;


-- ============================================================
-- 14. Recorded Resource Measurement Classes
--
-- Classify the inputs of each calculation receipt.
--
-- This does not measure physical resource coverage.
-- Unavailable calculations are explicitly distinguished.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_receipt_measurement_classes AS

SELECT
    r.receipt_id,
    r.receipt_hash,
    r.observation_event_id,
    r.profile_id,
    r.profile_version,
    r.indicator,
    r.calculation_status,

    CASE
        WHEN r.calculation_status <> 'complete'
            THEN 'unavailable'

        WHEN jsonb_array_length(
            r.payload #> '{
                measurement_completeness,
                measured_fields
            }'
        ) = (
            r.payload #>> '{
                measurement_completeness,
                required_count
            }'
        )::INTEGER
            THEN 'measured_only'

        WHEN jsonb_array_length(
            r.payload #> '{
                measurement_completeness,
                provider_reported_fields
            }'
        ) = (
            r.payload #>> '{
                measurement_completeness,
                required_count
            }'
        )::INTEGER
            THEN 'provider_reported_only'

        WHEN jsonb_array_length(
            r.payload #> '{
                measurement_completeness,
                estimated_fields
            }'
        ) = (
            r.payload #>> '{
                measurement_completeness,
                required_count
            }'
        )::INTEGER
            THEN 'estimated_only'

        ELSE 'mixed'
    END AS measurement_class

FROM rrap.calculation_receipts AS r;


-- ============================================================
-- 15. Effective Consumption Evidence
--
-- Retain the original receipt while identifying the latest
-- observation-correction receipt used by an accepted entry.
--
-- Administrative adjustments and reversals are not new
-- resource measurements.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_effective_consumption_evidence AS

SELECT
    e.*,

    COALESCE(
        correction.correction_receipt_id,
        e.receipt_id
    ) AS effective_evidence_receipt_id,

    correction.sequence
        AS latest_observation_correction_sequence,

    mc.measurement_class,

    EXISTS (
        SELECT 1

        FROM rrap.ledger_events AS a

        WHERE
            a.ledger_id = e.ledger_id

            AND a.accounting_basis_hash =
                e.accounting_basis_hash

            AND a.target_ledger_event_id =
                e.original_ledger_event_id

            AND a.event_type = 'adjustment'

            AND a.adjustment_type <>
                'observation_correction'

            AND a.sequence > e.original_sequence
    ) AS has_non_observation_adjustments

FROM rrap.v_effective_consumption AS e

LEFT JOIN LATERAL (

    SELECT
        a.correction_receipt_id,
        a.sequence

    FROM rrap.ledger_events AS a

    WHERE
        a.ledger_id = e.ledger_id

        AND a.accounting_basis_hash =
            e.accounting_basis_hash

        AND a.target_ledger_event_id =
            e.original_ledger_event_id

        AND a.event_type = 'adjustment'

        AND a.adjustment_type =
            'observation_correction'

        AND a.correction_receipt_id IS NOT NULL

        AND a.sequence > e.original_sequence

    ORDER BY a.sequence DESC

    LIMIT 1

) AS correction ON TRUE

LEFT JOIN rrap.v_receipt_measurement_classes AS mc

    ON mc.receipt_id = COALESCE(
        correction.correction_receipt_id,
        e.receipt_id
    );


-- ============================================================
-- 16. Measurement Class Totals
--
-- Report measurement evidence classes independently.
--
-- Effective amounts may include administrative adjustments.
-- Classification describes the observation evidence,
-- not a newly measured physical total.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_measurement_class_totals AS

SELECT
    ledger_id,
    accounting_basis_hash,

    indicator,
    output_unit,
    profile_id,
    profile_version,

    COALESCE(
        measurement_class,
        'unavailable'
    ) AS measurement_class,

    COUNT(*) AS original_entry_count,

    COUNT(*) FILTER (
        WHERE has_non_observation_adjustments
    ) AS non_observation_adjusted_entry_count,

    SUM(gross_consumption)
        AS gross_consumption,

    SUM(net_adjustment)
        AS net_adjustment,

    SUM(effective_consumption)
        AS effective_consumption

FROM rrap.v_effective_consumption_evidence

GROUP BY
    ledger_id,
    accounting_basis_hash,
    indicator,
    output_unit,
    profile_id,
    profile_version,
    COALESCE(
        measurement_class,
        'unavailable'
    );


-- ============================================================
-- 17. Ledger Running History
--
-- Reconstruct running totals in accepted sequence order.
--
-- Partition by exact accounting basis.
-- Never partition by output unit alone.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_ledger_running_history AS

SELECT
    e.*,

    SUM(e.consumption_amount) OVER (
        PARTITION BY
            e.ledger_id,
            e.accounting_basis_hash

        ORDER BY e.sequence

        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND CURRENT ROW
    ) AS running_gross_consumption,

    SUM(e.adjustment_amount) OVER (
        PARTITION BY
            e.ledger_id,
            e.accounting_basis_hash

        ORDER BY e.sequence

        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND CURRENT ROW
    ) AS running_net_adjustment,

    SUM(e.amount_numeric) OVER (
        PARTITION BY
            e.ledger_id,
            e.accounting_basis_hash

        ORDER BY e.sequence

        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND CURRENT ROW
    ) AS running_effective_consumption

FROM rrap.v_ledger_event_history AS e;


-- ============================================================
-- 18. Individual Entry Running History
--
-- Detect historical negative effective consumption
-- for each original entry, not only the current total.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_entry_running_history AS

SELECT
    e.ledger_id,
    e.accounting_basis_hash,
    e.original_ledger_event_id,
    e.ledger_event_id,
    e.sequence,
    e.event_type,
    e.adjustment_type,
    e.amount_numeric,

    SUM(e.amount_numeric) OVER (
        PARTITION BY
            e.ledger_id,
            e.accounting_basis_hash,
            e.original_ledger_event_id

        ORDER BY e.sequence

        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND CURRENT ROW
    ) AS running_effective_consumption

FROM rrap.v_ledger_event_history AS e;


-- ============================================================
-- 19. Ledger Integrity Summary
--
-- Diagnostic view for stored ledger history.
--
-- This view checks local structural and hash consistency.
-- It is not a replacement for independent RP-AUDIT,
-- authorization checks or resource boundary verification.
-- ============================================================

CREATE OR REPLACE VIEW rrap.v_ledger_integrity_summary AS

WITH event_stats AS (

    SELECT
        e.ledger_id,

        COUNT(*) AS event_count,

        COALESCE(
            MAX(e.sequence),
            0
        ) AS source_sequence,

        COALESCE(
            MIN(e.sequence),
            0
        ) AS first_sequence,

        COUNT(*) FILTER (

            WHERE e.ledger_event_hash <>
                rrap.sha256_bytes(
                    e.canonical_bytes
                )

                OR NOT rrap.matches_json_payload(
                    e.canonical_bytes,
                    e.payload - 'ledger_event_hash'
                )

        ) AS event_hash_or_payload_mismatch_count,

        COUNT(*) FILTER (

            WHERE e.payload -> 'accounting_basis'
                IS DISTINCT FROM b.payload

        ) AS basis_payload_mismatch_count,

        COUNT(*) FILTER (

            WHERE e.event_type = 'consumption'

                AND (
                    r.calculation_status
                        IS DISTINCT FROM 'complete'

                    OR r.result_numeric
                        IS DISTINCT FROM e.amount_numeric

                    OR r.aggregation_policy
                        IS DISTINCT FROM 'additive'
                )

        ) AS consumption_receipt_mismatch_count,

        COUNT(*) FILTER (

            WHERE e.event_type = 'adjustment'

                AND (
                    t.ledger_event_id IS NULL

                    OR t.event_type
                        IS DISTINCT FROM 'consumption'

                    OR t.sequence >= e.sequence
                )

        ) AS invalid_adjustment_target_count

    FROM rrap.ledger_events AS e

    JOIN rrap.accounting_bases AS b

        ON b.accounting_basis_hash =
           e.accounting_basis_hash

    LEFT JOIN rrap.calculation_receipts AS r

        ON r.receipt_id = e.receipt_id

        AND r.receipt_hash = e.receipt_hash

    LEFT JOIN rrap.ledger_events AS t

        ON t.ledger_id = e.ledger_id

        AND t.ledger_event_id =
            e.target_ledger_event_id

        AND t.ledger_event_hash =
            e.target_ledger_event_hash

        AND t.accounting_basis_hash =
            e.accounting_basis_hash

    GROUP BY e.ledger_id

),

negative_stats AS (

    SELECT
        ledger_id,

        COUNT(*) FILTER (
            WHERE running_effective_consumption < 0
        ) AS negative_history_count

    FROM rrap.v_entry_running_history

    GROUP BY ledger_id

),

reversal_stats AS (

    SELECT
        ledger_id,

        COUNT(*) FILTER (

            WHERE adjustment_type = 'reversal'

                AND (
                    amount_numeric >= 0

                    OR running_effective_consumption <> 0
                )

        ) AS invalid_reversal_count

    FROM rrap.v_entry_running_history

    GROUP BY ledger_id

),

summary AS (

    SELECT
        l.ledger_id,

        COALESCE(
            s.event_count,
            0
        ) AS event_count,

        COALESCE(
            s.source_sequence,
            0
        ) AS source_sequence,

        CASE
            WHEN COALESCE(s.event_count, 0) = 0
                THEN TRUE

            ELSE
                s.first_sequence = 1

                AND s.event_count =
                    s.source_sequence
        END AS sequence_contiguous,

        COALESCE(
            s.event_hash_or_payload_mismatch_count,
            0
        ) AS event_hash_or_payload_mismatch_count,

        COALESCE(
            s.basis_payload_mismatch_count,
            0
        ) AS basis_payload_mismatch_count,

        COALESCE(
            s.consumption_receipt_mismatch_count,
            0
        ) AS consumption_receipt_mismatch_count,

        COALESCE(
            s.invalid_adjustment_target_count,
            0
        ) AS invalid_adjustment_target_count,

        COALESCE(
            n.negative_history_count,
            0
        ) AS negative_history_count,

        COALESCE(
            rv.invalid_reversal_count,
            0
        ) AS invalid_reversal_count

    FROM rrap.ledgers AS l

    LEFT JOIN event_stats AS s
        ON s.ledger_id = l.ledger_id

    LEFT JOIN negative_stats AS n
        ON n.ledger_id = l.ledger_id

    LEFT JOIN reversal_stats AS rv
        ON rv.ledger_id = l.ledger_id

)

SELECT
    summary.*,

    CASE
        WHEN NOT sequence_contiguous

            OR event_hash_or_payload_mismatch_count > 0

            OR basis_payload_mismatch_count > 0

            OR consumption_receipt_mismatch_count > 0

            OR invalid_adjustment_target_count > 0

            OR negative_history_count > 0

            OR invalid_reversal_count > 0

            THEN 'inconsistent'

        WHEN event_count = 0
            THEN 'empty'

        ELSE 'locally_consistent'
    END AS integrity_status

FROM summary;


-- ============================================================
-- 20. Historical Basis Projection Function
--
-- Reconstruct a basis total from an exact prefix of
-- the ledger event stream.
--
-- Sequence zero represents an empty history.
-- A basis with no entries in the requested prefix
-- returns no projection row.
--
-- The function refuses nonexistent future sequences
-- and incomplete sequence prefixes.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.project_basis_at(

    p_ledger_id TEXT,

    p_accounting_basis_hash TEXT,

    p_source_sequence BIGINT

)

RETURNS TABLE (

    ledger_id TEXT,

    accounting_basis_hash TEXT,

    projection_type TEXT,

    projection_parameters JSONB,

    source_sequence BIGINT,

    indicator TEXT,

    output_unit TEXT,

    profile_id TEXT,

    profile_version TEXT,

    original_entry_count BIGINT,

    adjustment_count BIGINT,

    gross_consumption NUMERIC,

    net_adjustment NUMERIC,

    effective_consumption NUMERIC

)

LANGUAGE plpgsql
STABLE
SECURITY INVOKER

SET search_path TO pg_catalog, rrap

AS $$

DECLARE

    v_head BIGINT;

    v_prefix_count BIGINT;

    v_basis_count BIGINT;

BEGIN

    IF p_ledger_id IS NULL

        OR p_accounting_basis_hash IS NULL

        OR p_source_sequence IS NULL

        OR p_source_sequence < 0

    THEN

        RAISE EXCEPTION
            'RPL-E029: Invalid projection parameters';

    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM rrap.ledgers AS l

        WHERE l.ledger_id = p_ledger_id

    ) THEN

        RAISE EXCEPTION
            'RPL-E029: Unknown ledger: %',
            p_ledger_id;

    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM rrap.accounting_bases AS b

        WHERE b.accounting_basis_hash =
              p_accounting_basis_hash

    ) THEN

        RAISE EXCEPTION
            'RPL-E029: Unknown accounting basis: %',
            p_accounting_basis_hash;

    END IF;


    SELECT COALESCE(
        MAX(e.sequence),
        0
    )

    INTO v_head

    FROM rrap.ledger_events AS e

    WHERE e.ledger_id = p_ledger_id;


    IF p_source_sequence > v_head THEN

        RAISE EXCEPTION
            'RPL-E030: Requested sequence % exceeds ledger head %',
            p_source_sequence,
            v_head;

    END IF;


    SELECT COUNT(*)

    INTO v_prefix_count

    FROM rrap.ledger_events AS e

    WHERE
        e.ledger_id = p_ledger_id

        AND e.sequence <= p_source_sequence;


    IF v_prefix_count <> p_source_sequence THEN

        RAISE EXCEPTION
            'RPL-E030: Incomplete ledger history at sequence %',
            p_source_sequence;

    END IF;


    SELECT COUNT(*)

    INTO v_basis_count

    FROM rrap.ledger_events AS e

    WHERE
        e.ledger_id = p_ledger_id

        AND e.accounting_basis_hash =
            p_accounting_basis_hash

        AND e.sequence <= p_source_sequence;


    IF v_basis_count = 0 THEN

        RETURN;

    END IF;


    IF EXISTS (

        SELECT 1

        FROM rrap.v_entry_running_history AS h

        WHERE
            h.ledger_id = p_ledger_id

            AND h.accounting_basis_hash =
                p_accounting_basis_hash

            AND h.sequence <= p_source_sequence

            AND h.running_effective_consumption < 0

    ) THEN

        RAISE EXCEPTION
            'RPL-E030: Invalid negative consumption in ledger prefix';

    END IF;


    IF EXISTS (

        SELECT 1

        FROM rrap.ledger_events AS e

        LEFT JOIN rrap.ledger_events AS target

            ON target.ledger_id = e.ledger_id

            AND target.ledger_event_id =
                e.target_ledger_event_id

            AND target.ledger_event_hash =
                e.target_ledger_event_hash

            AND target.accounting_basis_hash =
                e.accounting_basis_hash

        WHERE
            e.ledger_id = p_ledger_id

            AND e.accounting_basis_hash =
                p_accounting_basis_hash

            AND e.sequence <= p_source_sequence

            AND e.event_type = 'adjustment'

            AND (
                target.ledger_event_id IS NULL

                OR target.event_type <>
                    'consumption'

                OR target.sequence >= e.sequence
            )

    ) THEN

        RAISE EXCEPTION
            'RPL-E030: Invalid adjustment target in ledger prefix';

    END IF;


    RETURN QUERY

    SELECT
        e.ledger_id::TEXT,

        e.accounting_basis_hash::TEXT,

        'basis_total'::TEXT,

        '{}'::JSONB,

        p_source_sequence,

        b.indicator,

        b.output_unit,

        b.profile_id::TEXT,

        b.profile_version,

        COUNT(*) FILTER (
            WHERE e.event_type = 'consumption'
        ),

        COUNT(*) FILTER (
            WHERE e.event_type = 'adjustment'
        ),

        SUM(
            CASE
                WHEN e.event_type = 'consumption'
                    THEN e.amount_numeric
                ELSE 0.000000::NUMERIC
            END
        ),

        SUM(
            CASE
                WHEN e.event_type = 'adjustment'
                    THEN e.amount_numeric
                ELSE 0.000000::NUMERIC
            END
        ),

        SUM(e.amount_numeric)

    FROM rrap.ledger_events AS e

    JOIN rrap.accounting_bases AS b

        ON b.accounting_basis_hash =
           e.accounting_basis_hash

    WHERE
        e.ledger_id = p_ledger_id

        AND e.accounting_basis_hash =
            p_accounting_basis_hash

        AND e.sequence <= p_source_sequence

    GROUP BY
        e.ledger_id,
        e.accounting_basis_hash,
        b.indicator,
        b.output_unit,
        b.profile_id,
        b.profile_version;

END;

$$;


-- ============================================================
-- 21. Historical JSON Projection Function
--
-- Convert the SQL projection into the RP-LEDGER
-- projection representation.
--
-- Numeric accounting amounts are serialized as strings
-- with six decimal places.
--
-- No row is returned if no accounting entries exist
-- for the requested basis and prefix.
-- ============================================================

CREATE OR REPLACE FUNCTION rrap.project_basis_json_at(

    p_ledger_id TEXT,

    p_accounting_basis_hash TEXT,

    p_source_sequence BIGINT

)

RETURNS SETOF JSONB

LANGUAGE SQL
STABLE
SECURITY INVOKER

SET search_path TO pg_catalog, rrap

AS $$

    SELECT jsonb_build_object(

        'protocol',
        'RP-LEDGER',

        'version',
        '0.1',

        'ledger_id',
        p.ledger_id,

        'accounting_basis_hash',
        p.accounting_basis_hash,

        'projection_type',
        p.projection_type,

        'projection_parameters',
        p.projection_parameters,

        'source_sequence',
        p.source_sequence,

        'indicator',
        p.indicator,

        'output_unit',
        p.output_unit,

        'profile_id',
        p.profile_id,

        'profile_version',
        p.profile_version,

        'original_entry_count',
        p.original_entry_count,

        'adjustment_count',
        p.adjustment_count,

        'gross_consumption',
        p.gross_consumption::TEXT,

        'net_adjustment',
        p.net_adjustment::TEXT,

        'effective_consumption',
        p.effective_consumption::TEXT

    )

    FROM rrap.project_basis_at(

        p_ledger_id,

        p_accounting_basis_hash,

        p_source_sequence

    ) AS p;

$$;


-- ============================================================
-- 22. Documentation
-- ============================================================

COMMENT ON VIEW rrap.v_observation_metrics IS
    'Expanded observation metrics with preserved states and boundaries.';

COMMENT ON VIEW rrap.v_measurement_coverage IS
    'Known metric coverage by field count, not physical resource coverage.';

COMMENT ON VIEW rrap.v_current_observations IS
    'Latest accepted observation lineage heads without rewriting history.';

COMMENT ON VIEW rrap.v_calculation_results IS
    'Calculation results preserving formula identity and measurement metadata.';

COMMENT ON VIEW rrap.v_audit_history IS
    'Recorded independent audit history.';

COMMENT ON VIEW rrap.v_latest_audit_results IS
    'Latest recorded audit per receipt using deterministic ordering.';

COMMENT ON VIEW rrap.v_verified_receipts IS
    'Receipts with latest recorded verified audits; not an authorization boundary.';

COMMENT ON VIEW rrap.v_ledger_receipt_candidates IS
    'Basic additive receipt candidates requiring further trusted admission checks.';

COMMENT ON VIEW rrap.v_ledger_event_history IS
    'Accepted ledger event history with exact accounting basis identity.';

COMMENT ON VIEW rrap.v_effective_consumption IS
    'Current original-entry consumption reconstructed from adjustments.';

COMMENT ON VIEW rrap.v_ledger_basis_totals IS
    'Current additive accounting totals partitioned by ledger and basis.';

COMMENT ON VIEW rrap.v_daily_resource_accounting IS
    'UTC accounting-day movements using ledger recording timestamps.';

COMMENT ON VIEW rrap.v_execution_outcome_totals IS
    'Consumption grouped by original execution outcome within each basis.';

COMMENT ON VIEW rrap.v_receipt_measurement_classes IS
    'Measurement evidence classification of calculation receipts.';

COMMENT ON VIEW rrap.v_effective_consumption_evidence IS
    'Effective consumption with original and corrected observation evidence.';

COMMENT ON VIEW rrap.v_measurement_class_totals IS
    'Basis totals partitioned by observation measurement evidence class.';

COMMENT ON VIEW rrap.v_ledger_running_history IS
    'Running totals reconstructed in accepted ledger sequence order.';

COMMENT ON VIEW rrap.v_entry_running_history IS
    'Historical effective consumption of each original ledger entry.';

COMMENT ON VIEW rrap.v_ledger_integrity_summary IS
    'Local ledger diagnostics, not independent authenticity verification.';

COMMENT ON FUNCTION rrap.project_basis_at(
    TEXT,
    TEXT,
    BIGINT
) IS
    'Reconstruct an exact historical accounting basis projection.';

COMMENT ON FUNCTION rrap.project_basis_json_at(
    TEXT,
    TEXT,
    BIGINT
) IS
    'Serialize a historical basis projection as RP-LEDGER JSON.';


-- ============================================================
-- 23. Implementation Boundaries
--
-- These views and functions are read-only analytical
-- projections of stored records.
--
-- They do not independently establish:
--
--   1. Observation authenticity.
--   2. Physical resource measurement accuracy.
--   3. Verifier authorization.
--   4. Complete RP-CANON-001 conformance.
--   5. Semantic resource independence.
--   6. Full correction lineage validity.
--   7. Correctness of every historical adjustment delta.
--   8. Protection against privileged database modification.
--   9. Detection of an unanchored deleted history suffix.
--
-- Trusted admission and append-only protection must be
-- implemented by audit-protection.sql and application logic.
--
-- Cross-basis aggregation is intentionally unsupported.
-- No currency or monetary settlement is represented.
-- ============================================================

COMMIT;

-- End of sql/views.sql
