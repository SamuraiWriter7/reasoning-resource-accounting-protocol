# Reasoning Resource Ledger Protocol

## RP-LEDGER v0.1 — Accounting Specification

| Property | Value |
|---|---|
| Specification | RP-LEDGER |
| Parent Protocol | RRAP |
| Version | 0.1 |
| Target Release | v0.1.0 |
| Status | Experimental |
| Category | Reasoning Resource Accounting |
| Dependencies | RRAP Core v0.1, RP-LOG v0.1, RP-FORMULA v0.1, RP-AUDIT v0.1 |
| Input | Verified Calculation Receipt |
| Output | Accounting Event and Resource Projection |
| Accounting Model | Append-only Event Ledger |
| Storage Model | Database Independent |
| Canonicalization | RP-CANON-001 |
| Hash Algorithm | SHA-256 |

---

## 1. Abstract

The Reasoning Resource Ledger Protocol (RP-LEDGER) defines a model-independent framework for recording, correcting, aggregating, and reconstructing verified AI reasoning resource consumption.

RP-LEDGER is the accounting layer of the Reasoning Resource Accounting Protocol (RRAP).

The protocol establishes procedures for:

- Accounting admission
- Accounting basis identification
- Resource consumption recording
- Duplicate accounting prevention
- Resource overlap evaluation
- Append-only adjustments
- Historical accounting preservation
- Resource balance reconstruction
- Measurement-state preservation
- Accounting boundary verification

RP-LEDGER does not establish monetary prices, financial settlement, knowledge value, ownership rights, or resource purchasing mechanisms.

Its purpose is to preserve accountable resource consumption.

---

## 2. Normative Terminology

- MUST: Mandatory requirement.
- MUST NOT: Mandatory prohibition.
- SHOULD: Recommended behavior.
- SHOULD NOT: Discouraged behavior.
- MAY: Optional behavior.

Implementations claiming RP-LEDGER v0.1 conformance MUST satisfy all applicable requirements of:

- RRAP Core v0.1
- RP-LOG v0.1
- RP-FORMULA v0.1
- RP-AUDIT v0.1
- This specification

---

## 3. Design Objectives

RP-LEDGER establishes the following objectives:

1. Verified resource accounting.
2. Explicit accounting boundaries.
3. Compatible resource aggregation.
4. Duplicate consumption prevention.
5. Historical record preservation.
6. Append-only correction.
7. Deterministic balance reconstruction.
8. Measurement-state transparency.
9. Accounting unit separation.
10. Database-independent representation.
11. Historical formula preservation.
12. Separation of resource consumption and economic value.

---

## 4. Position within RRAP

```text
RP-LOG
   |
   v
Observation Event
   |
   v
RP-FORMULA
   |
   v
Calculation Result
   |
   v
RP-AUDIT
   |
   v
Verified Calculation Receipt
   |
   v
RP-LEDGER
   |
   +-- Accounting Admission
   +-- Accounting Basis Validation
   +-- Duplicate Detection
   +-- Resource Overlap Evaluation
   +-- Consumption Recording
   +-- Adjustment Recording
   +-- Projection Reconstruction
   |
   v
Resource Accounting Summary
```

RP-LEDGER MUST NOT modify original observation records.

RP-LEDGER MUST NOT modify accepted formula profiles.

RP-LEDGER MUST NOT modify accepted calculation receipts.

Corrections MUST be represented through new accounting events.

---

## 5. Accounting Principles

### LEDGER-P001 — Verification First

A resource calculation MUST pass the applicable audit requirements before admission to the standard additive ledger.

### LEDGER-P002 — Append Only

Accepted accounting events MUST NOT be overwritten or deleted during normal accounting operations.

### LEDGER-P003 — Unit Separation

Different indicators, units, and incompatible formula profiles MUST remain separate.

### LEDGER-P004 — Duplicate Prevention

The same underlying resource consumption MUST NOT be counted more than once within the same accounting projection.

### LEDGER-P005 — Boundary Awareness

Accounting operations MUST preserve the resource boundaries associated with their original observations.

### LEDGER-P006 — Historical Preservation

Historical observations, receipts, formula profiles, and accounting events MUST remain interpretable.

### LEDGER-P007 — Explicit Correction

Accounting corrections MUST be represented through new adjustment events.

### LEDGER-P008 — Reconstructability

Derived resource balances MUST be reconstructable from accepted accounting events.

### LEDGER-P009 — Measurement Transparency

Measured, provider-reported, estimated, and unknown observations MUST remain distinguishable.

### LEDGER-P010 — Value Separation

Resource consumption MUST NOT automatically establish knowledge value, monetary value, or usage rights.

---

## 6. Accounting Model

RP-LEDGER adopts an event-sourcing accounting model.

```text
Immutable Records
        |
        +-- Consumption Event
        +-- Adjustment Event
        |
        v
Deterministic Projection
        |
        v
Resource Balance
```

The accepted accounting events constitute the authoritative accounting history.

Resource summaries are derived projections.

A stored summary MUST NOT become the sole source of accounting truth.

---

## 7. Accounting Domains

RP-LEDGER recognizes the following distinct domains.

| Domain | Meaning | v0.1 Support |
|---|---|---|
| Resource Consumption | Observed or calculated resource expenditure | Core |
| Resource Activity | Analytical reasoning activity indicators | Reference |
| Resource Budget | Authorized future expenditure | Future |
| Resource Saving | Comparative resource reduction | Future |
| Knowledge Value | Value of knowledge assets | External |
| Monetary Value | Financial valuation | External |
| Usage Rights | Access and reuse permissions | External |

RP-LEDGER v0.1 primarily supports additive resource consumption accounting.

Non-additive activity indicators MAY be retained outside the standard additive ledger.

---

## 8. Accounting Eligibility

A calculation receipt becomes eligible for accounting consideration when:

```text
Audit Outcome       = verified
Calculation Status  = complete
Aggregation Policy  = additive
```

These conditions are necessary but not sufficient.

The accounting layer MUST additionally verify:

- Observation identity
- Receipt identity
- Formula profile identity
- Accounting basis
- Output unit
- Resource attribution
- Observation boundaries
- Duplicate consumption
- Overlapping resource scopes
- Correction eligibility

An externally supplied verification label alone MUST NOT authorize accounting admission.

Verification evidence MUST originate from a trusted local verifier or an explicitly authorized verification mechanism.

---

## 9. Indicator Eligibility

| Indicator | Aggregation Policy | Standard Ledger |
|---|---|---|
| RP-E | additive | Eligible |
| RP-I | non_additive | Not eligible |
| RP-J | additive | Conditionally eligible |
| RP-S | Reserved | Not supported |
| RP-Q | Reserved | Not supported |
| RP-B | Reserved | Not supported |
| RP-A | Reserved | Not supported |

RP-E eligibility depends on compatible calculation and observation semantics.

RP-J eligibility additionally depends on compatible energy attribution boundaries.

RP-I MUST NOT be summed as an additive resource balance.

---

## 10. Accounting Admission States

An accounting admission decision MUST use one of the following states.

| State | Meaning |
|---|---|
| admitted | All mandatory accounting requirements passed |
| rejected | At least one mandatory accounting requirement failed |
| held | Required accounting information is unavailable |

