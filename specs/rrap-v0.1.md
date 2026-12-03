
# Reasoning Resource Accounting Protocol

## RRAP v0.1 — Core Specification

| Property | Value |
|---|---|
| Specification | RRAP |
| Full Name | Reasoning Resource Accounting Protocol |
| Version | 0.1 |
| Target Release | v0.1.0 |
| Status | Experimental |
| Category | Resource Accounting Infrastructure |
| Dependencies | None |
| Implementation Model | Model Independent |

---

## 1. Abstract

The Reasoning Resource Accounting Protocol (RRAP) defines a model-independent framework for observing, calculating, reproducing, recording, and auditing AI reasoning resource consumption.

RRAP establishes a shared resource accounting language for humans, AI systems, autonomous agents, infrastructure providers, and auditing systems.

The protocol separates:

- Resource observation
- Resource calculation
- Calculation verification
- Resource accounting
- Derived resource summaries

RRAP does not require access to private chain-of-thought, proprietary model internals, hidden states, or model weights.

RRAP measures observable resource consumption rather than intelligence itself.

---

## 2. Normative Terminology

The following terms define requirement levels within this specification.

- MUST: Mandatory requirement.
- MUST NOT: Mandatory prohibition.
- SHOULD: Recommended behavior.
- SHOULD NOT: Discouraged behavior.
- MAY: Optional behavior.

An implementation claiming RRAP v0.1 conformance MUST satisfy all applicable mandatory requirements.

---

## 3. Protocol Purpose

RRAP provides the measurement foundation for resource-aware intelligence.

Its primary objectives are:

1. Observable resource consumption.
2. Deterministic resource calculation.
3. Reproducible accounting results.
4. Versioned calculation rules.
5. Auditable resource records.
6. Separation of resource consumption from economic value.
7. Preservation of historical accounting information.

RRAP MUST remain independent of any particular AI model, provider, database, hardware architecture, or commercial pricing system.

Model independence MUST NOT be interpreted as automatic numerical equivalence between different computing platforms.

---

## 4. Scope

### 4.1 In Scope

RRAP v0.1 defines:

- Observation events
- Core resource metrics
- Measurement states
- Normalized input snapshots
- Versioned formula profiles
- Deterministic arithmetic
- Calculation receipts
- Hash-based integrity verification
- Append-only accounting events
- Adjustment events
- Reconstructable resource summaries

### 4.2 Out of Scope

RRAP v0.1 does not define:

- Universal intelligence measurement
- Universal reasoning quality measurement
- Universally calibrated reasoning units
- Automatic financial settlement
- Monetary pricing
- Autonomous resource purchasing
- Mandatory digital signatures
- Distributed consensus
- Production provider integrations
- Automated resource budget enforcement
- Private reasoning disclosure
- Knowledge asset valuation
- Royalty distribution

Extensions MUST NOT redefine the invariant principles of RRAP without an explicit protocol revision.

---

## 5. Invariant Design Principles

The following principles constitute the invariant design core of RRAP.

### P-001 — Observable

Resource accounting MUST be based on externally observable, explicitly reported, or documented estimated measurements.

Unavailable resource measurements MUST NOT be fabricated.

### P-002 — Model Independent

The protocol MUST NOT require a particular AI model, provider, accelerator, or database.

Provider-specific observations MAY be normalized into the common observation model.

Provider-specific measurement semantics MUST be preserved.

### P-003 — Deterministic

Identical normalized inputs, formula profiles, and arithmetic rules MUST produce identical calculation results and result statuses.

Determinism applies to accounting calculations, not to AI-generated responses.

### P-004 — Reproducible

An authorized verifier MUST be able to reproduce a recorded calculation using preserved inputs and the associated formula profile.

Reproduction MUST NOT require rerunning the original AI task.

### P-005 — Versioned

Calculation profiles MUST have immutable identifiers and explicit versions.

A modified calculation rule MUST be registered as a new profile version.

Historical profile definitions MUST remain available for audit.

### P-006 — Append Only

Accepted original observations, calculation receipts, and accounting entries MUST NOT be overwritten.

Corrections MUST be represented through new records.

Derived projections MAY be rebuilt or replaced.

### P-007 — Auditable

Calculation results, input references, profile references, and record integrity MUST be verifiable.

Audit results MUST distinguish calculation consistency from observation authenticity.

### P-008 — Unit Separation

Resource consumption, reasoning quality, knowledge value, monetary value, and usage rights MUST remain distinct domains.

Resource expenditure MUST NOT automatically establish knowledge value or ownership rights.

---

## 6. Protocol Architecture

RRAP consists of four logical subprotocols.

