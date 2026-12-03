#!/usr/bin/env python3
"""
Reasoning Resource Accounting Protocol (RRAP)
Reference Accounting Test Suite v0.1

File: tests/test_accounting.py

Requirements:
    Python 3.11+
    jsonschema >= 4.18, < 5

Run:
    python -m unittest discover -s tests -v

Scope:
    RP-LOG
    RP-FORMULA
    RP-AUDIT
    RP-LEDGER
    RP-CANON-001
    Historical accounting projections

This suite tests the Python reference implementation.
It does not establish PostgreSQL conformance, production
authorization, physical measurement accuracy or authenticity.
"""

from __future__ import annotations

import copy
import sys
import unittest

from decimal import (
    Decimal,
    DivisionByZero,
    localcontext,
)

from pathlib import Path


# ============================================================
# 1. Import Reference Implementation
# ============================================================

ROOT = Path(__file__).resolve().parents[1]

if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))


from scripts.validate import (
    ValidationError,
    ProfileRegistry,
    ReferenceSuite,
    Ledger,
    strict_loads,
    load_json,
    canonicalize,
    canonical_equal,
    sha256_hash,
    hash_without_field,
    validate_schema,
    validate_observation,
    validate_profile,
    register_observation,
    normalize,
    calculate,
    generate_receipt,
    audit_receipt,
    create_accounting_basis,
    create_consumption,
    create_adjustment,
    amount_to_integer,
    integer_to_amount,
    decimal_context,
    evaluate_expression,
    deep_merge,
    materialize_observation,
)


# ============================================================
# 2. Shared Test Configuration
# ============================================================

AUTHORITY = "authority://local-accounting-operator"

LEDGER_ID = "ledger-test-001"

SCOPE_ID = "scope-test-001"

BASE_TIME = "2026-12-03T00:00:08Z"

TEST_TIME = "2026-12-03T00:15:00Z"


# ============================================================
# 3. Base Test Case
# ============================================================

class RRAPTestCase(unittest.TestCase):

    @classmethod
    def setUpClass(cls):

        cls.registry_data = load_json(
            "registry/formula-profiles.json"
        )

        cls.basic_data = load_json(
            "examples/basic-event.json"
        )

        cls.agent_data = load_json(
            "examples/agent-event.json"
        )

        cls.unknown_data = load_json(
            "examples/unknown-resource.json"
        )

        cls.failed_data = load_json(
            "examples/failed-event.json"
        )

        cls.receipt_data = load_json(
            "examples/calculation-receipt.json"
        )

        cls.adjustment_data = load_json(
            "examples/ledger-adjustment.json"
        )

    def setUp(self):

        self.registry = ProfileRegistry(
            copy.deepcopy(self.registry_data)
        )

        self.basic = copy.deepcopy(
            self.basic_data
        )

        self.agent = copy.deepcopy(
            self.agent_data
        )

        self.unknown = copy.deepcopy(
            self.unknown_data
        )

        self.failed = copy.deepcopy(
            self.failed_data
        )

        self.receipt = copy.deepcopy(
            self.receipt_data
        )

        self.adjustment_fixture = copy.deepcopy(
            self.adjustment_data
        )

        self.profile = self.registry.default(
            "RP-E"
        )

    def assertRejected(
        self,
        function,
        *args,
        expected_code=None,
        **kwargs,
    ):

        with self.assertRaises(
            ValidationError
        ) as context:

            function(*args, **kwargs)

        error = context.exception

        if expected_code is not None:

            self.assertEqual(
                error.code,
                expected_code,
                str(error),
            )

        return error

    def assertCanonicalEqual(
        self,
        actual,
        expected,
    ):

        self.assertTrue(
            canonical_equal(
                actual,
                expected,
            ),
            "Canonical records differ",
        )

    def new_ledger(
        self,
        observation=None,
        allow_test_profiles=False,
    ):

        if observation is None:
            observation = self.basic

        ledger = Ledger(
            LEDGER_ID,
            self.registry,
            authorities={AUTHORITY},
            allow_test_profiles=allow_test_profiles,
        )

        ledger.register_observation(observation)

        receipt = generate_receipt(
            observation,
            self.profile,
            "receipt-test-001",
            "2026-12-03T00:10:00Z",
            ledger.observations,
        )

        ledger.register_receipt(receipt)

        audit = ledger.verify(
            receipt["receipt_id"],
            "audit-test-001",
        )

        self.assertEqual(
            audit["outcome"],
            "verified",
            audit["errors"],
        )

        basis = create_accounting_basis(
            receipt,
            SCOPE_ID,
        )

        original = create_consumption(
            LEDGER_ID,
            "ledger-event-test-001",
            1,
            "2026-12-03T00:10:01Z",
            basis,
            observation,
            receipt,
            audit,
        )

        self.assertEqual(
            ledger.admit(original),
            "admitted",
        )

        return ledger, original

    def corrected_ledger(self):

        ledger, original = self.new_ledger()

        correction = copy.deepcopy(
            self.adjustment_fixture[
                "observation_correction"
            ]
        )

        ledger.register_observation(
            correction
        )

        receipt = generate_receipt(
            correction,
            self.profile,
            "receipt-test-correction-001",
            "2026-12-03T00:11:00Z",
            ledger.observations,
        )

        ledger.register_receipt(receipt)

        audit = ledger.verify(
            receipt["receipt_id"],
            "audit-test-correction-001",
        )

        self.assertEqual(
            audit["outcome"],
            "verified",
            audit["errors"],
        )

        adjustment = create_adjustment(
            original,
            "ledger-adjustment-test-001",
            2,
            "2026-12-03T00:11:01Z",
            "-100.000000",
            "observation_correction",
            "Synthetic observation correction",
            AUTHORITY,
            receipt,
            audit,
        )

        self.assertEqual(
            ledger.admit(adjustment),
            "admitted",
        )

        return (
            ledger,
            original,
            correction,
            receipt,
            audit,
            adjustment,
        )

    def create_candidate(
        self,
        ledger,
        observation,
        original,
        suffix="002",
    ):

        ledger.register_observation(
            observation
        )

        receipt = generate_receipt(
            observation,
            self.profile,
            f"receipt-candidate-{suffix}",
            "2026-12-03T00:12:00Z",
            ledger.observations,
        )

        ledger.register_receipt(receipt)

        audit = ledger.verify(
            receipt["receipt_id"],
            f"audit-candidate-{suffix}",
        )

        self.assertEqual(
            audit["outcome"],
            "verified",
            audit["errors"],
        )

        return create_consumption(
            ledger.ledger_id,
            f"ledger-candidate-{suffix}",
            ledger.head() + 1,
            "2026-12-03T00:12:01Z",
            original["accounting_basis"],
            observation,
            receipt,
            audit,
        )

    def assertLedgerUnchanged(
        self,
        ledger,
        before,
    ):

        self.assertCanonicalEqual(
            ledger.events,
            before,
        )

        self.assertEqual(
            ledger.head(),
            len(before),
        )