A held accounting attempt MUST NOT affect an accepted resource balance.

Rejected and held attempts MAY be preserved in separate diagnostic records.

They MUST NOT be represented as accepted accounting events.

---

## 11. Accounting Basis

An Accounting Basis defines the conditions under which resource amounts MAY be aggregated.

An accounting basis is not merely an output unit.

It represents a complete accounting compatibility contract.

```text
Accounting Basis
 |
 +-- Ledger Identity
 +-- Accounting Scope
 +-- Indicator
 +-- Output Unit
 +-- Formula Profile Identity
 +-- Formula Profile Version
 +-- Formula Profile Hash
 +-- Calibration Scope
 +-- Resource Semantics
 +-- Attribution Compatibility
```

Accounting entries MUST identify their accounting basis.

---

## 12. Accounting Basis Structure

An accounting basis MUST contain:

| Field | Type |
|---|---|
| accounting_scope_id | string |
| indicator | string |
| output_unit | string |
| profile_id | string |
| profile_version | string |
| profile_hash | string |
| calibration_scope_id | string |
| resource_semantics | object |

Example:

```json
{
  "accounting_scope_id": "scope-project-001",
  "indicator": "RP-E",
  "output_unit": "RP-E",
  "profile_id": "RP-E-001",
  "profile_version": "1.0.0",
  "profile_hash": "sha256:<profile-digest>",
  "calibration_scope_id": "experimental-reference",
  "resource_semantics": {
    "tokenizer_id": "example-tokenizer",
    "token_definition_id": "example-token-definition-v1",
    "token_overlap": "disjoint",
    "tool_call_scope": "direct_only"
  }
}
```

The hash value is a notation placeholder.

This example is explanatory and is not an executable fixture.

---

## 13. Accounting Basis Identity

The accounting basis identifier MUST be derived from the canonical accounting basis object.

```math
H_B=SHA256(C(B))
```

Where:

- `B` is the complete accounting basis.
- `C(B)` is its RP-CANON-001 representation.
- `H_B` is the accounting basis hash.

The serialized accounting basis identifier MUST use:

```text
sha256:<64-lowercase-hexadecimal-characters>
```

Accounting entries with different accounting basis hashes MUST remain in separate standard projections.

An accounting basis hash establishes content identity.

It does not independently prove that the basis is scientifically valid or empirically calibrated.

---

## 14. Resource Semantics

Resource semantics MUST be derived from the verified receipt and its referenced observation.

An implementation MUST NOT accept arbitrary accounting semantics that contradict the original observation.

### 14.1 RP-E Semantics

The initial RP-E accounting basis MUST preserve:

- tokenizer_id
- token_definition_id
- token_overlap
- tool_call_scope

Known token definitions and tool counting boundaries MUST be compatible.

Unknown or unresolved semantics affecting aggregation MUST prevent standard accounting admission.

### 14.2 RP-J Semantics

The initial RP-J accounting basis MUST preserve:

- energy_boundary
- applicable attribution method
- applicable measurement scope

Energy measured at incompatible infrastructure boundaries MUST remain separate.

### 14.3 Additional Profiles

Additional additive profiles MUST define the semantic properties necessary for safe aggregation.

A profile without sufficient accounting compatibility rules MUST NOT enter the standard additive ledger.

---

## 15. Accounting Scope

An accounting scope identifies the logical context within which resource consumption is accounted.

Examples include:

- Individual execution
- Agent session
- Research project
- Organization
- Workflow
- Infrastructure environment

Example:

```json
{
  "accounting_scope_id": "scope-research-project-001"
}
```

The same observation MAY appear in independently maintained accounting scopes.

However, separate scope projections MUST NOT be combined without checking underlying resource overlap.

Accounting scope identity does not establish resource independence.

---

## 16. Ledger Identity

Every accounting event MUST identify its ledger.

```json
{
  "ledger_id": "ledger-research-001"
}
```

A ledger identifier represents a logical accounting repository.

Multiple ledgers MAY exist independently.

RP-LEDGER v0.1 does not define distributed ledger consensus or cross-ledger synchronization.

A ledger MUST maintain unique accounting event identities within its accepted record domain.

---

## 17. Ledger Event Types

RP-LEDGER v0.1 defines two accepted accounting event types.

| Event Type | Meaning |
|---|---|
| consumption | Original resource consumption entry |
| adjustment | Signed correction to an existing consumption entry |

Additional event types are reserved for future extensions.

```text
Ledger Event
 |
 +-- consumption
 |
 +-- adjustment
```

A consumption entry establishes an original accounted amount.

An adjustment changes the effective accounting amount without modifying the original record.

---

## 18. Common Ledger Event Fields

Every accepted ledger event MUST contain:

| Field | Type |
|---|---|
| protocol | string |
| version | string |
| ledger_id | string |
| ledger_event_id | string |
| sequence | integer |
| event_type | string |
| recorded_at | UTC timestamp |
| accounting_basis | object |
| accounting_basis_hash | string |
| amount | decimal string |
| canonicalization | string |
| hash_algorithm | string |
| ledger_event_hash | string |

Event-specific fields are defined in the following sections.

The normative machine-readable representation is defined by:

`schemas/ledger-event.schema.json`

---

## 19. Ledger Event Identity

Every ledger event MUST have a unique identifier.

```json
{
  "ledger_event_id": "ledger-event-001"
}
```

Identifiers MUST remain stable after acceptance.

An identifier MUST NOT be reused to represent unrelated accounting content.

Globally unique identifiers SHOULD be used when multiple independent systems exchange ledger records.

---

## 20. Ledger Sequence

Every accepted accounting event MUST contain a positive integer sequence number.

Example:

```text
Sequence 1 -> Original consumption
Sequence 2 -> Original consumption
Sequence 3 -> Adjustment
Sequence 4 -> Original consumption
```

Within a logical ledger:

- Sequence numbers MUST be unique.
- Sequence numbers MUST begin at 1.
- Sequence numbers MUST increase consecutively.
- Accepted sequence numbers MUST NOT be reassigned.
- Adjustments MUST reference an earlier sequence.

Sequence assignment and event acceptance MUST occur atomically.

Sequence numbers define accounting order.

They do not establish independently verified chronological occurrence time.

RP-LEDGER v0.1 does not define globally synchronized sequence assignment across independent ledgers.

---

## 21. Consumption Entry

A consumption entry records an original verified resource amount.

In addition to the common ledger event fields, a consumption entry MUST contain:

| Field | Type |
|---|---|
| observation_event_id | string |
| observation_hash | string |
| receipt_id | string |
| receipt_hash | string |
| audit_id | string |

The referenced observation, receipt, and audit evidence MUST be available to the accounting verifier.

The amount MUST equal the verified receipt's serialized result.

The accounting basis MUST correspond to the verified receipt and observation.

---

## 22. Consumption Entry Example

The following example describes a synthetic RP-E consumption event.

Hash values are explanatory placeholders and MUST be generated from the corresponding records in executable fixtures.