```text
RRAP
 |
 +-- RP-LOG
 |     Resource Observation
 |
 +-- RP-FORMULA
 |     Resource Calculation
 |
 +-- RP-AUDIT
 |     Calculation Verification
 |
 +-- RP-LEDGER
       Resource Accounting
```

### 6.1 RP-LOG

RP-LOG defines:

- Observation event structure
- Resource metrics
- Measurement states
- Measurement provenance
- Execution outcome
- Observation boundaries

Specification:

`rp-log-v0.1.md`

### 6.2 RP-FORMULA

RP-FORMULA defines:

- Formula profiles
- Input normalization
- Allowed arithmetic operations
- Coefficients
- Decimal arithmetic
- Rounding
- Missing-value handling
- Aggregation rules

Specification:

`rp-formula-v0.1.md`

### 6.3 RP-AUDIT

RP-AUDIT defines:

- Calculation receipts
- Canonical record representation
- Record hashing
- Recalculation
- Integrity verification
- Audit outcomes

Specification:

`rp-audit-v0.1.md`

### 6.4 RP-LEDGER

RP-LEDGER defines:

- Accounting entries
- Accounting boundaries
- Duplicate prevention
- Adjustment events
- Resource aggregation
- Projection reconstruction

Specification:

`rp-ledger-v0.1.md`

### 6.5 Responsibility Separation

Each subprotocol MUST maintain a distinct responsibility.

An observation MUST NOT be modified merely because a calculation profile changes.

A calculation receipt MUST NOT automatically become an accepted accounting entry.

An accounting entry MUST reference a calculation receipt that has passed the required verification checks.

---

## 7. Reasoning Point Framework

Reasoning Point (RP) is a proposed family of resource accounting and analytical indicators.

RP is not a universally calibrated physical unit.

RRAP distinguishes experimental resource indices from physical quantities.

### 7.1 Indicator Registry

| Indicator | Name | Category | Scope |
|---|---|---|---|
| RP-E | Empirical Resource Index | Experimental index | Core |
| RP-I | Reasoning Intensity Index | Experimental index | Core |
| RP-J | Reasoning Energy | Physical quantity | Core |
| RP-S | Reasoning Saving | Comparative indicator | Future |
| RP-Q | Reasoning Quote | Estimated consumption | Future |
| RP-B | Reasoning Budget | Authorized budget | Future |
| RP-A | Reasoning Actual | Actual consumption | Future |

RRAP v0.1 defines calculation requirements for RP-E, RP-I, and RP-J.

The remaining identifiers are reserved for future specifications.

### 7.2 Indicator Identity

Every calculated indicator MUST identify:

- Indicator type
- Output unit
- Formula profile identifier
- Formula profile version
- Calibration scope
- Measurement boundary

An RP value without an associated calculation basis MUST NOT be treated as a complete accounting result.

---

## 8. RP-E — Empirical Resource Index

### 8.1 Definition

RP-E is an experimental additive index representing selected resource contributions.

```math
RP_E = w_i T_i + w_o T_o + w_r T_r
       + \sum_{k=1}^{n} c_k
```

Where:

- `T_i`: input tokens
- `T_o`: visible output tokens
- `T_r`: separately reported reasoning tokens
- `w_i`: input token weight
- `w_o`: visible output token weight
- `w_r`: reasoning token weight
- `c_k`: additional profile-defined resource contribution

### 8.2 Requirements

An RP-E calculation MUST use a registered formula profile.

Every coefficient MUST be explicitly defined.

Token categories MUST NOT overlap within the same calculation.

Additional resource contributions MUST be normalized into the same profile-defined index.

Missing observations MUST be handled according to the profile's declared missing-value policy.

RP-E MUST NOT be represented as a direct measurement of physical energy.

### 8.3 Aggregation

RP-E values MAY be aggregated when their accounting bases are compatible and their resource scopes do not overlap.

Compatibility requires:

- Identical indicator type
- Identical output unit
- Identical formula profile definition
- Identical profile version
- Compatible calibration scope
- Compatible accounting boundaries

RRAP v0.1 does not define automatic conversion between different RP-E profiles.

---

## 9. RP-I — Reasoning Intensity Index

### 9.1 Definition

RP-I is an experimental multiplicative indicator intended to analyze selected characteristics of reasoning activity.

```math
RP_I = TC \times CF \times TF \times DF
```

Where:

- `TC`: token-related activity factor
- `CF`: computational activity factor
- `TF`: temporal activity factor
- `DF`: profile-defined activity factor

The meanings and normalization rules of these factors MUST be explicitly defined by the formula profile.

### 9.2 Requirements

