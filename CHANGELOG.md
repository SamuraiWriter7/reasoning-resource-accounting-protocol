# Changelog

All notable changes to the Reasoning Resource Accounting Protocol
(RRAP) will be documented in this file.

This project follows the principles of Keep a Changelog
and Semantic Versioning.

## [Unreleased]

### Planned

- Resource quotation protocol (RP-Q).
- Reasoning budget protocol (RP-B).
- Actual resource accounting extension (RP-A).
- Reasoning resource savings protocol (RP-S).
- Cross-platform resource calibration.
- Extended PostgreSQL integration tests.
- Concurrent ledger admission tests.
- Trusted verification and authorization extensions.
- Integration with external knowledge circulation protocols.

## [0.1.0] - 2026-12-03

### Overview

Initial release of the Reasoning Resource Accounting Protocol
(RRAP).

RRAP introduces a model-independent framework for observable,
deterministic, reproducible and auditable reasoning resource
accounting.

The initial release focuses on resource observation, formula
evaluation, calculation verification, append-only accounting
and historical reconstruction.

RRAP does not establish a universal unit of intelligence,
a monetary pricing system or a measure of reasoning quality.

### Added

#### Core Protocol

- RRAP v0.1 normative specification.
- Four independent subprotocols:
  - RP-LOG: Resource observation.
  - RP-FORMULA: Deterministic resource calculation.
  - RP-AUDIT: Calculation verification.
  - RP-LEDGER: Append-only resource accounting.

#### Fundamental Principles

- P-001: Observable.
- P-002: Model Independent.
- P-003: Deterministic.
- P-004: Reproducible.
- P-005: Versioned.
- P-006: Append Only.
- P-007: Auditable.
- P-008: Unit Separation.

#### RP-LOG — Resource Observation

- Seven mandatory resource observation fields:
  - Input tokens.
  - Visible output tokens.
  - Reasoning tokens.
  - Latency.
  - Tool calls.
  - Accelerator seconds.
  - Energy in joules.

- Four measurement states:
  - Measured.
  - Provider reported.
  - Estimated.
  - Unknown.

- Explicit separation of unknown values and known zero values.
- Measurement provenance and estimation metadata.
- Resource observation boundaries.
- Execution hierarchy and parent-child relationships.
- Execution outcome tracking.
- Append-only observation corrections.
- Correction lineage validation.
- Execution hierarchy cycle detection.

#### RP-FORMULA — Resource Calculation

- Immutable versioned formula profiles.
- Explicit formula identity and historical resolution.
- Deterministic expression evaluation.
- Restricted expression tree representation.
- Decimal arithmetic with 34-digit precision.
- ROUND_HALF_EVEN rounding.
- Six-decimal result serialization.
- Strict missing-value handling.
- Safe arithmetic failure handling.
- Expression complexity limits.
- Explicit calibration metadata.
- Explicit aggregation policies.

#### Resource Indicators

Introduced three independent resource indicators:

| Indicator | Description | Aggregation |
|-----------|-------------|-------------|
| RP-E | Experimental additive resource index | Additive within compatible bases |
| RP-I | Experimental resource activity index | Non-additive |
| RP-J | Supplied physical energy observation in joules | Conditionally additive |

RP-E and RP-I are experimental indicators and are not
physical energy units.

RP-J represents supplied energy observations rather than
independently inferred energy consumption.

#### Formula Registry

Added four immutable reference profiles:

| Profile | Version | Status |
|---------|---------|--------|
| RP-E-001 | 1.0.0 | Active reference |
| RP-I-001 | 1.0.0 | Active reference |
| RP-J-001 | 1.0.0 | Active reference |
| RP-E-001 | 1.1.0 | Test only |

- Historical profile preservation.
- Explicit default profile selection.
- Formula identity conflict detection.
- Test-only profile isolation.
- Historical reproducibility testing.
- Cross-version accounting basis separation.

#### RP-AUDIT — Calculation Verification

- Reproducible calculation receipts.
- RP-NORM-001 input normalization.
- RP-CANON-001 canonical JSON representation.
- SHA-256 integrity verification.
- Independent reconstruction of calculation inputs.
- Independent calculation reproduction.
- Observation-to-receipt binding.
- Measurement completeness verification.
- Calculation metadata verification.
- Historical formula verification.
- Detection of modified calculation results.
- Detection of rehashed input substitutions.
- Detection of modified resource boundaries and provenance.