# ============================================================
# 4. Canonicalization Tests
# ============================================================

class TestCanonicalization(RRAPTestCase):

    def test_empty_object_hash(self):

        self.assertEqual(
            sha256_hash({}),
            "sha256:"
            "44136fa355b3678a1146ad16f7e8649e"
            "94fb4fc21fe77e8310c060f61caaff8a",
        )

    def test_reference_object_hash(self):

        self.assertEqual(
            sha256_hash({"a": 1, "b": 2}),
            "sha256:"
            "43258cff783fe7036d8a43033f830adf"
            "c60ec037382473548ac742b888292777",
        )

    def test_key_order_independence(self):

        first = strict_loads(
            '{"b":2,"a":1}'
        )

        second = strict_loads(
            '{"a":1,"b":2}'
        )

        self.assertEqual(
            canonicalize(first),
            canonicalize(second),
        )

        self.assertEqual(
            sha256_hash(first),
            sha256_hash(second),
        )

    def test_decimal_representation_independence(self):

        first = strict_loads(
            '{"value":1.000}'
        )

        second = strict_loads(
            '{"value":1e0}'
        )

        third = strict_loads(
            '{"value":1}'
        )

        self.assertCanonicalEqual(
            first,
            second,
        )

        self.assertCanonicalEqual(
            second,
            third,
        )

    def test_negative_zero_normalization(self):

        for value in (
            "0",
            "-0",
            "0.000",
            "-0.000",
            "0e10",
        ):

            with self.subTest(value=value):

                self.assertEqual(
                    canonicalize(
                        strict_loads(value)
                    ),
                    b"0",
                )

    def test_decimal_precision_preserved(self):

        value = (
            "12345678901234567890."
            "12345678901234567890"
        )

        expected = (
            "12345678901234567890."
            "1234567890123456789"
        )

        actual = canonicalize(
            strict_loads(value)
        )

        self.assertEqual(
            actual,
            expected.encode("utf-8"),
        )

        self.assertEqual(
            Decimal(actual.decode("utf-8")),
            Decimal(value),
        )

    def test_array_order_preserved(self):

        first = [1, 2, 3]

        second = [3, 2, 1]

        self.assertNotEqual(
            sha256_hash(first),
            sha256_hash(second),
        )

    def test_unicode_not_normalized(self):

        first = "\u00e9"

        second = "e\u0301"

        self.assertNotEqual(
            sha256_hash(first),
            sha256_hash(second),
        )

    def test_duplicate_json_keys_rejected(self):

        self.assertRejected(
            strict_loads,
            '{"a":1,"a":2}',
            expected_code="JSON-DUPLICATE",
        )

    def test_non_finite_numbers_rejected(self):

        for value in (
            "NaN",
            "Infinity",
            "-Infinity",
        ):

            with self.subTest(value=value):

                self.assertRejected(
                    strict_loads,
                    '{"value":' + value + '}',
                    expected_code="JSON-NON-FINITE",
                )

    def test_invalid_unicode_rejected(self):

        self.assertRejected(
            strict_loads,
            '{"value":"\\ud800"}',
            expected_code="JSON-UNICODE",
        )

    def test_significand_limit(self):

        self.assertRejected(
            strict_loads,
            "1" * 1025,
            expected_code="JSON-LIMIT",
        )

    def test_exponent_limit(self):

        self.assertRejected(
            strict_loads,
            "1e1025",
            expected_code="JSON-LIMIT",
        )

    def test_depth_limit(self):

        raw = "[" * 129 + "0" + "]" * 129

        self.assertRejected(
            strict_loads,
            raw,
            expected_code="JSON-LIMIT",
        )

    def test_scaled_integer_round_trip(self):

        values = (
            "0.000000",
            "0.000001",
            "2400.000000",
            "-100.000000",
            "12345678901234567890.123456",
        )

        for value in values:

            with self.subTest(value=value):

                self.assertEqual(
                    integer_to_amount(
                        amount_to_integer(value)
                    ),
                    value,
                )

    def test_negative_zero_accounting_rejected(self):

        self.assertRejected(
            amount_to_integer,
            "-0.000000",
            expected_code="RPL-E021",
        )


# ============================================================
# 5. T-001: Observation Validation
# ============================================================

class TestObservationValidation(RRAPTestCase):

    def test_t001_valid_observations(self):

        observations = (
            self.basic,
            self.agent,
            self.unknown,
            self.failed,
        )

        for event in observations:

            with self.subTest(
                event_id=event["event_id"]
            ):

                self.assertTrue(
                    validate_observation(event)
                )

    def test_t001_seven_core_metrics(self):

        expected = {
            "input_tokens",
            "visible_output_tokens",
            "reasoning_tokens",
            "latency_ms",
            "tool_calls",
            "accelerator_seconds",
            "energy_joule",
        }

        self.assertEqual(
            set(self.basic["metrics"]),
            expected,
        )

    def test_t001_observation_replay(self):

        records = {}

        self.assertEqual(
            register_observation(
                records,
                self.basic,
            ),
            "accepted",
        )

        self.assertEqual(
            register_observation(
                records,
                self.basic,
            ),
            "idempotent_replay",
        )

        self.assertEqual(
            len(records),
            1,
        )

    def test_t001_observation_identity_conflict(self):

        records = {}

        register_observation(
            records,
            self.basic,
        )

        changed = deep_merge(
            self.basic,
            {
                "metrics": {
                    "input_tokens": {
                        "value": 1100
                    }
                }
            },
        )

        self.assertRejected(
            register_observation,
            records,
            changed,
            expected_code="RPLOG-E003",
        )

        self.assertCanonicalEqual(
            records["evt-001"],
            self.basic,
        )

    def test_t001_execution_self_parent(self):

        candidate = deep_merge(
            self.basic,
            {
                "execution": {
                    "parent_execution_id": "exec-001"
                }
            },
        )

        self.assertRejected(
            validate_observation,
            candidate,
        )

    def test_t001_execution_hierarchy_cycle(self):

        records = {}

        first = deep_merge(
            self.basic,
            {
                "event_id": "evt-cycle-test-a",
                "execution": {
                    "execution_id": "exec-cycle-test-a",
                    "parent_execution_id":
                        "exec-cycle-test-b",
                },
            },
        )

        second = deep_merge(
            self.basic,
            {
                "event_id": "evt-cycle-test-b",
                "execution": {
                    "execution_id": "exec-cycle-test-b",
                    "parent_execution_id":
                        "exec-cycle-test-a",
                },
            },
        )

        register_observation(
            records,
            first,
        )

        self.assertRejected(
            register_observation,
            records,
            second,
            expected_code="RPLOG-E010",
        )

        self.assertEqual(
            len(records),
            1,
        )

    def test_t001_correction_requires_target(self):

        correction = copy.deepcopy(
            self.adjustment_fixture[
                "observation_correction"
            ]
        )

        self.assertRejected(
            validate_observation,
            correction,
            {},
            expected_code="RPLOG-E013",
        )

    def test_t001_valid_correction(self):

        records = {}

        register_observation(
            records,
            self.basic,
        )

        correction = copy.deepcopy(
            self.adjustment_fixture[
                "observation_correction"
            ]
        )

        self.assertEqual(
            register_observation(
                records,
                correction,
            ),
            "accepted",
        )

        self.assertEqual(
            len(records),
            2,
        )

        self.assertCanonicalEqual(
            records["evt-001"],
            self.basic,
        )

    def test_t001_conflicting_correction_branch(self):

        records = {}

        register_observation(
            records,
            self.basic,
        )

        correction = copy.deepcopy(
            self.adjustment_fixture[
                "observation_correction"
            ]
        )

        register_observation(
            records,
            correction,
        )

        conflicting = deep_merge(
            correction,
            {
                "event_id":
                    "evt-conflicting-correction",
                "metrics": {
                    "input_tokens": {
                        "value": 800
                    }
                },
            },
        )

        self.assertRejected(
            register_observation,
            records,
            conflicting,
            expected_code="RPLOG-E014",
        )

        self.assertEqual(
            len(records),
            2,
        )