RP-I MUST NOT be interpreted as a direct measurement of:

- Intelligence
- Semantic complexity
- Reasoning correctness
- Reasoning depth
- Creativity
- Knowledge value

RP-I profiles MUST declare the interpretation of their output.

The initial profile MUST use explicitly normalized factors.

RP-I MUST remain experimental until supported by empirical calibration and validation.

### 9.3 Aggregation

RP-I MUST NOT be summed as an additive resource accounting balance under the default v0.1 profile.

An analytical aggregation method MAY be defined by a future profile.

Such a method MUST NOT be presented as an additive consumption ledger without a separately defined accounting basis.

---

## 10. RP-J — Reasoning Energy

### 10.1 Definition

RP-J represents an attributed physical energy quantity expressed in joules.

The theoretical energy relationship is:

```math
RP_J = \int_0^t P(\tau)\,d\tau
```

Where:

- `P`: power in watts
- `t`: elapsed time in seconds
- `RP_J`: energy in joules

### 10.2 Initial Calculation Model

RRAP v0.1 uses an externally supplied energy observation.

```math
RP_J = E_{observed}
```

The initial profile does not perform numerical integration of power samples.

### 10.3 Requirements

RP-J MUST identify its measurement state.

An energy observation MUST preserve its measurement or attribution boundary.

Measured and estimated energy MUST remain distinguishable.

Token counts MUST NOT be converted into energy without a documented estimation method.

Unknown energy consumption MUST NOT be represented as zero.

### 10.4 Aggregation

RP-J values MAY be aggregated when:

- The output unit is joule.
- The accounting scopes do not overlap.
- Energy attribution boundaries are compatible.
- Measurement states remain identifiable.

Measured, provider-reported, and estimated energy SHOULD be reported separately.

An aggregate containing multiple measurement states MUST disclose that fact.

---

## 11. Core Observation Model

RRAP defines a seven-dimensional resource observation vector.

```math
\mathbf{X}_{RP} = (T_i,T_o,T_r,L,C,G,E)
```

The vector is a heterogeneous observation tuple.

Its components MUST NOT be treated as quantities sharing a common physical dimension.

### 11.1 Core Metrics

| Field | Symbol | Unit | Value Type |
|---|---|---|---|
| input_tokens | T_i | token | Integer |
| visible_output_tokens | T_o | token | Integer |
| reasoning_tokens | T_r | token | Integer |
| latency_ms | L | ms | Decimal |
| tool_calls | C | count | Integer |
| accelerator_seconds | G | device-second | Decimal |
| energy_joule | E | J | Decimal |

All seven core metric fields MUST be represented in a conforming observation event.

An unavailable metric MUST be represented using the unknown measurement state.

### 11.2 Metric Constraints

Known resource values MUST be:

- Numeric
- Finite
- Non-negative
- Compatible with the declared metric type
- Expressed in the required unit

Token counts and tool call counts MUST be non-negative integers.

Decimal observations MUST be processed without binary floating-point approximation during normative accounting calculations.

NaN and infinity MUST NOT be accepted.

### 11.3 Accelerator Usage

Accelerator seconds represent attributed device usage over time.

```math
G = \sum_{i=1}^{n} d_i
```

Where `d_i` is the attributed usage duration, in seconds, of accelerator device `i`.

Accelerator seconds MUST NOT be interpreted as a hardware-independent measurement of computational work.

Device type, allocation method, and measurement scope SHOULD be preserved when available.

---

## 12. Measurement States

Every core observation MUST declare one of the following states.

| State | Meaning |
|---|---|
| measured | Directly measured within a declared boundary |
| provider_reported | Reported by an external execution provider |
| estimated | Derived using a documented estimation method |
| unknown | Unavailable or not observable |

### 12.1 Known Observation

```json
{
  "value": 1200,
  "state": "provider_reported",
  "unit": "token"
}
```

### 12.2 Unknown Observation

```json
{
  "value": null,
  "state": "unknown",
  "unit": "token"
}
```

### 12.3 Known Zero

```json
{
  "value": 0,
  "state": "measured",
  "unit": "count"
}
```

### 12.4 State Consistency

If the measurement state is `unknown`, the value MUST be `null`.

If the measurement state is not `unknown`, the value MUST be present and valid.

An estimated measurement MUST identify its estimation method.

An unknown measurement MUST NOT be silently converted into a measured zero.

### 12.5 Measurement Provenance

Observation records SHOULD preserve applicable provenance information, including:

- Measurement source
- Measurement method
- Provider reference
- Measurement boundary
- Attribution method
- Observation timestamp
- Estimation method