```json
{
  "protocol": "RP-LEDGER",
  "version": "0.1",
  "ledger_id": "ledger-research-001",
  "ledger_event_id": "ledger-event-001",
  "sequence": 1,
  "event_type": "consumption",
  "recorded_at": "2026-12-03T00:00:08Z",
  "observation_event_id": "evt-001",
  "observation_hash": "sha256:<observation-digest>",
  "receipt_id": "receipt-001",
  "receipt_hash": "sha256:<receipt-digest>",
  "audit_id": "audit-001",
  "accounting_basis": {
    "accounting_scope_id": "scope-project-001",
    "indicator": "RP-E",
    "output_unit": "RP-E",
    "profile_id": "RP-E-001",
    "profile_version": "1.0.0",
    "profile_hash": "sha256:<profile-digest>",
    "calibration_scope_id": "experimental-reference",
    "resource_semantics": {
      "tokenizer_id": "example-tokenizer",
      "token_definition_id": "example-token-definition-v1",
      "token_overlap": "disjoint",
      "tool_call_scope": "direct_only"
    }
  },
  "accounting_basis_hash": "sha256:<basis-digest>",
  "amount": "2400.000000",
  "canonicalization": "RP-CANON-001",
  "hash_algorithm": "sha256",
  "ledger_event_hash": "sha256:<ledger-event-digest>"
}
```

This is not a schema-valid executable fixture because it contains placeholder hashes.

---

## 23. Consumption Amount

A consumption amount MUST be:

- A valid fixed-scale decimal string.
- Finite.
- Non-negative.
- Equal to the verified calculation result.
- Compatible with its accounting basis.

The initial profiles use six decimal places.

Valid examples:

```text
0.000000
125.500000
2400.000000
```

Invalid examples:

```text
-100.000000
NaN
Infinity
1e3
```

Zero consumption is valid when supported by the verified receipt.

Unknown resource consumption MUST NOT be represented as a zero consumption entry.

---

## 24. Duplicate Accounting

Duplicate accounting occurs when the same underlying resource consumption is admitted more than once within a single accounting basis.

The following fields alone are insufficient to establish unique consumption:

- ledger_event_id
- receipt_id
- observation_event_id

Different identifiers MAY describe the same underlying execution.

RP-LEDGER MUST evaluate both record identity and resource identity.

---

## 25. Record-Level Duplicate Prevention

A ledger MUST prevent duplicate acceptance of:

- Ledger event identifiers
- Ledger sequence numbers
- Original consumption entries for the same observation and accounting basis

The initial observation-level duplicate key is:

```text
ledger_id
+
accounting_basis_hash
+
observation_event_id
```

A second original consumption entry with the same duplicate key MUST be rejected.

Generating a new receipt identifier MUST NOT bypass this rule.

Fully adjusted or reversed entries remain part of the historical duplicate registry.

They MUST NOT be silently reintroduced as new original consumption entries.

---

## 26. Idempotent Replay

An identical ledger event MAY be received more than once.

```text
Same Ledger Event ID
         |
         +-- Identical Canonical Content
         |       -> Idempotent Replay
         |
         +-- Different Canonical Content
                 -> Reject
```

An idempotent replay MUST NOT:

- Create an additional accepted event.
- Allocate a new sequence number.
- Increase the resource balance.
- Replace the earlier accepted event.

Conflicting reuse of a ledger event identifier MUST be rejected.

---

## 27. Receipt Replay Protection

Multiple valid receipts MAY reference the same observation.

Example:

```text
Observation evt-001
       |
       +-- Receipt A -> 2400 RP-E
       |
       +-- Receipt B -> 2400 RP-E
```

If both receipts use the same accounting basis, the observation MUST be counted only once.

A new calculation receipt does not establish new resource consumption.

Alternative formula profiles MAY produce separate accounting projections.

Those alternative projections MUST NOT be summed as independent expenditure.

---

## 28. Semantic Duplicate Detection

Semantic duplicates occur when different observation identifiers describe the same underlying resource consumption.

Example:

```text
Observation A
Execution: exec-001
Coverage: self_only

Observation B
Execution: exec-001
Coverage: self_only
```

Both observations MAY be structurally valid.

However, their resource scopes MAY overlap.

The accounting verifier MUST evaluate:

- Execution identity
- Parent execution relationships
- Observation coverage
- Metric-level effective boundaries
- Resource attribution
- Correction lineage
- Applicable measurement intervals

Unique event identifiers alone MUST NOT authorize independent accounting.

---

## 29. Resource Overlap

Resource overlap occurs when multiple observations include the same underlying consumption.

Example:

```text
Workflow Total: 3000 tokens
 |
 +-- Agent A: 1000 tokens
 |
 +-- Agent B: 2000 tokens
```

If the workflow observation includes both child executions:

```text
Correct total: 3000 tokens

Incorrect total:
3000 + 1000 + 2000 = 6000 tokens
```

The observations MAY coexist.

Their overlapping consumption MUST NOT be added together.

---

## 30. Overlap Evaluation Outcomes

Overlap evaluation MUST produce one of the following states.

| State | Meaning |
|---|---|
| disjoint | Independent consumption is established |
| overlapping | Shared resource consumption is established |
| unknown | Independence cannot be established |

Standard additive accounting requires disjoint resource coverage relative to other active entries in the target projection.

An overlapping result MUST prevent combined accounting.

An unknown result MUST cause the accounting attempt to be held.

An implementation MUST NOT assume disjoint coverage merely because:

- Event identifiers differ.
- Actors differ.
- Timestamps differ.
- Receipt identifiers differ.
- Boundary identifiers differ.

---

## 31. Reference Overlap Policy

The initial reference implementation MUST use a conservative overlap policy.

### 31.1 Same Execution

Observations of the same execution MUST be treated as overlapping or unknown unless independent resource coverage is explicitly established.

### 31.2 Ancestor and Descendant

When a parent observation uses inclusive coverage, a descendant observation MUST NOT be added unless exclusion of that descendant is established.

### 31.3 Independent Executions

Separate execution identifiers MAY support disjoint accounting when their attribution scopes are demonstrably independent.

Separate execution identifiers alone are insufficient when shared infrastructure consumption may overlap.

### 31.4 Unknown Coverage

Unknown coverage MUST prevent admission when non-overlap cannot be established.

### 31.5 Partial Coverage

Partial observations require explicit subset or interval semantics.

The reference implementation MAY hold partial observations when their independent coverage cannot be mechanically established.

### 31.6 Reference Implementation Boundary

Free-text boundary descriptions MUST NOT be treated as sufficient machine-verifiable evidence of non-overlap.

The initial validator MAY restrict accepted examples to simple, explicitly attributable execution scopes.

Broader overlap evaluation requires additional structured attribution information or an authorized external accounting mechanism.

---

## 32. Measurement Boundaries

Accounting MUST preserve the effective boundaries recorded in the verified input snapshot.

A metric-level boundary override takes precedence over the observation's default boundary.

An additive formula using multiple resource metrics MAY contain multiple effective boundaries.

The accounting layer MUST evaluate all resource contributions relevant to the formula.

A calculation MUST NOT enter the standard additive ledger when its resource coverage cannot be safely attributed.

---

## 33. Adjustment Entry

An adjustment entry records a signed correction to an accepted consumption entry.

Adjustments preserve historical accounting information.

```text
Original Consumption
        |
        +-- Adjustment A
        |
        +-- Adjustment B
        |
        v
Effective Consumption
```