# ============================================================
# 6. T-002: Deterministic Calculation
# ============================================================

class TestDeterministicCalculation(RRAPTestCase):

    def test_t002_basic_result(self):

        result = calculate(
            self.basic,
            self.profile,
        )

        self.assertEqual(
            result["status"],
            "complete",
        )

        self.assertEqual(
            result["result"],
            "2400.000000",
        )

    def test_t002_repeated_calculation(self):

        original = calculate(
            self.basic,
            self.profile,
        )

        for iteration in range(10):

            with self.subTest(
                iteration=iteration
            ):

                repeated = calculate(
                    self.basic,
                    self.profile,
                )

                self.assertCanonicalEqual(
                    original,
                    repeated,
                )

    def test_t002_agent_indicators(self):

        expected = {
            "RP-E": "2550.000000",
            "RP-I": "20.800000",
            "RP-J": "125.500000",
        }

        for indicator, value in expected.items():

            with self.subTest(
                indicator=indicator
            ):

                result = calculate(
                    self.agent,
                    self.registry.default(indicator),
                )

                self.assertEqual(
                    result["status"],
                    "complete",
                )

                self.assertEqual(
                    result["result"],
                    value,
                )

    def test_t002_decimal_context_independence(self):

        original = calculate(
            self.basic,
            self.profile,
        )

        with localcontext() as context:

            context.prec = 8

            repeated = calculate(
                self.basic,
                self.profile,
            )

        self.assertCanonicalEqual(
            original,
            repeated,
        )

    def test_t002_observation_not_mutated(self):

        before = copy.deepcopy(
            self.basic
        )

        calculate(
            self.basic,
            self.profile,
        )

        self.assertCanonicalEqual(
            self.basic,
            before,
        )

    def test_t002_energy_boundary_preserved(self):

        profile = self.registry.default(
            "RP-J"
        )

        snapshot = normalize(
            self.agent,
            profile,
        )

        expected = self.agent["metrics"][
            "energy_joule"
        ]["boundary_override"]

        self.assertCanonicalEqual(
            snapshot["effective_boundaries"][
                "energy_joule"
            ],
            expected,
        )

    def test_t002_receipt_reproducibility(self):

        first = generate_receipt(
            self.basic,
            self.profile,
            "receipt-deterministic-001",
            TEST_TIME,
        )

        second = generate_receipt(
            self.basic,
            self.profile,
            "receipt-deterministic-001",
            TEST_TIME,
        )

        self.assertCanonicalEqual(
            first,
            second,
        )

        self.assertEqual(
            first["receipt_hash"],
            second["receipt_hash"],
        )


# ============================================================
# 7. T-003: Historical Profile Reproduction
# ============================================================

class TestHistoricalProfiles(RRAPTestCase):

    def test_t003_both_versions_resolvable(self):

        first = self.registry.resolve(
            "RP-E-001",
            "1.0.0",
        )

        second = self.registry.resolve(
            "RP-E-001",
            "1.1.0",
        )

        self.assertTrue(
            validate_profile(first)
        )

        self.assertTrue(
            validate_profile(second)
        )

        self.assertNotEqual(
            sha256_hash(first),
            sha256_hash(second),
        )

    def test_t003_version_change_results(self):

        expected = {
            "1.0.0": "2400.000000",
            "1.1.0": "2800.000000",
        }

        for version, value in expected.items():

            with self.subTest(version=version):

                profile = self.registry.resolve(
                    "RP-E-001",
                    version,
                )

                result = calculate(
                    self.basic,
                    profile,
                )

                self.assertEqual(
                    result["result"],
                    value,
                )

    def test_t003_historical_receipt(self):

        profile = self.registry.resolve(
            self.receipt["profile_id"],
            self.receipt["profile_version"],
        )

        audit = audit_receipt(
            self.receipt,
            self.basic,
            profile,
        )

        self.assertEqual(
            audit["outcome"],
            "verified",
            audit["errors"],
        )

    def test_t003_latest_version_not_substituted(self):

        wrong_profile = self.registry.resolve(
            "RP-E-001",
            "1.1.0",
        )

        audit = audit_receipt(
            self.receipt,
            self.basic,
            wrong_profile,
        )

        self.assertEqual(
            audit["outcome"],
            "rejected",
        )

    def test_t003_missing_historical_profile(self):

        audit = audit_receipt(
            self.receipt,
            self.basic,
            None,
        )

        self.assertEqual(
            audit["outcome"],
            "unavailable",
        )

    def test_t003_default_version_unchanged(self):

        self.assertEqual(
            self.registry.default("RP-E")[
                "profile_version"
            ],
            "1.0.0",
        )

    def test_t003_profile_replay(self):

        self.assertEqual(
            self.registry.register(
                self.profile
            ),
            "idempotent_replay",
        )

    def test_t003_profile_identity_conflict(self):

        changed = deep_merge(
            self.profile,
            {
                "description":
                    "Conflicting profile definition"
            },
        )

        self.assertRejected(
            self.registry.register,
            changed,
            expected_code="RRAP-E005",
        )

    def test_t003_resolved_profile_is_copy(self):

        resolved = self.registry.resolve(
            "RP-E-001",
            "1.0.0",
        )

        resolved["coefficients"][
            "w_input"
        ] = "999"

        original = self.registry.resolve(
            "RP-E-001",
            "1.0.0",
        )

        self.assertEqual(
            original["coefficients"][
                "w_input"
            ],
            "1",
        )


# ============================================================
# 8. T-004: Unknown and Zero Separation
# ============================================================