A measurement state describes the origin of a value.

It does not independently establish the accuracy or authenticity of that value.

---

## 13. Observation and Execution Boundaries

Every observation event MUST identify the execution scope to which its resource values apply.

An execution scope MAY represent:

- A single model request
- A tool invocation
- An agent task
- An agent session
- A multi-agent workflow
- An infrastructure execution interval

### 13.1 Execution Boundary

An execution boundary SHOULD identify:

- Execution identifier
- Parent execution identifier, where applicable
- Execution start
- Execution end, when available
- Resource attribution scope

### 13.2 Overlapping Observations

Parent and child execution events MAY describe overlapping resource consumption.

Such events MUST NOT be aggregated together when doing so would count the same resource consumption more than once.

Where non-overlap cannot be established, the implementation MUST reject the combined accounting operation or report the result as unavailable.

### 13.3 Resource Boundary Principle

A resource measurement MUST NOT claim a broader scope than its observation supports.

For example, accelerator energy MUST NOT automatically be represented as total data center energy.

---

## 14. Execution Outcome

Execution outcome and resource consumption MUST remain independent.

RRAP defines the following execution outcomes:

| Outcome | Meaning |
|---|---|
| success | Execution completed successfully |
| failed | Execution terminated unsuccessfully |
| cancelled | Execution was explicitly cancelled |
| incomplete | Execution has no confirmed completion |

Failed, cancelled, and incomplete executions MAY consume resources.

Observed consumption MUST NOT be discarded solely because the execution failed.

A final observation of an unsuccessful task MAY be recorded and accounted for.

An incomplete observation MUST identify the scope and interval actually observed.

---

## 15. Formula Profile Model

A formula profile defines an immutable calculation contract.

Each profile MUST identify:

- Profile identifier
- Profile version
- Indicator
- Classification
- Required input fields
- Expression
- Coefficients
- Arithmetic precision
- Output precision
- Rounding mode
- Missing-value policy
- Division-by-zero policy
- Output unit
- Aggregation policy
- Calibration scope

### 15.1 Initial Profile Registry

| Profile ID | Indicator | Classification |
|---|---|---|
| RP-E-001 | RP-E | Experimental |
| RP-I-001 | RP-I | Experimental |
| RP-J-001 | RP-J | Physical quantity |

The exact coefficients and expressions are defined by RP-FORMULA and the formula profile registry.

### 15.2 Profile Identity

A profile is uniquely identified by the combination of:

```text
profile_id + profile_version
```

Two profiles sharing the same identity MUST have identical canonical definitions.

A conflicting definition MUST be rejected.

### 15.3 Profile Immutability

Changes to any normative calculation property MUST result in a new profile version.

This includes changes to:

- Coefficients
- Expressions
- Input requirements
- Arithmetic precision
- Rounding rules
- Missing-value handling
- Output units
- Aggregation policies
- Calibration scope

Historical profiles MUST NOT be silently replaced.

---

## 16. Deterministic Calculation

A resource calculation is defined as:

```math
R = F_v(X)
```

Where:

- `X`: normalized input snapshot
- `F_v`: versioned formula profile
- `R`: calculation result

### 16.1 Determinism Principle

For identical normalized inputs and identical formula profiles:

```math
X_a = X_b \land F_a = F_b
\Rightarrow R_a = R_b
```

The result includes the numerical output, when available, and the calculation status.

Receipt identifiers and creation timestamps are not part of numerical determinism.

### 16.2 Arithmetic Requirements

Normative calculations MUST use deterministic decimal arithmetic.

Arithmetic precision, intermediate rounding behavior, and output rounding MUST be explicitly declared.

Implementations MUST NOT depend on implicit host-language floating-point behavior.

### 16.3 Allowed Operations

Formula evaluation MUST use explicitly permitted arithmetic operations.

The initial permitted operation family includes:

```text
add
subtract
multiply
divide
constant
field_reference
```

The precise expression representation is defined by RP-FORMULA.

Arbitrary executable code MUST NOT be accepted as a formula profile.

### 16.4 Arithmetic Safety

An arithmetic operation producing an invalid, non-finite, or out-of-range result MUST NOT produce a successful accounting result.

Division by zero MUST be handled by an explicit calculation policy.

Unhandled arithmetic exceptions MUST NOT be converted into zero consumption.

---

## 17. Missing-Value Handling

Formula profiles MUST declare how unavailable inputs affect calculation results.

RRAP recognizes three general handling strategies.

### 17.1 Strict

If any required input is unknown, the calculation result is unavailable.

```text
Required Input Missing
        |
        v
Unavailable Result
```

### 17.2 Partial