An adjustment MUST NOT modify the original consumption entry.

All adjustments in v0.1 MUST directly reference an original consumption entry.

Adjustments referencing other adjustments are not supported in v0.1.

---

## 34. Adjustment Fields

In addition to the common ledger event fields, an adjustment entry MUST contain:

| Field | Type |
|---|---|
| target_ledger_event_id | string |
| target_ledger_event_hash | string |
| adjustment_type | string |
| adjustment_reason | string |
| authorized_by | string |
| correction_receipt_id | string or null |
| correction_receipt_hash | string or null |
| correction_audit_id | string or null |

The target MUST be an earlier accepted consumption entry in the same ledger.

The adjustment MUST preserve the target entry's accounting basis.

The authorized_by field identifies the responsible accounting authority.

It does not independently authenticate that authority.

The implementation MUST enforce adjustment authorization through its deployment-specific access controls.

---

## 35. Adjustment Types

RP-LEDGER v0.1 defines the following adjustment types.

| Type | Meaning |
|---|---|
| correction | Signed correction to an existing amount |
| reversal | Complete reversal of the current effective amount |
| observation_correction | Reconciliation using a verified RP-LOG correction |
| administrative | Authorized bookkeeping adjustment |

Administrative adjustments MUST NOT be presented as newly observed resource consumption.

All adjustment types MUST contain an explicit reason.

A correction increasing an accounted resource amount MUST be supported by a compatible verified correction receipt.

An administrative adjustment MUST NOT increase resource consumption without corresponding verified calculation evidence.

---

## 36. Signed Adjustment Amount

An adjustment amount MAY be positive or negative.

Examples:

```text
-100.000000
250.000000
-2400.000000
```

A negative adjustment represents an accounting correction.

It does not represent negative physical resource consumption.

A positive adjustment represents an increase in the accounted amount.

It does not establish an additional execution event.

Zero-valued adjustments MUST be rejected in v0.1.

---

## 37. Adjustment Compatibility

An adjustment MUST satisfy all of the following conditions:

- Its target exists.
- Its target is a consumption entry.
- Its target belongs to the same ledger.
- Its target sequence precedes the adjustment sequence.
- Its target hash matches.
- Its accounting basis matches.
- Its output unit matches.
- Its decimal scale matches.
- Its reason is non-empty.
- Its authorization is valid under the deployment policy.

Adjustments MUST NOT cross incompatible accounting bases.

A formula version change MUST NOT be implemented as a signed adjustment between incompatible profile versions.

---

## 38. Effective Consumption

Let:

```math
C_i
```

represent the original consumption amount of entry i.

Let:

```math
A_{ij}
```

represent adjustment j associated with that original entry.

Effective consumption is:

```math
E_i=C_i+\sum_{j=1}^{m}A_{ij}
```

The following invariant MUST hold after every accepted adjustment:

```math
E_i\geq0
```

An adjustment producing negative effective consumption MUST be rejected.

---

## 39. Adjustment Calculation Example

Original consumption:

```text
2400.000000 RP-E
```

First adjustment:

```text
-100.000000 RP-E
```

Second adjustment:

```text
50.000000 RP-E
```

Effective consumption:

```math
E=2400-100+50
```

```text
2350.000000 RP-E
```

The positive adjustment requires compatible verified correction evidence.

All three accounting events remain preserved.

---

## 40. Reversal

A reversal removes the current effective amount from an accounting projection.

Suppose an original entry contains:

```text
Original amount: 2400.000000
Earlier correction: -100.000000
Effective amount: 2300.000000
```

A complete reversal MUST use:

```text
-2300.000000
```

It MUST NOT use the original amount of -2400.000000 because doing so would produce negative effective consumption.

After reversal:

```text
Effective consumption: 0.000000
```

A reversal MUST NOT delete:

- Original observation
- Formula profile
- Calculation receipt
- Original consumption entry
- Earlier adjustments

A reversed entry remains in the historical ledger.

A subsequent positive reconciliation requires verified correction evidence and explicit authorization.

---

## 41. Observation Correction Accounting

RP-LOG permits append-only correction observations.

An observation correction does not automatically modify a resource balance.

Example:

```text
Original Observation
        |
        v
Original Receipt
        |
        v
Original Consumption Entry

Correction Observation
        |
        v
New Calculation Receipt
        |
        v
New Audit Verification
        |
        v
Accounting Adjustment
```

The correction observation MUST belong to the same valid correction lineage as the original observation.

Its resource attribution MUST remain compatible with the original accounting basis.

---

## 42. Correction Receipt Requirements

An observation_correction adjustment MUST reference:

- A valid RP-LOG correction observation.
- A complete calculation receipt.
- A verified audit result.
- A compatible formula profile.
- The original accounting basis.

The correction receipt MUST NOT be unavailable or non-additive.

The corrected amount MUST be reconciled against the current effective amount.

```math
A=R_{corrected}-E_{current}
```

Where:

- `A` is the adjustment amount.
- `R_corrected` is the verified corrected result.
- `E_current` is the current effective consumption.

The accounting verifier MUST independently calculate the expected adjustment amount.

A supplied adjustment amount differing from the expected reconciliation MUST be rejected.

---

## 43. Observation Correction Example

Original observation:

```text
RP-E = 2400.000000
```

A valid RP-LOG correction produces:

```text
RP-E = 2300.000000
```

Current effective consumption:

```text
2400.000000
```

Required adjustment:

```math
A=2300-2400=-100
```

Accounting history:

```text
Sequence 1: Consumption   +2400.000000
Sequence 2: Adjustment     -100.000000
--------------------------------------
Effective amount           2300.000000
```

The corrected observation MUST NOT be independently admitted as another original consumption entry in the same accounting basis.

The correction lineage represents the same underlying accounted consumption.

---

## 44. Correction Lineage

The accounting verifier MUST resolve the original observation lineage for a correction event.

Example:

```text
Observation A
      |
      v
Correction B
      |
      v
Correction C
```

All three observations refer to a single correction lineage.

Within one accounting basis, their resource amounts MUST NOT be admitted as independent original consumption.

The original observation identity SHOULD serve as the correction lineage root.

A correction branch conflict MUST prevent automatic reconciliation.

A correction receipt already used for reconciliation MUST NOT be reused to create another adjustment.

The latest timestamp alone MUST NOT determine the authoritative correction branch.

---

## 45. Adjustment Entry Example

The following synthetic adjustment illustrates reconciliation from 2400 RP-E to 2300 RP-E.

Hash values are placeholders.