Four independent hash references are supported:

- Observation hash.
- Input snapshot hash.
- Formula profile hash.
- Calculation receipt hash.

Three audit outcomes are defined:

- Verified.
- Rejected.
- Unavailable.

Integrity verification is explicitly distinguished from
source authenticity.

#### RP-LEDGER — Resource Accounting

- Append-only consumption events.
- Append-only adjustment events.
- Accounting basis identification.
- Compatible resource aggregation.
- Exact fixed-scale accounting arithmetic.
- Independent receipt verification before admission.
- Contiguous ledger sequence validation.
- Observation identity duplicate prevention.
- Correction lineage duplicate prevention.
- Semantic resource overlap detection.
- Resource independence evidence.
- Full reversal handling.
- Exact correction delta validation.
- Nonnegative effective consumption constraints.
- Preservation of original records after reversal.
- Historical accounting reconstruction.

Three ledger admission outcomes are defined:

- Admitted.
- Rejected.
- Held.

Identical record replay is handled separately through
idempotent processing.

Unknown resource independence prevents standard admission.

#### JSON Schemas

Added four JSON Schema Draft 2020-12 definitions:

- `schemas/reasoning-event.schema.json`
- `schemas/formula-profile.schema.json`
- `schemas/calculation-receipt.schema.json`
- `schemas/ledger-event.schema.json`

Structural validation is distinguished from semantic
validation and deployment authorization.

#### Reference Examples

Added ten reference examples and test fixtures:

- `examples/basic-event.json`
- `examples/agent-event.json`
- `examples/unknown-resource.json`
- `examples/failed-event.json`
- `examples/calculation-receipt.json`
- `examples/formula-version-change.json`
- `examples/ledger-adjustment.json`
- `examples/duplicate-event.json`
- `examples/tampered-receipt.json`
- `examples/invalid-event.json`

These examples cover successful execution, failed execution,
unknown resources, historical reproducibility, corrections,
duplicate prevention and invalid record rejection.

All observations are synthetic reference data.

#### PostgreSQL Reference Design

Added a three-layer PostgreSQL reference architecture.

Memory Layer:

- `sql/schema.sql`
- Persistent observation records.
- Immutable formula profile definitions.
- Calculation receipt storage.
- Audit result storage.
- Accounting basis storage.
- Append-only ledger event storage.
- Referential integrity and duplicate constraints.

Projection Layer:

- `sql/views.sql`
- Observation metric expansion.
- Measurement coverage reporting.
- Audit history reporting.
- Effective consumption reconstruction.
- Accounting basis totals.
- Daily accounting movements.
- Execution outcome totals.
- Measurement evidence classification.
- Historical ledger projections.
- Local integrity diagnostics.

Protection Layer:

- `sql/audit-protection.sql`
- Append-only protection triggers.
- Mutation and truncation guards.
- Observation identity protection.
- Formula identity protection.
- Receipt identity protection.
- Ledger admission guards.
- Adjustment authority registry.
- Trusted verifier registry.
- Resource independence evidence registry.
- Transaction-scoped locking reference design.

The PostgreSQL architecture is provided as a reference design
and has not yet completed database execution or concurrency
validation.

#### Python Reference Implementation

Added:

- `scripts/validate.py`

Implemented:

- Strict JSON parsing.
- Duplicate property rejection.
- Non-finite number rejection.
- Unicode scalar validation.
- Canonical JSON serialization.
- SHA-256 hashing.
- JSON Schema validation.
- Observation semantic validation.
- Formula profile registry.
- Decimal expression evaluation.
- Calculation receipt generation.
- Independent receipt auditing.
- In-memory append-only accounting.
- Scaled-integer accounting arithmetic.
- Historical resource projections.
- Reference fixture integration checks.

The reference implementation uses Python standard libraries
and the jsonschema package.

#### Automated Testing

Added:

- `tests/test_accounting.py`

The initial unit test suite contains 112 tests.

Core validation categories include:

| Test ID | Validation category |
|---------|---------------------|
| T-001 | Observation structure |
| T-002 | Deterministic calculation |
| T-003 | Historical formula reproduction |
| T-004 | Unknown and zero separation |
| T-005 | Failed execution accounting |
| T-006 | Append-only adjustments |
| T-007 | Duplicate prevention |
| T-008 | Tampered receipt rejection |
| T-009 | Invalid observation rejection |
| T-010 | Accounting basis isolation |
| T-011 | Arithmetic safety |
| T-012 | Historical ledger reconstruction |

Additional tests cover canonicalization, Unicode handling,
numeric precision, correction lineage, authorization
assumptions and fixture immutability.

#### Continuous Integration

Added:

- `.github/workflows/validate.yml`

Configured GitHub Actions validation for:

- Python 3.11.
- Python 3.12.
- Python 3.13.

The workflow includes:

- Required repository file checks.
- Python syntax validation.
- Strict JSON parsing checks.
- JSON Schema definition validation.
- Reference integration checks.
- Accounting unit tests.
- Tracked file immutability checks.
- Validation summaries.

GitHub Actions validation passed before the initial release.

### Fixed

#### Decimal Canonicalization Test

Corrected the expected result of
`test_decimal_precision_preserved`.

The original test incorrectly expected insignificant
fractional trailing zeros to remain in canonical JSON.

The corrected test verifies both:

- Compliance with RP-CANON-001 canonical representation.
- Exact preservation of the original decimal value.

No changes to the canonicalization algorithm, formula
definitions, historical receipts or reference hashes
were required for this correction.

### Design Decisions

- Resource accounting is separated from knowledge valuation.
- Resource consumption is separated from task success.
- Unknown measurements are never silently converted to zero.
- Experimental indicators are separated from physical units.
- Non-additive indicators are excluded from standard
  additive accounting.
- Formula versions remain independently reproducible.
- Historical records are corrected through appended events.
- Fully reversed records retain their duplicate prevention
  identities.
- Different identifiers do not independently prove resource
  independence.
- Audit consistency does not establish source authenticity.
- Accounting projections remain reconstructible from
  accepted event history.
- Test-only profiles are excluded from standard admission.

### Known Limitations

RRAP v0.1 does not yet provide:

- A universal reasoning resource unit.
- Cross-provider resource equivalence.
- Validated physical calibration for RP-E or RP-I.
- Independent verification of physical measurements.
- Digital signatures or external integrity anchoring.
- Distributed consensus or distributed ledger infrastructure.
- Production-grade authorization infrastructure.
- Automated reasoning budget enforcement.
- Real-time provider telemetry integration.
- Monetary settlement or royalty distribution.
- Complete PostgreSQL execution validation.
- Production concurrency verification.
- Exhaustive validation of every fixture assertion.
- Full protocol conformance certification.

The Python reference implementation is intended for protocol
experimentation and reproducibility testing.

It must not be treated as a production-ready financial or
physical metering system.

### Compatibility

- Protocol version: RRAP v0.1.
- Release version: v0.1.0.
- Canonicalization: RP-CANON-001.
- Normalization: RP-NORM-001.
- Hash algorithm: SHA-256.
- JSON Schema: Draft 2020-12.
- Reference runtime: Python 3.11+.
- Configured CI runtimes: Python 3.11, 3.12 and 3.13.
- Python dependency: jsonschema >= 4.18, < 5.
- SQL reference target: PostgreSQL 15+.

### Future Integration

RRAP is designed to support future interoperability with:

- Reasoning Resource Governance (RRG).
- Reasoning Taxonomy Protocol (RTP).
- Reasoning ZIP (RZIP).
- Reasoning Topology Lab (RTL).
- Sentinel.
- Structural DNA.
- Structural Asset Protocol (SAP).
- Knowledge Transit Passport (KTP).
- GitHub Economic Agent Network (GEAN).
- Reasoning-Circulation-Value Ledger (RCV Ledger).
- Royalty OS.

These integrations are not required for RRAP v0.1.

---

## Release Philosophy

Measure before optimizing.

Observe before calculating.

Verify before accounting.

Preserve history before reconstructing state.

Reasoning resources, knowledge value and usage rights
must remain distinct.

RRAP establishes a shared resource accounting language
without requiring a universal intelligence metric.