A profile MAY calculate a partial result from an explicitly supported subset of inputs.

The result MUST:

- Be identified as partial.
- Identify the omitted inputs.
- Preserve the measurement completeness information.
- Remain distinguishable from a complete calculation.

Partial results MUST NOT enter the standard complete accounting balance.

### 17.3 Explicit Substitution

A profile MAY define an explicit substitution value for analytical purposes.

Substitution MUST:

- Be documented in the profile.
- Be recorded in the calculation receipt.
- Preserve the original unknown measurement.
- Produce a result distinguishable from a fully observed result.

Substitution MUST NOT silently convert an unknown observation into a measured observation.

### 17.4 Default Policy

The initial RRAP profiles SHOULD use strict handling for required inputs.

Alternative handling strategies require an explicit profile definition.

---

## 18. Calculation Result States

RRAP defines the following calculation result states.

| State | Meaning |
|---|---|
| complete | Calculation completed using all required known inputs |
| partial | Calculation completed using a declared incomplete basis |
| unavailable | Required information or valid calculation conditions are unavailable |
| invalid | Input or profile violates mandatory requirements |

### 18.1 Complete Result

A complete result MUST contain a finite numerical value and its output unit.

The complete state indicates input completeness under the profile.

It does not imply that every input was directly measured.

### 18.2 Partial Result

A partial result MUST identify missing or substituted input fields.

A partial result MUST NOT be silently merged into a complete accounting balance.

### 18.3 Unavailable Result

An unavailable result MUST contain an explicit reason.

Its numerical result MUST be null.

### 18.4 Invalid Result

Invalid data MUST be rejected from accepted accounting records.

Implementations MAY preserve invalid attempts in a separate diagnostic log.

---

## 19. Calculation Receipts

A calculation receipt preserves the information required for calculation reproduction and integrity verification.

A receipt MUST identify:

- Receipt identifier
- Observation event identifier
- Observation record hash
- Normalized input snapshot
- Input snapshot hash
- Formula profile identifier
- Formula profile version
- Formula profile hash
- Calculation result state
- Calculation result
- Output unit
- Measurement completeness
- Substitution or omission information
- Receipt creation timestamp
- Receipt hash

A receipt MUST NOT require disclosure of private reasoning content.

Historical receipts MUST remain reproducible even after new formula profile versions are registered.

---

## 20. Audit Framework

RRAP distinguishes two primary audit operations.

### 20.1 Calculation Verification

A verifier MUST reproduce the recorded calculation using:

- Preserved normalized input
- Preserved formula profile
- Declared arithmetic rules

The reproduced result MUST be compared with the recorded result.

### 20.2 Integrity Verification

A verifier MUST calculate record hashes using the canonical representation defined by RP-AUDIT.

RRAP v0.1 uses SHA-256 for record integrity verification.

Hash verification MUST include the applicable:

- Observation record
- Input snapshot
- Formula profile
- Calculation receipt

A record's own hash field MUST be excluded from its hash preimage according to the canonicalization rules.

### 20.3 Observation Binding

The verifier MUST confirm that the normalized input snapshot corresponds to the referenced observation record under the declared normalization rules.

A mathematically correct calculation using unrelated or substituted inputs MUST NOT pass observation-binding verification.

### 20.4 Audit Outcomes

| Outcome | Meaning |
|---|---|
| verified | Required integrity and reproduction checks passed |
| rejected | A mandatory verification check failed |
| unavailable | Required verification information is unavailable |

Only a verified receipt MAY be admitted to the standard accounting ledger.

Calculation completeness and audit verification MUST remain separate properties.

An unavailable calculation MAY have a verified receipt documenting why calculation was unavailable.

### 20.5 Audit Limitations

A successful audit establishes consistency relative to the available records and declared calculation rules.

It does not independently establish:

- Observation authenticity
- Provider honesty
- Measurement hardware accuracy
- Scientific validity of a formula
- Identity of the record creator
- Protection against coordinated replacement of records and hashes

Stronger authenticity mechanisms are outside the mandatory scope of RRAP v0.1.

---

## 21. Resource Accounting Model

RRAP accounting uses an event-oriented, append-only model.

The logical record categories are:

```text
Observation Event
        |
        v
Calculation Receipt
        |
        v
Verification
        |
        v
Accounting Entry
        |
        v
Resource Projection
```

### 21.1 Accounting Admission

A standard additive accounting entry MUST reference:

- An accepted observation event
- A verified calculation receipt
- A complete calculation result
- An additive aggregation policy
- A declared accounting basis

Non-additive indicators MAY be preserved as analytical records.

They MUST NOT be inserted into an additive resource balance.