```json
{
  "protocol": "RP-LEDGER",
  "version": "0.1",
  "ledger_id": "ledger-research-001",
  "ledger_event_id": "ledger-event-002",
  "sequence": 2,
  "event_type": "adjustment",
  "recorded_at": "2026-12-03T00:10:00Z",
  "target_ledger_event_id": "ledger-event-001",
  "target_ledger_event_hash": "sha256:<target-event-digest>",
  "adjustment_type": "observation_correction",
  "adjustment_reason": "Corrected token accounting observation",
  "authorized_by": "authority://local-accounting-operator",
  "correction_receipt_id": "receipt-002",
  "correction_receipt_hash": "sha256:<correction-receipt-digest>",
  "correction_audit_id": "audit-002",
  "accounting_basis": {
    "accounting_scope_id": "scope-project-001",
    "indicator": "RP-E",
    "output_unit": "RP-E",
    "profile_id": "RP-E-001",
    "profile_version": "1.0.0",
    "profile_hash": "sha256:<profile-digest>",
    "calibration_scope_id": "experimental-reference",
    "resource_semantics": {
      "tokenizer_id": "example-tokenizer",
      "token_definition_id": "example-token-definition-v1",
      "token_overlap": "disjoint",
      "tool_call_scope": "direct_only"
    }
  },
  "accounting_basis_hash": "sha256:<basis-digest>",
  "amount": "-100.000000",
  "canonicalization": "RP-CANON-001",
  "hash_algorithm": "sha256",
  "ledger_event_hash": "sha256:<ledger-event-digest>"
}
```

The executable fixture MUST include valid computed hashes and resolvable correction evidence.

---

## 46. Historical Formula Changes

A formula profile change creates a separate accounting basis.

Example:

```text
Observation evt-001
       |
       +-- RP-E-001 v1.0.0
       |       Result: 2400.000000
       |
       +-- RP-E-001 v1.1.0
               Result: 2800.000000
```

The two calculations represent different interpretations of the same observation.

They do not represent two independent resource expenditures.

The following combined balance is invalid:

```text
2400 + 2800 = 5200 RP-E
```

The correct representation is:

```text
Projection A:
RP-E-001 v1.0.0 = 2400.000000

Projection B:
RP-E-001 v1.1.0 = 2800.000000
```

Historical formula versions MUST remain distinguishable.

---

## 47. Unit Compatibility

The following quantities MUST remain separate.

```text
RP-E
RP-I
J
```

Invalid aggregation:

```text
2400 RP-E
+
20.8 RP-I
+
125.5 J
```

RP-LEDGER MUST NOT define an implicit conversion between these quantities.

The use of a common RP naming family does not establish unit equivalence.

Different versions of the same experimental indicator MUST also remain separate.

---

## 48. Measurement-State Preservation

Resource accounting MUST preserve the measurement states of the inputs underlying each accepted receipt.

The following categories remain distinct:

```text
measured
provider_reported
estimated
unknown
```

A complete calculation MAY contain estimated observations.

An accepted resource amount MUST NOT be relabeled as directly measured merely because its calculation and audit succeeded.

A strict-profile unavailable result MUST NOT be admitted as zero consumption.

---

## 49. Measurement-State Classification

For reporting purposes, accepted consumption entries MAY be classified into:

| Classification | Meaning |
|---|---|
| measured_only | All required inputs are directly measured |
| provider_reported_only | All required inputs are provider-reported |
| estimated_only | All required inputs are estimated |
| mixed | Required inputs contain multiple known measurement states |

These classifications describe calculation inputs.

They do not establish measurement authenticity.

Classification MUST be derived from verified measurement completeness metadata.

For an observation correction, the effective entry classification MUST reflect the latest accepted correction receipt.

Administrative adjustments MUST be disclosed separately from observation-derived amounts.

---

## 50. Resource Coverage Reporting

A resource balance represents admitted consumption.

It does not necessarily represent all actual resources consumed.

A resource summary SHOULD disclose:

- Number of accounted observations
- Number of unavailable calculations known to the reporting scope
- Number of held accounting attempts
- Number of rejected accounting attempts
- Number of estimated or mixed entries
- Applicable observation coverage

Unavailable and held records MAY indicate incomplete coverage.

A ledger containing no accepted energy entries MUST NOT be presented as proof of zero actual energy consumption.

---

## 51. Resource Balance

For a compatible accounting basis B, the resource balance is:

```math
L_B=\sum_{i=1}^{n}C_i+\sum_{j=1}^{m}A_j
```

Where:

- `L_B` is the reconstructed resource balance.
- `C_i` is an accepted original consumption amount.
- `A_j` is an accepted signed adjustment amount.

Only events belonging to the same accounting basis MAY participate in the sum.

All admitted entries MUST satisfy the applicable non-overlap requirements.

---

## 52. Accounting Arithmetic

RP-LEDGER MUST use exact decimal accounting arithmetic.

Binary floating-point arithmetic MUST NOT be used for normative balance calculations.

The accounting layer MUST aggregate the serialized amounts recorded in accepted ledger events.

It MUST NOT silently recalculate unrounded source observations during balance reconstruction.

For the initial six-decimal profiles, amounts MAY be represented internally as scaled integers.

```math
U_i=A_i\times10^6
```

Where:

- `A_i` is a serialized decimal accounting amount.
- `U_i` is its exact integer representation in micro-units.

The balance is:

```math
L=\frac{\sum_i U_i}{10^6}
```

The internal micro-unit representation does not create a new resource measurement unit.

---

## 53. Exact Aggregation Example

```text
Entry A: 0.100000
Entry B: 0.200000
```

Scaled integer representation:

```text
Entry A: 100000
Entry B: 200000
```

Exact result:

```text
300000 micro-units
```

Serialized balance:

```text
0.300000
```

The implementation MUST NOT produce a binary floating-point artifact.

Aggregation precision MUST be sufficient to represent the exact accepted sum.

If an implementation limit is exceeded, the projection MUST fail explicitly rather than silently round, truncate, or wrap the balance.

---

## 54. Resource Projection

A Resource Projection is a derived accounting representation.

Examples include:

- Ledger-wide resource summary
- Accounting basis summary
- Session resource summary
- Agent resource summary
- Project resource summary
- Daily resource summary
- Historical resource summary
- Measurement-state summary

```text
Accepted Ledger Events
          |
          v
Projection Function
          |
          v
Resource Summary
```

A projection MUST remain reproducible from its declared source events.

---

## 55. Projection Identity

A projection MUST identify:

- ledger_id
- accounting_basis_hash
- projection_type
- projection_parameters
- source_sequence

The source_sequence identifies the last accepted ledger sequence included in the projection.

A historical projection MUST exclude accounting events with sequence numbers greater than its source_sequence.

Projection creation timestamps do not determine accounting history.

---

## 56. Projection Reconstruction

Projection reconstruction MUST proceed in ledger sequence order.

The reconstruction process MUST:

1. Resolve accepted accounting events.
2. Validate ledger event identities.
3. Validate sequence ordering.
4. Verify ledger event hashes.
5. Resolve accounting bases.
6. Validate original consumption references.
7. Reconstruct consumption amounts.
8. Apply authorized adjustments.
9. Check non-negative effective amounts.
10. Group compatible accounting bases.
11. Calculate exact resource balances.
12. Produce projection metadata.

A missing or conflicting accepted event MUST prevent successful reconstruction of the affected ledger history.

---

## 57. Resource Summary Example

```json
{
  "protocol": "RP-LEDGER",
  "version": "0.1",
  "ledger_id": "ledger-research-001",
  "accounting_basis_hash": "sha256:<basis-digest>",
  "projection_type": "basis_total",
  "projection_parameters": {},
  "source_sequence": 2,
  "indicator": "RP-E",
  "output_unit": "RP-E",
  "profile_id": "RP-E-001",
  "profile_version": "1.0.0",
  "original_entry_count": 1,
  "adjustment_count": 1,
  "gross_consumption": "2400.000000",
  "net_adjustment": "-100.000000",
  "effective_consumption": "2300.000000"
}
```