class TestUnknownResources(RRAPTestCase):

    def test_t004_unknown_observation_accepted(self):

        self.assertTrue(
            validate_observation(
                self.unknown
            )
        )

    def test_t004_unknown_required_input(self):

        result = calculate(
            self.unknown,
            self.profile,
        )

        self.assertEqual(
            result["status"],
            "unavailable",
        )

        self.assertIsNone(
            result["result"]
        )

        self.assertEqual(
            result["reason"],
            "missing_required_input",
        )

    def test_t004_known_zero_preserved(self):

        snapshot = normalize(
            self.unknown,
            self.profile,
        )

        self.assertEqual(
            snapshot["inputs"][
                "tool_calls"
            ]["value"],
            0,
        )

        self.assertIsNone(
            snapshot["inputs"][
                "reasoning_tokens"
            ]["value"]
        )

    def test_t004_unused_unknown_inputs(self):

        result = calculate(
            self.basic,
            self.profile,
        )

        self.assertEqual(
            result["status"],
            "complete",
        )

        self.assertEqual(
            result["result"],
            "2400.000000",
        )

    def test_t004_known_zero_calculation(self):

        event = deep_merge(
            self.basic,
            {
                "metrics": {
                    "input_tokens": {
                        "value": 0
                    },
                    "visible_output_tokens": {
                        "value": 0
                    },
                    "reasoning_tokens": {
                        "value": 0
                    },
                    "tool_calls": {
                        "value": 0
                    },
                }
            },
        )

        result = calculate(
            event,
            self.profile,
        )

        self.assertEqual(
            result["status"],
            "complete",
        )

        self.assertEqual(
            result["result"],
            "0.000000",
        )

        self.assertEqual(
            result["measurement_completeness"][
                "known_count"
            ],
            4,
        )

    def test_t004_unavailable_receipt_can_verify(self):

        receipt = generate_receipt(
            self.unknown,
            self.profile,
            "receipt-unavailable-001",
            TEST_TIME,
        )

        audit = audit_receipt(
            receipt,
            self.unknown,
            self.profile,
        )

        self.assertEqual(
            receipt["status"],
            "unavailable",
        )

        self.assertEqual(
            audit["outcome"],
            "verified",
        )

    def test_t004_unavailable_receipt_not_accountable(self):

        receipt = generate_receipt(
            self.unknown,
            self.profile,
            "receipt-unavailable-002",
            TEST_TIME,
        )

        self.assertRejected(
            create_accounting_basis,
            receipt,
            SCOPE_ID,
            expected_code="RPL-E010",
        )

    def test_t004_zero_consumption_admitted(self):

        observation = deep_merge(
            self.basic,
            {
                "metrics": {
                    "input_tokens": {
                        "value": 0
                    },
                    "visible_output_tokens": {
                        "value": 0
                    },
                    "reasoning_tokens": {
                        "value": 0
                    },
                }
            },
        )

        ledger, original = self.new_ledger(
            observation=observation
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertEqual(
            projection["effective_consumption"],
            "0.000000",
        )

        self.assertEqual(
            projection["original_entry_count"],
            1,
        )


# ============================================================
# 9. T-005: Failed Execution Accounting
# ============================================================

class TestFailedExecution(RRAPTestCase):

    def test_t005_failed_execution_valid(self):

        self.assertEqual(
            self.failed["execution"]["outcome"],
            "failed",
        )

        self.assertTrue(
            validate_observation(
                self.failed
            )
        )

    def test_t005_failed_execution_calculable(self):

        expected = {
            "RP-E": "3300.000000",
            "RP-I": "54.720000",
            "RP-J": "180.000000",
        }

        for indicator, value in expected.items():

            with self.subTest(
                indicator=indicator
            ):

                result = calculate(
                    self.failed,
                    self.registry.default(
                        indicator
                    ),
                )

                self.assertEqual(
                    result["status"],
                    "complete",
                )

                self.assertEqual(
                    result["result"],
                    value,
                )

    def test_t005_failed_execution_accounted(self):

        ledger, original = self.new_ledger(
            observation=self.failed
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertEqual(
            projection["effective_consumption"],
            "3300.000000",
        )

        self.assertEqual(
            ledger.head(),
            1,
        )

    def test_t005_failed_execution_not_zeroed(self):

        result = calculate(
            self.failed,
            self.profile,
        )

        self.assertGreater(
            Decimal(result["result"]),
            Decimal("0"),
        )


# ============================================================
# 10. T-006: Append-only Adjustments
# ============================================================

class TestLedgerAdjustments(RRAPTestCase):

    def test_t006_observation_correction(self):

        (
            ledger,
            original,
            correction,
            receipt,
            audit,
            adjustment,
        ) = self.corrected_ledger()

        self.assertEqual(
            original["amount"],
            "2400.000000",
        )

        self.assertEqual(
            receipt["result"],
            "2300.000000",
        )

        self.assertEqual(
            adjustment["amount"],
            "-100.000000",
        )

        self.assertEqual(
            ledger.head(),
            2,
        )

    def test_t006_original_event_immutable(self):

        (
            ledger,
            original,
            correction,
            receipt,
            audit,
            adjustment,
        ) = self.corrected_ledger()

        self.assertCanonicalEqual(
            ledger.events[0],
            original,
        )

        self.assertCanonicalEqual(
            ledger.observations["evt-001"],
            self.basic,
        )

    def test_t006_effective_consumption(self):

        (
            ledger,
            original,
            *rest,
        ) = self.corrected_ledger()

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertEqual(
            projection["gross_consumption"],
            "2400.000000",
        )

        self.assertEqual(
            projection["net_adjustment"],
            "-100.000000",
        )

        self.assertEqual(
            projection["effective_consumption"],
            "2300.000000",
        )

    def test_t006_negative_effective_rejected(self):

        (
            ledger,
            original,
            *rest,
        ) = self.corrected_ledger()

        candidate = create_adjustment(
            original,
            "ledger-negative-test-001",
            3,
            TEST_TIME,
            "-2300.000001",
            "administrative",
            "Synthetic excessive adjustment",
            AUTHORITY,
        )

        before = copy.deepcopy(
            ledger.events
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E022",
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

    def test_t006_unauthorized_adjustment(self):

        ledger, original = self.new_ledger()

        candidate = create_adjustment(
            original,
            "ledger-unauthorized-test",
            2,
            TEST_TIME,
            "-100.000000",
            "administrative",
            "Unauthorized test",
            "agent://unauthorized",
        )

        before = copy.deepcopy(
            ledger.events
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E023",
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

    def test_t006_unsupported_positive_adjustment(self):

        ledger, original = self.new_ledger()

        candidate = create_adjustment(
            original,
            "ledger-positive-test",
            2,
            TEST_TIME,
            "100.000000",
            "administrative",
            "Unsupported positive adjustment",
            AUTHORITY,
        )

        before = copy.deepcopy(
            ledger.events
        )

        self.assertRejected(
            ledger.admit,
            candidate,
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

    def test_t006_reused_correction_receipt(self):

        (
            ledger,
            original,
            correction,
            receipt,
            audit,
            adjustment,
        ) = self.corrected_ledger()

        candidate = create_adjustment(
            original,
            "ledger-repeated-correction",
            3,
            TEST_TIME,
            "-100.000000",
            "observation_correction",
            "Repeated correction receipt",
            AUTHORITY,
            receipt,
            audit,
        )

        before = copy.deepcopy(
            ledger.events
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E025",
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

    def test_t006_adjustment_targeting_adjustment(self):

        (
            ledger,
            original,
            correction,
            receipt,
            audit,
            adjustment,
        ) = self.corrected_ledger()

        candidate = create_adjustment(
            adjustment,
            "ledger-invalid-target",
            3,
            TEST_TIME,
            "-10.000000",
            "administrative",
            "Invalid adjustment target",
            AUTHORITY,
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E019",
        )

    def test_t006_full_reversal(self):

        (
            ledger,
            original,
            *rest,
        ) = self.corrected_ledger()

        reversal = create_adjustment(
            original,
            "ledger-reversal-test",
            3,
            TEST_TIME,
            "-2300.000000",
            "reversal",
            "Full reversal",
            AUTHORITY,
        )

        self.assertEqual(
            ledger.admit(reversal),
            "admitted",
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertEqual(
            projection["effective_consumption"],
            "0.000000",
        )

        self.assertEqual(
            projection["gross_consumption"],
            "2400.000000",
        )

        self.assertEqual(
            projection["original_entry_count"],
            1,
        )

        self.assertEqual(
            projection["adjustment_count"],
            2,
        )

    def test_t006_partial_reversal_rejected(self):

        ledger, original = self.new_ledger()

        candidate = create_adjustment(
            original,
            "ledger-partial-reversal",
            2,
            TEST_TIME,
            "-100.000000",
            "reversal",
            "Invalid partial reversal",
            AUTHORITY,
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E032",
        )

    def test_t006_second_correction_delta(self):

        (
            ledger,
            original,
            correction,
            receipt,
            audit,
            adjustment,
        ) = self.corrected_ledger()

        second = deep_merge(
            correction,
            {
                "event_id":
                    "evt-001-correction-002",
                "timestamp":
                    "2026-12-03T00:13:00Z",
                "supersedes_event_id":
                    correction["event_id"],
                "related_event_ids": [
                    correction["event_id"]
                ],
                "correction_reason":
                    "Second synthetic correction",
                "metrics": {
                    "input_tokens": {
                        "value": 950
                    }
                },
            },
        )

        ledger.register_observation(
            second
        )

        second_receipt = generate_receipt(
            second,
            self.profile,
            "receipt-second-correction",
            "2026-12-03T00:13:01Z",
            ledger.observations,
        )

        self.assertEqual(
            second_receipt["result"],
            "2350.000000",
        )

        ledger.register_receipt(
            second_receipt
        )

        second_audit = ledger.verify(
            second_receipt["receipt_id"],
            "audit-second-correction",
        )

        candidate = create_adjustment(
            original,
            "ledger-second-correction",
            3,
            "2026-12-03T00:13:03Z",
            "50.000000",
            "observation_correction",
            "Second correction",
            AUTHORITY,
            second_receipt,
            second_audit,
        )

        self.assertEqual(
            ledger.admit(candidate),
            "admitted",
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertEqual(
            projection["effective_consumption"],
            "2350.000000",
        )


# ============================================================
# 11. T-007: Duplicate Prevention
# ============================================================

class TestDuplicatePrevention(RRAPTestCase):

    def test_t007_identical_ledger_replay(self):

        ledger, original = self.new_ledger()

        before = copy.deepcopy(
            ledger.events
        )

        self.assertEqual(
            ledger.admit(original),
            "idempotent_replay",
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

    def test_t007_ledger_identity_conflict(self):

        ledger, original = self.new_ledger()

        candidate = deep_merge(
            original,
            {
                "recorded_at": TEST_TIME
            },
        )

        candidate["ledger_event_hash"] = (
            hash_without_field(
                candidate,
                "ledger_event_hash",
            )
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E004",
        )

    def test_t007_duplicate_consumption(self):

        ledger, original = self.new_ledger()

        candidate = deep_merge(
            original,
            {
                "ledger_event_id":
                    "ledger-duplicate-test",
                "sequence": 2,
                "recorded_at": TEST_TIME,
            },
        )

        candidate["ledger_event_hash"] = (
            hash_without_field(
                candidate,
                "ledger_event_hash",
            )
        )

        before = copy.deepcopy(
            ledger.events
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E016",
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

    def test_t007_alternative_receipt_duplicate(self):

        ledger, original = self.new_ledger()

        candidate = self.create_candidate(
            ledger,
            self.basic,
            original,
            suffix="alternative-receipt",
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E016",
        )

    def test_t007_semantic_resource_overlap(self):

        ledger, original = self.new_ledger()

        observation = deep_merge(
            self.basic,
            {
                "event_id":
                    "evt-semantic-duplicate",
                "timestamp":
                    "2026-12-03T00:05:00Z",
            },
        )

        candidate = self.create_candidate(
            ledger,
            observation,
            original,
            suffix="semantic-duplicate",
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E017",
        )

    def test_t007_parent_child_overlap(self):

        child = deep_merge(
            self.basic,
            {
                "execution": {
                    "parent_execution_id":
                        "exec-parent-test"
                }
            },
        )

        ledger, original = self.new_ledger(
            observation=child
        )

        parent = deep_merge(
            self.basic,
            {
                "event_id":
                    "evt-parent-test",
                "execution": {
                    "execution_id":
                        "exec-parent-test",
                    "parent_execution_id": None,
                    "scope": "agent_task",
                },
                "boundary": {
                    "boundary_id":
                        "boundary-parent-test",
                    "coverage": "inclusive",
                    "description":
                        "Parent including child resources",
                },
            },
        )

        candidate = self.create_candidate(
            ledger,
            parent,
            original,
            suffix="parent-overlap",
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E017",
        )

    def test_t007_unknown_independence_held(self):

        ledger, original = self.new_ledger()

        candidate = self.create_candidate(
            ledger,
            self.agent,
            original,
            suffix="unknown-independence",
        )

        before = copy.deepcopy(
            ledger.events
        )

        error = self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E018",
        )

        # The Python engine raises an exception.
        # The application maps this code to HELD.

        self.assertEqual(
            error.code,
            "RPL-E018",
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

    def test_t007_independent_consumption(self):

        ledger, original = self.new_ledger()

        candidate = self.create_candidate(
            ledger,
            self.agent,
            original,
            suffix="independent",
        )

        ledger.set_boundary_evidence(
            self.basic,
            self.agent,
            original["accounting_basis_hash"],
            "disjoint",
        )

        self.assertEqual(
            ledger.admit(candidate),
            "admitted",
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertEqual(
            projection["effective_consumption"],
            "4950.000000",
        )

    def test_t007_reversal_does_not_erase_identity(self):

        ledger, original = self.new_ledger()

        reversal = create_adjustment(
            original,
            "ledger-reversal-duplicate-test",
            2,
            TEST_TIME,
            "-2400.000000",
            "reversal",
            "Full reversal",
            AUTHORITY,
        )

        ledger.admit(reversal)

        candidate = deep_merge(
            original,
            {
                "ledger_event_id":
                    "ledger-readmission-test",
                "sequence": 3,
                "recorded_at": TEST_TIME,
            },
        )

        candidate["ledger_event_hash"] = (
            hash_without_field(
                candidate,
                "ledger_event_hash",
            )
        )

        before = copy.deepcopy(
            ledger.events
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E016",
        )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertEqual(
            projection["effective_consumption"],
            "0.000000",
        )


# ============================================================
# 12. T-008: Audit and Tamper Detection
# ============================================================

class TestAuditIntegrity(RRAPTestCase):

    def test_t008_stored_receipt_verified(self):

        audit = audit_receipt(
            self.receipt,
            self.basic,
            self.profile,
        )

        self.assertEqual(
            audit["outcome"],
            "verified",
            audit["errors"],
        )

        self.assertTrue(
            all(
                value == "pass"

                for value in audit[
                    "checks"
                ].values()
            )
        )

    def test_t008_result_tampering(self):

        receipt = deep_merge(
            self.receipt,
            {
                "result": "3000.000000"
            },
        )

        audit = audit_receipt(
            receipt,
            self.basic,
            self.profile,
        )

        self.assertEqual(
            audit["outcome"],
            "rejected",
        )

        self.assertEqual(
            audit["checks"]["receipt_hash"],
            "fail",
        )

    def test_t008_rehashed_result_tampering(self):

        receipt = deep_merge(
            self.receipt,
            {
                "result": "3000.000000"
            },
        )

        receipt["receipt_hash"] = (
            hash_without_field(
                receipt,
                "receipt_hash",
            )
        )

        audit = audit_receipt(
            receipt,
            self.basic,
            self.profile,
        )

        self.assertEqual(
            audit["checks"]["receipt_hash"],
            "pass",
        )

        self.assertEqual(
            audit["checks"][
                "calculation_reproduction"
            ],
            "fail",
        )

        self.assertEqual(
            audit["outcome"],
            "rejected",
        )

    def test_t008_rehashed_input_substitution(self):

        receipt = deep_merge(
            self.receipt,
            {
                "input_snapshot": {
                    "inputs": {
                        "input_tokens": {
                            "value": 500
                        }
                    }
                },
                "result": "1900.000000",
            },
        )

        receipt["input_snapshot_hash"] = (
            sha256_hash(
                receipt["input_snapshot"]
            )
        )

        receipt["receipt_hash"] = (
            hash_without_field(
                receipt,
                "receipt_hash",
            )
        )

        audit = audit_receipt(
            receipt,
            self.basic,
            self.profile,
        )

        self.assertEqual(
            audit["checks"][
                "input_snapshot_hash"
            ],
            "pass",
        )

        self.assertEqual(
            audit["checks"]["receipt_hash"],
            "pass",
        )

        self.assertEqual(
            audit["checks"][
                "observation_binding"
            ],
            "fail",
        )

        self.assertEqual(
            audit["checks"][
                "calculation_reproduction"
            ],
            "fail",
        )

        self.assertEqual(
            audit["outcome"],
            "rejected",
        )

    def test_t008_observation_tampering(self):

        observation = deep_merge(
            self.basic,
            {
                "metrics": {
                    "input_tokens": {
                        "value": 1500
                    }
                }
            },
        )

        audit = audit_receipt(
            self.receipt,
            observation,
            self.profile,
        )

        self.assertEqual(
            audit["outcome"],
            "rejected",
        )

        self.assertEqual(
            audit["checks"][
                "observation_hash"
            ],
            "fail",
        )

    def test_t008_missing_observation(self):

        audit = audit_receipt(
            self.receipt,
            None,
            self.profile,
        )

        self.assertEqual(
            audit["outcome"],
            "unavailable",
        )

    def test_t008_authenticity_not_claimed(self):

        audit = audit_receipt(
            self.receipt,
            self.basic,
            self.profile,
        )

        self.assertEqual(
            audit["authenticity"],
            "not_verified",
        )

    def test_t008_forged_audit_claim_not_sufficient(self):

        ledger = Ledger(
            LEDGER_ID,
            self.registry,
        )

        ledger.register_observation(
            self.basic
        )

        receipt = generate_receipt(
            self.basic,
            self.profile,
            "receipt-forged-audit-test",
            TEST_TIME,
        )

        receipt["result"] = "3000.000000"

        receipt["receipt_hash"] = (
            hash_without_field(
                receipt,
                "receipt_hash",
            )
        )

        ledger.register_receipt(
            receipt
        )

        # Simulate a fabricated audit claim in an
        # isolated test environment.
        # Admission must still perform recalculation.

        forged_audit = {
            "audit_id": "audit-forged-test",
            "receipt_id": receipt["receipt_id"],
            "receipt_hash": receipt["receipt_hash"],
            "outcome": "verified",
        }

        ledger.audits[
            forged_audit["audit_id"]
        ] = forged_audit

        basis = create_accounting_basis(
            receipt,
            SCOPE_ID,
        )

        candidate = create_consumption(
            LEDGER_ID,
            "ledger-forged-audit-test",
            1,
            TEST_TIME,
            basis,
            self.basic,
            receipt,
            forged_audit,
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E009",
        )

        self.assertEqual(
            ledger.head(),
            0,
        )

    def test_t008_receipt_identity_conflict(self):

        ledger, original = self.new_ledger()

        receipt = copy.deepcopy(
            ledger.receipts[
                original["receipt_id"]
            ]
        )

        receipt["created_at"] = TEST_TIME

        receipt["receipt_hash"] = (
            hash_without_field(
                receipt,
                "receipt_hash",
            )
        )

        self.assertRejected(
            ledger.register_receipt,
            receipt,
            expected_code="RPA-E004",
        )


# ============================================================
# 13. T-009: Invalid Observation Fixtures
# ============================================================

class TestInvalidObservations(RRAPTestCase):

    def test_t009_all_invalid_observation_cases(self):

        fixture = load_json(
            "examples/invalid-event.json"
        )

        for case in fixture["cases"]:

            with self.subTest(
                case_id=case["case_id"]
            ):

                records = {}

                for context in case.get(
                    "context_records",
                    [],
                ):

                    event = materialize_observation(
                        context
                    )

                    register_observation(
                        records,
                        event,
                    )

                candidate = materialize_observation(
                    case
                )

                before = copy.deepcopy(
                    records
                )

                error = self.assertRejected(
                    validate_observation,
                    candidate,
                    records,
                    case.get(
                        "trusted_test_context"
                    ),
                )

                self.assertIn(
                    error.layer,
                    (
                        "schema",
                        "semantic",
                    ),
                )

                self.assertCanonicalEqual(
                    before,
                    records,
                )

    def test_t009_invalid_raw_json(self):

        fixture = load_json(
            "examples/invalid-event.json"
        )

        for case in fixture["raw_json_cases"]:

            with self.subTest(
                case_id=case["case_id"]
            ):

                error = self.assertRejected(
                    strict_loads,
                    case["raw_json"],
                )

                self.assertEqual(
                    error.layer,
                    "json_parser",
                )

    def test_t009_invalid_observation_cannot_calculate(self):

        event = deep_merge(
            self.basic,
            {
                "metrics": {
                    "input_tokens": {
                        "value": -100
                    }
                }
            },
        )

        self.assertRejected(
            calculate,
            event,
            self.profile,
        )

    def test_t009_positive_controls(self):

        fixture = load_json(
            "examples/invalid-event.json"
        )

        for case in fixture["positive_controls"]:

            with self.subTest(
                case_id=case["case_id"]
            ):

                event = materialize_observation(
                    case
                )

                expected = case["expected"]

                profile = self.registry.resolve(
                    expected["profile_id"],
                    expected["profile_version"],
                )

                self.assertTrue(
                    validate_observation(event)
                )

                result = calculate(
                    event,
                    profile,
                )

                self.assertEqual(
                    result["status"],
                    expected["calculation_status"],
                )

                self.assertEqual(
                    result["result"],
                    expected["result"],
                )


# ============================================================
# 14. T-010: Accounting Basis Isolation
# ============================================================

class TestAccountingBasisIsolation(RRAPTestCase):

    def test_t010_profile_versions_have_distinct_bases(self):

        revised = self.registry.resolve(
            "RP-E-001",
            "1.1.0",
        )

        first = generate_receipt(
            self.basic,
            self.profile,
            "receipt-basis-old",
            TEST_TIME,
        )

        second = generate_receipt(
            self.basic,
            revised,
            "receipt-basis-new",
            TEST_TIME,
        )

        first_basis = create_accounting_basis(
            first,
            SCOPE_ID,
        )

        second_basis = create_accounting_basis(
            second,
            SCOPE_ID,
        )

        self.assertNotEqual(
            sha256_hash(first_basis),
            sha256_hash(second_basis),
        )

        self.assertEqual(
            first["observation_hash"],
            second["observation_hash"],
        )

        self.assertEqual(
            first["input_snapshot_hash"],
            second["input_snapshot_hash"],
        )

    def test_t010_wrong_basis_rejected(self):

        ledger, original = self.new_ledger(
            allow_test_profiles=True
        )

        revised = self.registry.resolve(
            "RP-E-001",
            "1.1.0",
        )

        receipt = generate_receipt(
            self.basic,
            revised,
            "receipt-wrong-basis",
            TEST_TIME,
        )

        ledger.register_receipt(
            receipt
        )

        audit = ledger.verify(
            receipt["receipt_id"],
            "audit-wrong-basis",
        )

        self.assertEqual(
            audit["outcome"],
            "verified",
        )

        candidate = create_consumption(
            ledger.ledger_id,
            "ledger-wrong-basis",
            2,
            TEST_TIME,
            original["accounting_basis"],
            self.basic,
            receipt,
            audit,
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E013",
        )

    def test_t010_separate_version_projections(self):

        ledger, original = self.new_ledger(
            allow_test_profiles=True
        )

        revised = self.registry.resolve(
            "RP-E-001",
            "1.1.0",
        )

        receipt = generate_receipt(
            self.basic,
            revised,
            "receipt-isolated-version",
            TEST_TIME,
        )

        ledger.register_receipt(
            receipt
        )

        audit = ledger.verify(
            receipt["receipt_id"],
            "audit-isolated-version",
        )

        basis = create_accounting_basis(
            receipt,
            SCOPE_ID,
        )

        candidate = create_consumption(
            ledger.ledger_id,
            "ledger-isolated-version",
            2,
            TEST_TIME,
            basis,
            self.basic,
            receipt,
            audit,
        )

        self.assertEqual(
            ledger.admit(candidate),
            "admitted",
        )

        old_projection = ledger.project(
            original["accounting_basis_hash"]
        )

        new_projection = ledger.project(
            candidate["accounting_basis_hash"]
        )

        self.assertEqual(
            old_projection["effective_consumption"],
            "2400.000000",
        )

        self.assertEqual(
            new_projection["effective_consumption"],
            "2800.000000",
        )

        self.assertNotEqual(
            old_projection["accounting_basis_hash"],
            new_projection["accounting_basis_hash"],
        )

    def test_t010_test_profile_standard_admission_rejected(self):

        ledger = Ledger(
            LEDGER_ID,
            self.registry,
        )

        ledger.register_observation(
            self.basic
        )

        profile = self.registry.resolve(
            "RP-E-001",
            "1.1.0",
        )

        receipt = generate_receipt(
            self.basic,
            profile,
            "receipt-test-only",
            TEST_TIME,
        )

        ledger.register_receipt(
            receipt
        )

        audit = ledger.verify(
            receipt["receipt_id"],
            "audit-test-only",
        )

        basis = create_accounting_basis(
            receipt,
            SCOPE_ID,
        )

        candidate = create_consumption(
            LEDGER_ID,
            "ledger-test-only",
            1,
            TEST_TIME,
            basis,
            self.basic,
            receipt,
            audit,
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E012",
        )

    def test_t010_rp_i_not_additive(self):

        profile = self.registry.default(
            "RP-I"
        )

        receipt = generate_receipt(
            self.agent,
            profile,
            "receipt-rp-i-test",
            TEST_TIME,
        )

        self.assertEqual(
            receipt["aggregation_policy"],
            "non_additive",
        )

        self.assertRejected(
            create_accounting_basis,
            receipt,
            SCOPE_ID,
            expected_code="RPL-E011",
        )

    def test_t010_rp_j_physical_unit_preserved(self):

        profile = self.registry.default(
            "RP-J"
        )

        receipt = generate_receipt(
            self.agent,
            profile,
            "receipt-energy-test",
            TEST_TIME,
        )

        basis = create_accounting_basis(
            receipt,
            SCOPE_ID,
        )

        self.assertEqual(
            basis["indicator"],
            "RP-J",
        )

        self.assertEqual(
            basis["output_unit"],
            "J",
        )

        self.assertEqual(
            basis["resource_semantics"][
                "measurement_scope"
            ],
            "partial",
        )


# ============================================================
# 15. T-011: Arithmetic Safety
# ============================================================

class TestArithmeticSafety(RRAPTestCase):

    def test_t011_division_by_zero(self):

        expression = {
            "op": "divide",
            "args": [
                {
                    "constant": "1"
                },
                {
                    "constant": "0"
                },
            ],
        }

        with localcontext(
            decimal_context()
        ):

            with self.assertRaises(
                DivisionByZero
            ):

                evaluate_expression(
                    expression,
                    {},
                    {},
                )

    def test_t011_left_to_right_evaluation(self):

        expression = {
            "op": "add",
            "args": [
                {
                    "constant": "1"
                },
                {
                    "constant": "2"
                },
                {
                    "constant": "3"
                },
            ],
        }

        with localcontext(
            decimal_context()
        ):

            result = evaluate_expression(
                expression,
                {},
                {},
            )

        self.assertEqual(
            result,
            Decimal("6"),
        )

    def test_t011_decimal_arithmetic(self):

        expression = {
            "op": "add",
            "args": [
                {
                    "constant": "0.1"
                },
                {
                    "constant": "0.2"
                },
            ],
        }

        with localcontext(
            decimal_context()
        ):

            result = evaluate_expression(
                expression,
                {},
                {},
            )

        self.assertEqual(
            result,
            Decimal("0.3"),
        )

    def test_t011_unbounded_expression_rejected(self):

        profile = copy.deepcopy(
            self.profile
        )

        expression = profile[
            "expression"
        ]

        for _ in range(33):

            expression = {
                "op": "add",
                "args": [
                    expression,
                    {
                        "constant": "0"
                    },
                ],
            }

        profile["expression"] = expression

        self.assertRejected(
            validate_profile,
            profile,
        )


# ============================================================
# 16. T-012: Historical Ledger Reconstruction
# ============================================================

class TestHistoricalProjection(RRAPTestCase):

    def test_t012_original_projection(self):

        (
            ledger,
            original,
            *rest,
        ) = self.corrected_ledger()

        projection = ledger.project(
            original["accounting_basis_hash"],
            1,
        )

        self.assertEqual(
            projection["source_sequence"],
            1,
        )

        self.assertEqual(
            projection["effective_consumption"],
            "2400.000000",
        )

        self.assertEqual(
            projection["adjustment_count"],
            0,
        )

    def test_t012_corrected_projection(self):

        (
            ledger,
            original,
            *rest,
        ) = self.corrected_ledger()

        projection = ledger.project(
            original["accounting_basis_hash"],
            2,
        )

        self.assertEqual(
            projection["source_sequence"],
            2,
        )

        self.assertEqual(
            projection["effective_consumption"],
            "2300.000000",
        )

        self.assertEqual(
            projection["adjustment_count"],
            1,
        )

    def test_t012_projection_reproducibility(self):

        (
            ledger,
            original,
            *rest,
        ) = self.corrected_ledger()

        first = ledger.project(
            original["accounting_basis_hash"]
        )

        second = ledger.project(
            original["accounting_basis_hash"]
        )

        self.assertCanonicalEqual(
            first,
            second,
        )

    def test_t012_empty_prefix_is_not_zero_consumption(self):

        ledger, original = self.new_ledger()

        projection = ledger.project(
            original["accounting_basis_hash"],
            0,
        )

        self.assertIsNone(
            projection
        )

    def test_t012_future_sequence_rejected(self):

        ledger, original = self.new_ledger()

        self.assertRejected(
            ledger.project,
            original["accounting_basis_hash"],
            2,
            expected_code="RPL-E029",
        )

    def test_t012_sequence_gap_rejected(self):

        ledger, original = self.new_ledger()

        candidate = deep_merge(
            original,
            {
                "ledger_event_id":
                    "ledger-gap-test",
                "sequence": 3,
            },
        )

        candidate["ledger_event_hash"] = (
            hash_without_field(
                candidate,
                "ledger_event_hash",
            )
        )

        self.assertRejected(
            ledger.admit,
            candidate,
            expected_code="RPL-E005",
        )

    def test_t012_modified_history_detected(self):

        ledger, original = self.new_ledger()

        # Deliberate corruption of isolated in-memory
        # history to verify projection hash checking.

        ledger.events[0]["amount"] = (
            "3000.000000"
        )

        self.assertRejected(
            ledger.project,
            original["accounting_basis_hash"],
            expected_code="RPL-E030",
        )

    def test_t012_projection_does_not_mutate_history(self):

        (
            ledger,
            original,
            *rest,
        ) = self.corrected_ledger()

        before = copy.deepcopy(
            ledger.events
        )

        for sequence in (0, 1, 2):

            ledger.project(
                original["accounting_basis_hash"],
                sequence,
            )

        self.assertLedgerUnchanged(
            ledger,
            before,
        )


# ============================================================
# 17. Existing Reference Fixture Integration
#
# Exercise the fixture runner without duplicating its
# implementation. Individual tests above provide additional
# independent assertions.
# ============================================================

class TestReferenceFixtureIntegration(
    RRAPTestCase
):

    def test_integration_calculation_receipt(self):

        suite = ReferenceSuite()

        suite.test_calculation_receipt()

    def test_integration_formula_version_change(self):

        suite = ReferenceSuite()

        suite.test_version_change()

    def test_integration_ledger_adjustment(self):

        suite = ReferenceSuite()

        suite.test_ledger_adjustment()

    def test_integration_duplicate_event(self):

        suite = ReferenceSuite()

        suite.test_duplicate_event()

    def test_integration_tampered_receipt(self):

        suite = ReferenceSuite()

        suite.test_tampered_receipt()

    def test_integration_invalid_event(self):

        suite = ReferenceSuite()

        suite.test_invalid_event()


# ============================================================
# 18. Repository Fixture Immutability
# ============================================================

class TestFixtureImmutability(RRAPTestCase):

    def test_original_observation_file_unchanged(self):

        before = sha256_hash(
            load_json(
                "examples/basic-event.json"
            )
        )

        calculate(
            self.basic,
            self.profile,
        )

        generate_receipt(
            self.basic,
            self.profile,
            "receipt-immutability-test",
            TEST_TIME,
        )

        after = sha256_hash(
            load_json(
                "examples/basic-event.json"
            )
        )

        self.assertEqual(
            before,
            after,
        )

    def test_registry_file_unchanged(self):

        before = sha256_hash(
            load_json(
                "registry/formula-profiles.json"
            )
        )

        self.registry.resolve(
            "RP-E-001",
            "1.1.0",
        )

        after = sha256_hash(
            load_json(
                "registry/formula-profiles.json"
            )
        )

        self.assertEqual(
            before,
            after,
        )


# ============================================================
# 19. Main Entry Point
# ============================================================

if __name__ == "__main__":

    unittest.main(
        verbosity=2
    )