### 21.2 Accounting Basis

An accounting basis MUST identify:

- Accounting scope
- Indicator
- Output unit
- Formula profile identifier
- Formula profile version
- Formula profile hash
- Calibration scope

Aggregation MUST occur only between compatible accounting bases.

### 21.3 Duplicate Prevention

The same observation event MUST NOT be admitted more than once as an original consumption entry within the same accounting scope and accounting basis.

Generating a new receipt identifier MUST NOT permit duplicate consumption accounting.

Alternative calculations using different profile versions MAY coexist in separate accounting projections.

They MUST NOT be summed as independent consumption of the same underlying execution.

Duplicate prevention MUST also consider overlapping execution scopes.

---

## 22. Adjustment Model

Accepted original records MUST NOT be overwritten to correct accounting errors.

Corrections MUST use new adjustment entries.

```text
Original Entry
      |
      +--- Adjustment Entry
                 |
                 v
         Reconstructed Balance
```

### 22.1 Adjustment Requirements

An adjustment MUST:

- Have a unique identifier.
- Reference an existing accounting entry.
- Declare its adjustment reason.
- Preserve the accounting unit.
- Preserve the accounting basis.
- Identify its numerical effect.
- Preserve the historical record.

An adjustment MUST NOT reference itself.

An adjustment MUST NOT create a cyclic reference.

### 22.2 Signed Adjustments

An adjustment MAY contain a positive or negative accounting amount.

Negative adjustments represent corrections or reversals.

They MUST NOT be interpreted as negative physical resource consumption.

An adjustment MUST NOT cause the effective consumption associated with an original entry to become negative.

### 22.3 Historical Preservation

The original observation, formula profile, calculation receipt, and accounting entry MUST remain available after correction.

---

## 23. Resource Projection

A resource projection is a derived representation of accepted accounting records.

Examples include:

- Execution summaries
- Session summaries
- Agent summaries
- Daily summaries
- Formula-specific resource totals
- Measurement-state summaries

For a compatible additive accounting basis:

```math
B = \sum_{i=1}^{n} C_i
    + \sum_{j=1}^{m} A_j
```

Where:

- `B`: reconstructed resource balance
- `C_i`: original consumption entry
- `A_j`: signed adjustment entry

### 23.1 Projection Reconstruction

A projection MUST be reconstructable from preserved accounting records.

A derived summary MUST NOT be the sole source of accounting truth.

### 23.2 Projection Compatibility

A projection MUST preserve:

- Indicator identity
- Output unit
- Formula profile identity
- Calibration scope
- Accounting boundary
- Measurement-state information

Different accounting bases MUST remain separate.

### 23.3 Projection Replacement

Derived projections MAY be deleted, rebuilt, or replaced.

Original observations, accepted calculation receipts, and accounting entries MUST remain preserved.

---

## 24. Unit Separation

RRAP recognizes distinct accounting domains.

```text
Resource Consumption
        !=
Reasoning Quality
        !=
Knowledge Value
        !=
Monetary Value
        !=
Usage Rights
```

### 24.1 Resource Consumption

Represents observed or calculated expenditure of computational and operational resources.

### 24.2 Reasoning Quality

Represents properties such as correctness, reliability, or usefulness.

Reasoning quality requires separate evaluation methods.

### 24.3 Knowledge Value

Represents the potential or realized value of a knowledge asset.

Knowledge value is outside the RRAP core accounting domain.

### 24.4 Monetary Value

Represents financial pricing, expenditure, or settlement.

RRAP does not define monetary conversion rules.

### 24.5 Usage Rights

Represent permissions associated with access, reuse, redistribution, or training.

Resource expenditure MUST NOT automatically establish usage rights.

---

## 25. Normative Data Flow

```mermaid
flowchart TD
    A[Observation Event] --> B[Normalization]
    B --> C[Input Snapshot]
    D[Formula Profile] --> E[Calculation]
    C --> E
    E --> F[Calculation Receipt]
    F --> G[Audit Verification]
    G --> H{Verified?}
    H -->|No| I[Reject or Hold]
    H -->|Yes| J{Complete and Additive?}
    J -->|No| K[Analytical or Audit Record]
    J -->|Yes| L[Accounting Entry]
    M[Adjustment Entry] --> L
    L --> N[Resource Projection]
```

The accounting process MUST preserve traceability between all accepted records.

An implementation MUST NOT bypass mandatory verification before standard accounting admission.

---

## 26. Error Categories

RRAP defines the following common error categories.