A resource summary is derived data.

It MUST NOT replace the accepted ledger events.

This example contains an explanatory hash placeholder.

---

## 58. Historical Accounting

RP-LEDGER MUST support reconstruction of historical accounting states.

Example:

```text
Sequence 1:
Consumption +2400.000000

Sequence 2:
Adjustment -100.000000

Sequence 3:
Consumption +800.000000
```

Historical balances:

| Source Sequence | Balance |
|---|---:|
| 1 | 2400.000000 |
| 2 | 2300.000000 |
| 3 | 3100.000000 |

A later adjustment MUST NOT modify the reconstructed balance at an earlier sequence.

The historical accounting state represents what had been admitted up to the declared ledger position.

---

## 59. Time-Based Projections

Time-based projections MUST declare their time basis.

Supported conceptual time bases include:

- Execution start time
- Execution completion time
- Observation timestamp
- Ledger recording timestamp

The initial reference implementation SHOULD use ledger recording time for basic daily accounting.

Observation-time reporting MAY produce different results from recording-time reporting.

Late corrections MUST remain associated with their actual recording history.

A restated historical consumption report MAY attribute corrections to the original execution period, but MUST distinguish that report from the historical ledger state at the earlier sequence.

---

## 60. Projection Replacement

Derived projections MAY be:

- Deleted
- Rebuilt
- Recomputed
- Cached
- Replaced

Accepted accounting events MUST remain preserved.

```text
Ledger History
      |
      +-- Projection A
      |
      +-- Projection B
      |
      +-- Projection C
```

Replacing a projection MUST NOT change the accepted ledger history.

---

## 61. Ledger Event Hash

RP-LEDGER uses the canonicalization and hash mechanisms defined by RP-AUDIT.

The canonicalization identifier is:

```text
RP-CANON-001
```

The hash algorithm identifier is:

```text
sha256
```

The ledger event hash is:

```math
H_L=SHA256(C(L\setminus\{ledger\_event\_hash\}))
```

Where:

- `L` is the ledger event.
- `C` is RP-CANON-001 canonicalization.

Only the top-level ledger_event_hash field MUST be excluded from its own hash preimage.

All referenced observation, receipt, basis, and target event hashes MUST remain included.

---

## 62. Ledger Hash Verification

The ledger verifier MUST verify:

- Ledger event hash
- Accounting basis hash
- Referenced observation hash, where applicable
- Referenced receipt hash, where applicable
- Referenced target ledger event hash, where applicable
- Referenced correction receipt hash, where applicable

A valid ledger event hash does not eliminate the need for semantic accounting validation.

An invalid accounting event with a correctly regenerated hash MUST still be rejected.

---

## 63. Ledger Integrity Limitations

Individual ledger event hashes do not independently establish:

- Completeness of the entire event history
- Authenticated event origin
- Protection against coordinated record replacement
- Protection against deletion of the final accepted events
- Trusted occurrence time

Consecutive sequence validation can detect missing internal positions when later events remain available.

It cannot independently prove that the final ledger suffix has not been removed.

RP-LEDGER v0.1 does not require hash-linked event chains or external ledger anchoring.

Deployment-specific integrity protections SHOULD be used where stronger guarantees are required.

---

## 64. Accounting Admission Procedure

The accounting admission procedure is:

```mermaid
flowchart TD
    A[Incoming Ledger Candidate] --> B[Validate Structure]
    B --> C[Resolve Accounting References]
    C --> D[Verify Audit Evidence]
    D --> E{Complete and Additive?}
    E -->|No| X[Reject]
    E -->|Yes| F[Verify Accounting Basis]
    F --> G{Compatible?}
    G -->|No| X
    G -->|Yes| H[Check Duplicate Accounting]
    H --> I{Duplicate?}
    I -->|Yes| X
    I -->|No| J[Evaluate Resource Overlap]
    J --> K{Coverage}
    K -->|Overlapping| X
    K -->|Unknown| Y[Hold]
    K -->|Disjoint| L[Atomic Ledger Admission]
    L --> M[Append Accepted Event]
    M --> N[Reconstruct Projection]
```

This diagram describes original consumption admission.

Adjustment admission follows the separate adjustment validation procedure.

---

## 65. Consumption Admission Pseudocode

```text
FUNCTION admit_consumption(candidate, ledger):

    validate candidate structure

    resolve referenced observation

    resolve referenced receipt

    verify receipt through authorized mechanism

    IF verification unavailable:
        return held

    IF verification rejected:
        return rejected

    IF receipt.status != complete:
        return rejected

    IF receipt.aggregation_policy != additive:
        return rejected

    derive expected accounting basis

    compare candidate accounting basis

    compare candidate amount with receipt result

    validate correction lineage

    BEGIN atomic accounting operation

        check duplicate entry identity

        check duplicate observation accounting

        check duplicate correction lineage

        evaluate resource overlap

        IF overlapping:
            reject operation

        IF unknown:
            hold operation

        assign next ledger sequence

        calculate ledger event hash

        append accepted event

    END atomic accounting operation

    return admitted
```

The procedure is explanatory pseudocode.

Implementations MUST preserve the specified admission invariants.

---

## 66. Adjustment Admission Pseudocode

```text
FUNCTION admit_adjustment(candidate, ledger):

    validate candidate structure

    resolve target consumption entry

    verify target event hash

    verify adjustment authorization

    verify accounting basis compatibility

    resolve correction evidence when required

    verify correction receipt when present

    BEGIN atomic accounting operation

        check duplicate adjustment identity

        check correction evidence reuse

        calculate current effective consumption

        validate adjustment type

        calculate expected correction amount
            when required

        calculate resulting effective consumption

        IF resulting consumption is negative:
            reject operation

        verify applicable resource boundaries

        assign next ledger sequence

        calculate ledger event hash

        append accepted adjustment

    END atomic accounting operation

    return admitted
```

An adjustment MUST NOT bypass the validation requirements merely because its target has already passed an earlier audit.

---

## 67. Atomic Accounting Operations

Accounting admission MUST be atomic with respect to the affected ledger state.

Concurrent accounting attempts MUST NOT independently pass duplicate or overlap checks against stale ledger states and then both be admitted.

The following operations MUST occur within a consistent accounting transaction or equivalent mechanism:

- Duplicate checks
- Relevant overlap checks
- Adjustment balance checks
- Correction evidence reuse checks
- Sequence allocation
- Accepted event insertion

The reference implementation MAY use a single-threaded execution model for local validation.

Production deployments require appropriate concurrency control.

---

## 68. Accounting Authority

Accounting authority determines who or what MAY admit resource accounting events.

RP-LEDGER v0.1 does not define a decentralized authority system.

Implementations MAY use:

- Local accounting operators
- Authorized service identities
- Organization-controlled accounting systems
- Human-approved automated processes

Accounting authority MUST remain distinct from the AI actor whose resource consumption is being recorded.

An actor MUST NOT obtain adjustment authority merely by producing an observation or calculation receipt.

Authorization policies and identity authentication remain deployment responsibilities.

---

## 69. Append-only Storage