| Error Code | Meaning |
|---|---|
| RRAP-E001 | Invalid observation |
| RRAP-E002 | Invalid measurement state |
| RRAP-E003 | Invalid or incompatible unit |
| RRAP-E004 | Unknown formula profile |
| RRAP-E005 | Formula profile identity conflict |
| RRAP-E006 | Missing required input |
| RRAP-E007 | Invalid arithmetic operation |
| RRAP-E008 | Calculation mismatch |
| RRAP-E009 | Hash mismatch |
| RRAP-E010 | Duplicate accounting entry |
| RRAP-E011 | Incompatible accounting basis |
| RRAP-E012 | Invalid adjustment |
| RRAP-E013 | Overlapping accounting scope |
| RRAP-E014 | Unsupported aggregation |
| RRAP-E015 | Observation binding mismatch |
| RRAP-E016 | Missing verification information |

Implementations MAY define additional error categories.

Error records SHOULD identify the affected record and the reason for failure.

A valid unavailable calculation MUST remain distinguishable from malformed or invalid input.

---

## 27. Time and Record Identity

### 27.1 Timestamps

Protocol timestamps MUST use an unambiguous UTC date-time representation.

Timestamps MUST include explicit UTC information.

An observation timestamp MUST NOT be interpreted as proof of the actual occurrence time without an appropriate trust mechanism.

### 27.2 Record Identifiers

Observation events, calculation receipts, and accounting entries MUST have unique identifiers within their respective record domains.

Identifiers MUST remain stable after record acceptance.

Identifiers MUST NOT be reused to represent unrelated records.

### 27.3 References

References between accepted records MUST be resolvable within the implementation's accounting or audit scope.

Unresolved mandatory references MUST prevent successful verification or accounting admission.

---

## 28. Privacy and Security

RRAP accounting SHOULD minimize sensitive data collection.

The following information is not required by the core protocol:

- Raw prompts
- Private chain-of-thought
- Model weights
- Credentials
- Authentication secrets
- Personal conversation content
- Proprietary model internals

Implementations SHOULD protect:

- Record integrity
- Formula profile integrity
- Access permissions
- Measurement provenance
- Sensitive execution metadata
- Historical accounting information

Append-only application behavior MUST NOT be presented as a guarantee of tamper-proof storage.

Hashes MUST NOT be presented as a substitute for authentication.

Deployment-specific storage protection, access control, and retention policies remain implementation responsibilities.

A deployment unable to preserve required audit records MUST disclose the resulting limitations on historical verification.

---

## 29. Conformance Requirements

RRAP defines four functional conformance areas.

| Area | Responsibility |
|---|---|
| RRAP-LOG | Observation conformance |
| RRAP-FORMULA | Calculation conformance |
| RRAP-AUDIT | Verification conformance |
| RRAP-LEDGER | Accounting conformance |

### 29.1 Observation Conformance

An observation-conforming implementation MUST:

- Represent all seven core metrics.
- Validate measurement states.
- Distinguish unknown values from zero.
- Preserve execution outcome.
- Reject invalid resource values.

### 29.2 Calculation Conformance

A calculation-conforming implementation MUST:

- Resolve immutable formula profiles.
- Apply deterministic decimal arithmetic.
- Preserve calculation profile identity.
- Handle missing values explicitly.
- Handle invalid arithmetic safely.
- Produce reproducible calculation results.

### 29.3 Audit Conformance

An audit-conforming implementation MUST:

- Reproduce recorded calculations.
- Verify required record hashes.
- Verify observation binding.
- Detect calculation mismatches.
- Detect record integrity failures.
- Preserve explicit audit outcomes.

### 29.4 Accounting Conformance

An accounting-conforming implementation MUST:

- Require verified receipts.
- Reject duplicate original consumption entries.
- Prevent overlapping resource accounting.
- Preserve compatible accounting bases.
- Support append-only adjustments.
- Reconstruct resource projections.
- Reject invalid aggregation.

### 29.5 Full Conformance

An implementation MAY claim full RRAP v0.1 conformance only when all four functional areas satisfy their mandatory requirements.

Partial implementations MUST identify the supported areas.

Passing the reference test suite alone does not establish complete conformance.

---

## 30. Validation Matrix

The following tests define the minimum planned validation coverage for the reference implementation.

| Test ID | Requirement | Expected Result |
|---|---|---|
| T-001 | Structural validation | PASS |
| T-002 | Deterministic recalculation | PASS |
| T-003 | Historical profile reproduction | PASS |
| T-004 | Unknown versus zero distinction | PASS |
| T-005 | Failed execution accounting | PASS |
| T-006 | Adjustment-based reconstruction | PASS |
| T-007 | Duplicate accounting detection | REJECT |
| T-008 | Tampered receipt detection | REJECT |
| T-009 | Invalid observation detection | REJECT |
| T-010 | Incompatible unit detection | REJECT |
| T-011 | Safe division-by-zero handling | PASS |
| T-012 | Projection reconstruction | PASS |

### 30.1 Additional Semantic Coverage

The test suite SHOULD also cover:

- Overlapping token categories
- Overlapping execution scopes
- Formula profile identity conflicts
- Missing required inputs
- Non-additive indicator accounting
- Invalid adjustment references
- Negative effective consumption
- Observation binding mismatches

### 30.2 Expected Outcomes

PASS indicates an expected successful validation or safe handling outcome.

REJECT indicates an expected rejection of invalid data or an invalid accounting operation.

A rejection test passes when the invalid operation is correctly rejected.

The validation matrix defines planned requirements rather than completed test execution results.

---

## 31. Reference Implementation

The planned reference implementation consists of:

- JSON data schemas
- Formula profile registry
- Valid and invalid examples
- Python validator
- Accounting tests
- GitHub Actions workflow
- PostgreSQL reference design

The protocol itself MUST remain independent of implementation language and database product.

The Python validator SHOULD use the standard library wherever practical.

A semantic validator MUST NOT claim complete JSON Schema standards conformance unless such conformance has been separately established.

PostgreSQL files MUST be treated as reference designs until execution testing has been completed.

---

## 32. External Protocol Integration

RRAP is designed to complement other reasoning and knowledge infrastructure protocols.

| Protocol | Responsibility |
|---|---|
| RRG | Resource governance |
| RTP | Reasoning classification |
| RZIP | Reasoning reuse |
| Sentinel | Anomaly observation |
| Reasoning Topology Lab | Reasoning topology evaluation |
| Structural DNA | Structural continuity |
| SAP | Structural asset registration |
| KTP | Knowledge transit permissions |
| GEAN | Economic and contribution circulation |
| Royalty OS | Value return and royalty distribution |

External protocols MAY reference RRAP observation records, calculation receipts, and resource summaries.

External systems MUST NOT reinterpret resource consumption as financial value without an explicitly defined conversion or valuation mechanism.

RRAP v0.1 conformance MUST NOT depend on the availability of these external protocols.

---

## 33. Extension Policy

Future extensions MAY introduce:

- Resource estimation
- Resource budgets
- Resource delegation
- Cross-platform calibration
- Comparative resource savings
- Signed observation receipts
- External integrity anchoring
- Provider-specific adapters
- Knowledge circulation interfaces

Extensions MUST preserve the eight invariant design principles unless an explicit major protocol revision establishes a different design contract.

Extensions MUST NOT silently modify the interpretation of historical accounting records.

---

## 34. Known Limitations

RRAP v0.1 has the following known limitations:

- Incomplete provider telemetry
- Provider-specific token semantics
- Experimental RP-E coefficients
- Experimental RP-I factors
- Uncalibrated cross-platform comparisons
- Hardware-dependent resource measurements
- Energy attribution uncertainty
- Limited observation authenticity verification
- No mandatory digital signature mechanism
- No production-scale validation

Deterministic calculation does not establish scientific validity.

Hash verification does not establish measurement authenticity.

Resource observation does not establish reasoning quality.

These limitations MUST remain visible in implementations and experimental evaluations.

---

## 35. Specification Governance

The following elements constitute the structural foundation of RRAP:

```text
Invariant Principles
        |
        v
Observation Contract
        |
        v
Calculation Contract
        |
        v
Verification Contract
        |
        v
Accounting Contract
```

Protocol revisions SHOULD preserve historical interpretability.

Formula profile changes MUST be managed independently from protocol revisions whenever possible.

Implementation changes MUST NOT silently alter accepted normative calculation behavior.

Experimental findings SHOULD guide future calibration and specification development.

---

## 36. Final Design Declaration

RRAP separates intelligence from the resources consumed by intelligence.

Humans define purposes, priorities, and resource boundaries.

AI systems perform reasoning within authorized boundaries.

Infrastructure provides observable resource information.

Calculation systems transform observations into reproducible indicators.

Auditing systems verify calculation consistency.

Accounting systems preserve resource expenditure and historical adjustments.

RRAP does not seek to maximize intelligence without limits.

It seeks to establish a measurable and accountable foundation for resource-aware intelligence.

> Observe before calculating.
>
> Calculate before accounting.
>
> Verify before trusting.
>
> Preserve before correcting.
>
> Separate resources from value.

**Reasoning resources should become accountable before they become autonomous.**

---

End of RRAP v0.1 Core Specification.