Accepted accounting events MUST be protected against ordinary modification and deletion.

The following operations MUST NOT be available through normal accounting interfaces:

```text
UPDATE accepted_consumption
DELETE accepted_consumption
UPDATE accepted_adjustment
DELETE accepted_adjustment
```

Equivalent operations affecting accepted records are also prohibited.

Administrative maintenance mechanisms MUST NOT silently alter historical accounting content.

Append-only behavior does not independently guarantee physical immutability.

---

## 70. Database Independence

RP-LEDGER defines logical accounting behavior rather than a specific storage technology.

Possible implementations include:

- JSON event files
- Relational databases
- Document databases
- Event stores
- Append-only object storage

An implementation MUST preserve the same accounting invariants regardless of storage technology.

---

## 71. PostgreSQL Reference Design

The RRAP repository includes the following planned PostgreSQL reference files.

```text
sql/
 |
 +-- schema.sql
 |
 +-- views.sql
 |
 +-- audit-protection.sql
```

### 71.1 schema.sql

Defines reference storage structures for:

- Observation events
- Formula profiles
- Calculation receipts
- Audit results
- Accounting bases
- Ledger events

### 71.2 views.sql

Defines derived accounting projections for:

- Resource balances
- Original consumption
- Adjustment totals
- Effective consumption
- Formula-specific summaries
- Measurement-state summaries

### 71.3 audit-protection.sql

Defines reference protections for:

- Append-only records
- Unauthorized updates
- Unauthorized deletions
- Identity conflicts
- Accounting reference preservation

SQL constraints and triggers alone MAY be insufficient to evaluate semantic resource overlap.

Application-level accounting validation remains necessary.

The PostgreSQL implementation MUST be treated as a reference design until execution testing has been completed.

---

## 72. Integration with RP-LOG

RP-LEDGER consumes accounting evidence ultimately derived from accepted RP-LOG observations.

The accounting layer MUST preserve references to:

- Observation identity
- Execution identity
- Execution hierarchy
- Observation boundaries
- Measurement semantics
- Correction lineage

Observation acceptance does not automatically authorize resource accounting.

---

## 73. Integration with RP-FORMULA

RP-LEDGER consumes calculation results defined by immutable formula profiles.

The accounting layer MUST preserve:

- Indicator identity
- Formula profile identifier
- Formula profile version
- Formula profile hash
- Output unit
- Aggregation policy
- Calibration scope

A profile change MUST NOT silently modify existing accounting records.

Non-additive results MUST remain outside standard additive balances.

---

## 74. Integration with RP-AUDIT

RP-LEDGER requires verified calculation receipts.

The accounting layer MUST NOT trust an externally supplied verified label without authorized verification evidence.

A receipt MAY pass audit while remaining ineligible for accounting.

Examples include:

- Verified unavailable result
- Verified non-additive result
- Verified overlapping observation
- Verified historical alternative calculation

Audit verification and accounting admission are separate decisions.

---

## 75. Integration with External Protocols

RP-LEDGER MAY provide resource accounting information to external systems.

| Protocol | Potential Integration |
|---|---|
| RRG | Resource governance and future budget tracking |
| RTP | Resource consumption analysis by reasoning category |
| RZIP | Comparative resource-saving evaluation |
| Sentinel | Abnormal consumption monitoring |
| Reasoning Topology Lab | Resource efficiency across reasoning structures |
| Structural DNA | Accounting structure preservation |
| SAP | Resource history associated with structural assets |
| KTP | Resource accounting associated with knowledge transit |
| GEAN | Resource expenditure references within value circulation |
| RCV Ledger | Cross-domain reasoning and value accounting |
| Royalty OS | Resource contribution references |

External protocols MUST NOT automatically interpret RP consumption as monetary value.

RRAP v0.1 conformance MUST NOT depend on these external integrations.

---

## 76. Resource Accounting and Financial Accounting

RP-LEDGER is not a financial accounting standard.

It does not define:

- Currency
- Financial accounts
- Debit and credit rules
- Asset valuation
- Financial liabilities
- Taxes
- Payments
- Profit
- Revenue
- Royalty distribution

Signed adjustments are resource accounting corrections.

They are not financial transactions.

A resource balance represents accumulated accounted consumption.

It does not represent a remaining budget or a spendable asset.

---

## 77. Error Registry

| Code | Meaning |
|---|---|
| RPL-E001 | Unsupported protocol version |
| RPL-E002 | Invalid ledger event |
| RPL-E003 | Invalid ledger event identity |
| RPL-E004 | Ledger event identity conflict |
| RPL-E005 | Invalid ledger sequence |
| RPL-E006 | Observation unavailable |
| RPL-E007 | Receipt unavailable |
| RPL-E008 | Audit evidence unavailable |
| RPL-E009 | Unverified calculation receipt |
| RPL-E010 | Incomplete calculation result |
| RPL-E011 | Non-additive calculation result |
| RPL-E012 | Invalid accounting basis |
| RPL-E013 | Accounting basis mismatch |
| RPL-E014 | Incompatible output unit |
| RPL-E015 | Consumption amount mismatch |
| RPL-E016 | Duplicate consumption entry |
| RPL-E017 | Overlapping resource consumption |
| RPL-E018 | Resource independence unavailable |
| RPL-E019 | Invalid adjustment target |
| RPL-E020 | Adjustment basis mismatch |
| RPL-E021 | Invalid adjustment amount |
| RPL-E022 | Negative effective consumption |
| RPL-E023 | Unauthorized adjustment |
| RPL-E024 | Invalid correction receipt |
| RPL-E025 | Correction receipt reuse |
| RPL-E026 | Correction lineage conflict |
| RPL-E027 | Ledger event hash mismatch |
| RPL-E028 | Accounting basis hash mismatch |
| RPL-E029 | Invalid resource projection |
| RPL-E030 | Incomplete ledger history |
| RPL-E031 | Accounting arithmetic limit exceeded |
| RPL-E032 | Invalid reversal amount |
| RPL-E033 | Unknown accounting semantics |
| RPL-E034 | Invalid correction reconciliation |

Error records SHOULD identify the affected ledger event, accounting operation, and reason.

An unavailable accounting condition MUST remain distinguishable from malformed accounting data.

---

## 78. Reference Validation Cases

The initial reference validator SHOULD cover the following scenarios.

| Test ID | Scenario | Expected |
|---|---|---|
| L-T001 | Valid verified RP-E consumption | ADMITTED |
| L-T002 | Valid verified RP-J consumption | ADMITTED |
| L-T003 | Failed execution consumption | ADMITTED |
| L-T004 | Known zero consumption | ADMITTED |
| L-T005 | Estimated complete consumption | ADMITTED |
| L-T006 | Compatible independent entries | ADMITTED |
| L-T007 | Valid negative adjustment | ADMITTED |
| L-T008 | Verified positive correction | ADMITTED |
| L-T009 | Valid observation reconciliation | ADMITTED |
| L-T010 | Valid full reversal | ADMITTED |
| L-T011 | Exact decimal aggregation | PASS |
| L-T012 | Historical balance reconstruction | PASS |
| L-T013 | Projection reconstruction | PASS |
| L-T014 | Identical event replay | IDEMPOTENT |
| L-T015 | Unavailable calculation | REJECTED |
| L-T016 | Non-additive RP-I calculation | REJECTED |
| L-T017 | Rejected audit receipt | REJECTED |
| L-T018 | Missing audit evidence | HELD |
| L-T019 | Duplicate observation accounting | REJECTED |
| L-T020 | Duplicate receipt accounting | REJECTED |
| L-T021 | Conflicting ledger event identity | REJECTED |
| L-T022 | Duplicate ledger sequence | REJECTED |
| L-T023 | Inclusive parent and child accounting | REJECTED |
| L-T024 | Unresolved resource overlap | HELD |
| L-T025 | Mixed indicator aggregation | REJECTED |
| L-T026 | Mixed formula version aggregation | REJECTED |
| L-T027 | Incompatible energy boundaries | REJECTED |
| L-T028 | Consumption amount mismatch | REJECTED |
| L-T029 | Negative original consumption | REJECTED |
| L-T030 | Invalid adjustment target | REJECTED |
| L-T031 | Adjustment targeting adjustment | REJECTED |
| L-T032 | Negative effective consumption | REJECTED |
| L-T033 | Unauthorized adjustment | REJECTED |
| L-T034 | Adjustment without required evidence | REJECTED |
| L-T035 | Correction receipt reuse | REJECTED |
| L-T036 | Correction lineage double accounting | REJECTED |
| L-T037 | Invalid reversal amount | REJECTED |
| L-T038 | Modified ledger event hash | REJECTED |
| L-T039 | Modified accounting basis | REJECTED |
| L-T040 | Missing internal ledger sequence | REJECTED |
| L-T041 | Unsupported mixed resource semantics | REJECTED OR HELD |
| L-T042 | Inconsistent correction amount | REJECTED |
| L-T043 | Reversed entry re-admission | REJECTED |
| L-T044 | Historical formula isolation | PASS |
| L-T045 | Untrusted external audit label | NOT ADMITTED |

These cases define planned validation requirements.

They do not indicate completed test execution.

---

## 79. Security Considerations

All external accounting records MUST be treated as untrusted until validated.

Implementations SHOULD protect against:

- Duplicate accounting
- Receipt replay
- Observation substitution
- Formula substitution
- Resource boundary manipulation
- Unauthorized adjustments
- Concurrent admission conflicts
- Projection tampering
- Ledger record deletion
- Ledger sequence manipulation
- Arithmetic overflow
- Coordinated record replacement

Ledger hashes MUST NOT substitute for authorization.

An append-only application interface MUST NOT be represented as tamper-proof storage.

---

## 80. Privacy and Data Minimization

RP-LEDGER MUST NOT require disclosure of:

- Raw prompts
- Private chain-of-thought
- Personal conversation content
- Model weights
- Authentication secrets
- Proprietary model internals

Resource accounting metadata MAY reveal sensitive operational patterns.

Implementations SHOULD protect:

- Actor references
- Project identities
- Infrastructure identifiers
- Resource expenditure patterns
- Execution timestamps
- Historical accounting information

Public fixtures SHOULD use synthetic or appropriately anonymized records.

---

## 81. Conformance Requirements

An implementation claiming RP-LEDGER v0.1 conformance MUST:

1. Validate accounting event structure.
2. Resolve original observation references.
3. Resolve calculation receipt references.
4. Require authorized audit verification.
5. Admit only complete additive calculations.
6. Preserve accounting basis identity.
7. Preserve formula profile identity.
8. Preserve output units.
9. Prevent duplicate original consumption.
10. Prevent overlapping resource accounting.
11. Hold unresolved accounting conditions.
12. Preserve accepted accounting events.
13. Support signed adjustments.
14. Validate adjustment authorization.
15. Prevent negative effective consumption.
16. Preserve correction lineage.
17. Prevent correction evidence reuse.
18. Preserve historical calculation versions.
19. Verify ledger event hashes.
20. Use exact decimal accounting arithmetic.
21. Support deterministic projection reconstruction.
22. Support historical sequence reconstruction.
23. Preserve measurement-state information.
24. Maintain atomic accounting admission.
25. Separate resource accounting from monetary accounting.
26. Disclose applicable accounting limitations.

Passing the reference test suite alone does not establish complete protocol conformance.

---

## 82. Known Limitations

RP-LEDGER v0.1 has the following limitations.

### Incomplete Resource Telemetry

Unavailable observations may prevent complete accounting coverage.

### Experimental Resource Units

RP-E remains dependent on experimental formula profiles.

### Cross-platform Calibration

Equal RP-E values do not establish equal physical resource expenditure across providers.

### Resource Overlap

General-purpose resource overlap detection requires more structured attribution evidence than the initial observation model may provide.

The reference implementation therefore uses conservative accounting admission.

### Energy Attribution

Energy aggregation remains dependent on compatible measurement boundaries.

### Accounting Authority

RP-LEDGER does not standardize authenticated authorization infrastructure.

### Ledger Completeness

Individual record hashes do not establish complete ledger history.

### Distributed Accounting

RP-LEDGER v0.1 does not define cross-ledger consensus.

### Financial Conversion

No monetary conversion or settlement mechanism is defined.

### Reference Implementation Coverage

The planned validator and PostgreSQL reference design require execution testing before implementation claims can be established.

---

## 83. Future Extensions

Future RP-LEDGER versions MAY introduce:

- Resource quote accounting
- Resource budget accounting
- Resource reservation
- Resource delegation
- Agent-level resource allocation
- Comparative resource-saving accounting
- Structured resource attribution identifiers
- Cross-platform calibration
- Signed ledger events
- Hash-linked ledger histories
- External integrity anchoring
- Cross-ledger reconciliation
- Resource accounting federation
- Knowledge asset integration
- Value circulation interfaces

Extensions MUST preserve historical accounting interpretability.

Future economic mechanisms MUST remain explicitly separated from core resource accounting.

---

## 84. Specification Boundary

RP-LEDGER defines verified resource consumption accounting.

It does not:

- Observe private reasoning.
- Generate resource measurements.
- Define arbitrary calculation formulas.
- Authenticate measurement providers.
- Evaluate intelligence quality.
- Determine knowledge value.
- Establish ownership rights.
- Enforce resource budgets.
- Authorize autonomous purchases.
- Calculate monetary settlement.
- Distribute royalties.
- Establish distributed consensus.

These responsibilities belong to other RRAP subprotocols, external systems, or future specifications.

---

## 85. Final Design Declaration

Resource accounting requires more than measurement.

Observed resources must be calculated under explicit rules.

Calculated resources must be independently verifiable.

Verified resources must be recorded without duplication.

Historical records must remain preserved.

Corrections must be accountable.

Derived balances must remain reconstructable.

Resource consumption must remain distinct from value.

RP-LEDGER establishes the accounting foundation of RRAP.

It preserves resource history rather than replacing it with the latest interpretation.

> Verify before admitting.
>
> Separate before aggregating.
>
> Identify before counting.
>
> Preserve before correcting.
>
> Reconstruct before trusting a balance.
>
> Account for resources without confusing them with value.

**A resource ledger becomes accountable when its entire accepted history remains reconstructable.**

---

End of RP-LEDGER v0.1 Accounting Specification.
