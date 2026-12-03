
# Reasoning Resource Accounting Protocol (RRAP)

> Measure reasoning resources before attempting to maximize them.

**Version:** v0.1  
**Target Release:** v0.1.0  
**Status:** Experimental Specification  
**Category:** Reasoning Infrastructure / Resource Accounting / AI Governance

---

## 1. Overview

The Reasoning Resource Accounting Protocol (RRAP) is a model-independent protocol for observing, calculating, recording, reproducing, and auditing AI reasoning resource consumption.

RRAP aims to establish a shared resource language between:

- Humans
- AI systems
- Autonomous agents
- Infrastructure providers
- Resource governance systems
- Auditing systems

Modern AI systems provide outputs while exposing only limited information about the resources consumed during execution.

RRAP addresses this gap through observable measurements, versioned calculation profiles, reproducible calculation receipts, and append-only accounting records.

RRAP does not require access to private chain-of-thought, hidden model states, model weights, or proprietary reasoning mechanisms.

Its purpose is not to expose internal reasoning, but to make resource accounting externally verifiable.

---

## 2. Motivation

Traditional AI interaction:

```text
Human
  |
  v
Input
  |
  v
+----------------------+
|      Black Box       |
| Reasoning / Search   |
| Verification / Tools |
+----------------------+
  |
  v
Output
```

The user receives an answer but may have limited visibility into:

- Resource consumption
- Reasoning activity
- Computational expenditure
- Tool usage
- Energy consumption
- Resource savings
- Accounting methodology

RRAP introduces a shared accounting layer.

```text
Human
  |
  | Purpose / Constraints
  v
Reasoning Resource Language
  |
  v
AI / Agent / Infrastructure
  |
  v
Observable Resource Events
  |
  v
RRAP
  |
  +-- Observation
  +-- Calculation
  +-- Verification
  +-- Accounting
  |
  v
Auditable Resource Records
```

The long-term objective is to support resource-aware collaboration between humans and AI.

---

## 3. Design Objectives

RRAP v0.1 focuses on four capabilities:

1. Observation
2. Calculation
3. Reproduction
4. Audit

The protocol separates resource observation from resource evaluation and accounting.

Calculation rules may evolve without modifying historical observations.

---

## 4. Core Principles

The following eight principles constitute the invariant design core of RRAP.

| ID | Principle | Definition |
|---|---|---|
| P-001 | Observable | Use externally observable or explicitly reported resource information. |
| P-002 | Model Independent | Avoid dependency on a specific AI model, provider, or computing device. |
| P-003 | Deterministic | Identical normalized inputs and calculation rules produce identical results. |
| P-004 | Reproducible | Authorized third parties can reproduce calculations from preserved records. |
| P-005 | Versioned | Calculation profiles and their historical versions are preserved. |
| P-006 | Append Only | Original observations and accounting records are not overwritten. |
| P-007 | Auditable | Calculation integrity and record consistency can be verified. |
| P-008 | Unit Separation | Resource consumption, knowledge value, and usage rights remain separate. |

Model independence does not imply automatic numerical equivalence between different models or providers.

Cross-platform comparability requires explicit calibration.

---

## 5. Protocol Architecture

RRAP consists of four logical subprotocols.

```text
RRAP
 |
 +-- RP-LOG
 |     Observation Protocol
 |
 +-- RP-FORMULA
 |     Calculation Protocol
 |
 +-- RP-AUDIT
 |     Verification Protocol
 |
 +-- RP-LEDGER
       Accounting Protocol
```

| Subprotocol | Responsibility |
|---|---|
| RP-LOG | Records observable resource events and measurement metadata. |
| RP-FORMULA | Defines versioned calculation rules and arithmetic behavior. |
| RP-AUDIT | Verifies calculation receipts, reproduction, and record integrity. |
| RP-LEDGER | Records consumption, aggregation, and accounting adjustments. |

Each subprotocol has a distinct responsibility.

Observation records remain independent of calculation profiles and accounting projections.

---

## 6. Reasoning Point (RP)

Reasoning Point (RP) is a proposed family of resource accounting and analytical indicators.

RP is intended to provide a shared vocabulary for human-AI resource management.

RRAP does not define RP as a universally calibrated physical unit in v0.1.

### 6.1 Indicator Family

| Indicator | Name | Purpose | v0.1 Scope |
|---|---|---|---|
| RP-E | Empirical Resource Index | Additive resource accounting | Core |
| RP-I | Reasoning Intensity Index | Experimental activity analysis | Core |
| RP-J | Reasoning Energy | Physical energy accounting | Core |
| RP-S | Reasoning Saving | Resource saving evaluation | Future |
| RP-Q | Reasoning Quote | Pre-execution estimation | Future |
| RP-B | Reasoning Budget | Authorized resource budget | Future |
| RP-A | Reasoning Actual | Actual resource expenditure against a budget | Future |

RP indicators are not automatically interchangeable.

Every calculated indicator must identify its calculation profile and profile version.

---

## 7. Calculation Models

### 7.1 RP-E: Empirical Resource Index

RP-E is an additive resource accounting index.

```math
RP_E = w_i T_i + w_o T_o + w_r T_r + \sum_{k=1}^{n} c_k
```

Where:

- `T_i` represents input tokens.
- `T_o` represents visible output tokens.
- `T_r` represents separately reported reasoning tokens.
- `w_i`, `w_o`, and `w_r` represent profile-defined weights.
- `c_k` represents profile-defined additional resource contributions.

RP-E supports aggregation within compatible accounting profiles.

Token categories must have explicitly defined accounting semantics.

Overlapping token categories must not be counted more than once.

RP-E is an experimental accounting index, not a physical energy measurement.

---

### 7.2 RP-I: Reasoning Intensity Index

RP-I is an experimental multiplicative indicator.

```math
RP_I = TC \times CF \times TF \times DF
```

Where:

- `TC` represents a token-related activity factor.
- `CF` represents a computational activity factor.
- `TF` represents a temporal activity factor.
- `DF` represents a profile-defined activity factor.

The exact meanings, normalization methods, and calculation rules are defined by the associated formula profile.

RP-I does not directly measure intelligence, semantic complexity, or reasoning quality.

RP-I is primarily intended for experimental analysis.

It must not be treated as an additive accounting balance unless an explicit aggregation rule is defined.

---

### 7.3 RP-J: Reasoning Energy

RP-J represents physical energy consumption expressed in joules.

```math
RP_J = \int_0^t P(\tau)\,d\tau
```

Where:

- `P` represents power consumption in watts.
- `t` represents elapsed time in seconds.

```text
1 joule = 1 watt-second
```

The initial RP-J profile uses an externally supplied energy observation.

RRAP v0.1 does not require direct power sampling or numerical integration.

Measurement boundaries and attribution methods must be explicitly documented.

Measured energy and estimated energy must remain distinguishable.

RP-J must not be inferred from token counts without an explicitly documented estimation profile.

---

## 8. Core Observation Vector

RRAP defines seven core observation fields.

```math
\mathbf{X}_{RP} = (T_i, T_o, T_r, L, C, G, E)
```

| Field | Description | Unit |
|---|---|---|
| input_tokens | Input token count | token |
| visible_output_tokens | Visible output token count | token |
| reasoning_tokens | Separately reported reasoning token count | token |
| latency_ms | Execution latency | millisecond |
| tool_calls | Tool invocation count | count |
| accelerator_seconds | Attributed accelerator usage | device-second |
| energy_joule | Attributed energy consumption | joule |

Observation fields do not imply that every provider exposes every metric.

---

## 9. Measurement States

Every resource observation must have an explicit measurement state.

| State | Meaning |
|---|---|
| measured | Directly measured within a declared measurement boundary. |
| provider_reported | Reported by a provider or execution platform. |
| estimated | Derived using a documented estimation method. |
| unknown | Unavailable or not observable. |

Unknown observations must use `null`.

Unknown values must never be silently converted into zero.

```json
{
  "reasoning_tokens": {
    "value": null,
    "state": "unknown",
    "unit": "token"
  }
}
```

A measured zero is a valid observation.

```json
{
  "tool_calls": {
    "value": 0,
    "state": "measured",
    "unit": "count"
  }
}
```

Measurement sources, scope, attribution, and estimation methods must be preserved where applicable.

---

## 10. Observation Event Lifecycle

RRAP records resource consumption independently of execution success.

An execution may:

- Complete successfully.
- Fail during execution.
- Be cancelled.
- Remain incomplete.

Failed or cancelled executions may still consume resources.

Such resource consumption must not be discarded solely because the intended task was unsuccessful.

Execution outcome and resource measurement state are independent properties.

---

## 11. Formula Profiles

Calculation rules are defined through immutable, versioned formula profiles.

Initial profiles:

| Profile ID | Indicator | Classification |
|---|---|---|
| RP-E-001 | RP-E | Experimental |
| RP-I-001 | RP-I | Experimental |
| RP-J-001 | RP-J | Physical quantity |

Each profile defines:

- Profile identifier
- Profile version
- Indicator type
- Input requirements
- Calculation expression
- Coefficients
- Allowed arithmetic operators
- Decimal precision
- Rounding method
- Missing-value policy
- Division-by-zero policy
- Output unit
- Aggregation policy
- Calibration scope

Formula profiles must not execute arbitrary code.

Profile evaluation must use explicitly permitted operations and deterministic decimal arithmetic.

Historical profile versions must remain available for reproduction.

---

## 12. Calculation Receipts

A calculation receipt records the relationship between:

- Original observation event
- Normalized input snapshot
- Formula profile
- Formula profile version
- Calculation result
- Result status
- Measurement completeness
- Record hashes

```text
Observation Event
       |
       v
Normalized Input
       |
       +---- Formula Profile
       |
       v
Deterministic Calculation
       |
       v
Calculation Receipt
```

Calculation receipts provide the information necessary to reproduce a resource calculation without requiring access to private model internals.

When required observations are unavailable, the calculation must return an explicit unavailable or incomplete result according to its profile.

It must not silently produce a misleading complete result.

---

## 13. Audit Model

RRAP defines two primary audit operations.

### 13.1 Recalculation

The verifier reproduces a calculation using:

- Preserved normalized inputs
- Preserved formula profile
- Declared arithmetic rules

The reproduced result is compared with the recorded result.

### 13.2 Integrity Verification

The verifier compares recorded hashes against hashes calculated from the corresponding canonical records.

```text
Recorded Receipt
       |
       +-- Recalculate Result
       |
       +-- Verify Input Hash
       |
       +-- Verify Profile Hash
       |
       +-- Verify Receipt Hash
       |
       v
Audit Result
```

Hash verification alone does not establish:

- Authenticity of the original observation
- Accuracy of measurement hardware
- Trustworthiness of a provider
- Identity of the record creator
- Protection against coordinated replacement of records and hashes

Digital signatures and external anchoring are outside the mandatory scope of v0.1.

---

## 14. Resource Ledger

RP-LEDGER defines append-only resource accounting records.

The ledger separates:

1. Original observation events
2. Calculation receipts
3. Accounting entries
4. Adjustment entries
5. Reconstructed summaries

```text
Observation
     |
     v
Calculation Receipt
     |
     v
Ledger Entry
     |
     +---- Adjustment Entry
     |
     v
Resource Projection
```

Original records must not be overwritten to correct accounting errors.

Corrections are represented through new adjustment events referencing existing records.

Duplicate accounting of the same resource event within the same accounting basis must be prevented.

Alternative calculations using different profiles may coexist, but must not be silently combined.

---

## 15. Accounting Unit Separation

RRAP distinguishes three domains.

```text
Resource Consumption
        !=
Knowledge Value
        !=
Usage Rights
```

Resource expenditure does not automatically determine knowledge value.

A computationally expensive answer is not necessarily more valuable than a computationally inexpensive answer.

Likewise, access to a knowledge asset does not automatically grant permission to reuse, redistribute, or train AI systems on that asset.

RRAP provides resource accounting information.

Knowledge valuation, licensing, economic settlement, and royalty distribution remain separate responsibilities.

---

## 16. Accounting Data Flow

```mermaid
flowchart TD
    A[Observation Event] --> B[Normalization]
    B --> C[Input Snapshot]
    D[Formula Profile] --> E[Deterministic Calculation]
    C --> E
    E --> F[Calculation Receipt]
    F --> G[Audit Verification]
    G --> H[Resource Ledger]
    H --> I[Resource Summary]
    J[Adjustment Event] --> H
```

The resource summary is a derived projection.

It must be reconstructable from preserved accounting records.

Resource aggregation must respect indicator type, unit, profile compatibility, measurement scope, and accounting boundaries.

---

## 17. Repository Structure

The planned v0.1 repository structure is:

```text
reasoning-resource-accounting-protocol/
|
|-- README.md
|-- CHANGELOG.md
|
|-- specs/
|   |-- rrap-v0.1.md
|   |-- rp-log-v0.1.md
|   |-- rp-formula-v0.1.md
|   |-- rp-audit-v0.1.md
|   `-- rp-ledger-v0.1.md
|
|-- schemas/
|   |-- reasoning-event.schema.json
|   |-- formula-profile.schema.json
|   |-- calculation-receipt.schema.json
|   `-- ledger-event.schema.json
|
|-- registry/
|   `-- formula-profiles.json
|
|-- examples/
|   |-- basic-event.json
|   |-- agent-event.json
|   |-- unknown-resource.json
|   |-- failed-event.json
|   |-- calculation-receipt.json
|   |-- formula-version-change.json
|   |-- ledger-adjustment.json
|   |-- duplicate-event.json
|   |-- tampered-receipt.json
|   `-- invalid-event.json
|
|-- sql/
|   |-- schema.sql
|   |-- views.sql
|   `-- audit-protection.sql
|
|-- scripts/
|   `-- validate.py
|
|-- tests/
|   `-- test_accounting.py
|
`-- .github/
    `-- workflows/
        `-- validate.yml
```

The protocol is database-independent.

PostgreSQL files are planned reference designs and must not be considered production-ready until execution testing has been completed.

---

## 18. Validation Matrix

The initial release targets the following validation requirements.

| ID | Validation | Expected Result |
|---|---|---|
| T-001 | Structural validation | PASS |
| T-002 | Deterministic recalculation | PASS |
| T-003 | Historical formula reproduction | PASS |
| T-004 | Unknown versus zero distinction | PASS |
| T-005 | Failed execution accounting | PASS |
| T-006 | Adjustment-based recalculation | PASS |
| T-007 | Duplicate accounting detection | REJECT |
| T-008 | Tampered receipt detection | REJECT |
| T-009 | Invalid observation detection | REJECT |
| T-010 | Incompatible accounting unit detection | REJECT |
| T-011 | Safe division-by-zero handling | PASS |
| T-012 | Projection reconstruction | PASS |

PASS and REJECT describe expected validation outcomes.

They do not indicate completed test execution.

A negative test passes when the validator correctly rejects invalid data.

---

## 19. Planned Validation Commands

The reference validator is intended to use the Python standard library wherever practical.

```bash
python scripts/validate.py
```

Accounting tests:

```bash
python -m unittest discover -s tests -v
```

The initial validation workflow will check structural and semantic requirements, deterministic calculations, and accounting consistency.

Complete JSON Schema standards conformance is not implied by a standard-library semantic validator.

---

## 20. Protocol Ecosystem

RRAP is designed to complement existing reasoning and knowledge infrastructure protocols.

| Protocol | Potential Integration |
|---|---|
| RRG | Resource budgeting and governance |
| RTP | Resource analysis by reasoning taxonomy |
| RZIP | Reasoning reuse and resource savings |
| Sentinel | Abnormal resource consumption detection |
| Reasoning Topology Lab | Resource efficiency across reasoning paths |
| Structural DNA | Calculation structure and continuity |
| SAP | Registration of structural knowledge assets |
| KTP | Knowledge transit and usage permissions |
| GEAN | Structural capital and economic circulation |
| WIO / Royalty OS | Contribution recognition and value return |

```text
Human Intent
     |
     v
RRG ---- Resource Governance
     |
     v
RTP ---- Reasoning Classification
     |
     v
RRAP --- Resource Accounting
     |
     +---- Sentinel
     |
     +---- RZIP
     |
     +---- Reasoning Topology Lab
     |
     v
Knowledge and Structural Assets
     |
     +---- SAP
     +---- KTP
     +---- GEAN
     +---- Royalty OS
```

These relationships describe architectural integration opportunities.

Direct interoperability is not required for RRAP v0.1 conformance.

---

## 21. Development Roadmap

| Version | Focus |
|---|---|
| v0.1 | Observation, calculation, reproduction, and audit |
| v0.2 | Reasoning Quote |
| v0.3 | Reasoning Budget |
| v0.4 | Resource delegation and agent negotiation |
| v0.5 | Cross-platform calibration |
| v0.6 | Reasoning resource savings |
| v0.7 | Knowledge circulation integration |
| v1.0 | Stable reasoning resource accounting specification |

The roadmap is provisional and subject to experimental evidence.

---

## 22. Scope Boundaries

RRAP v0.1 does not attempt to establish:

- A universal measurement of intelligence
- A universal measurement of reasoning quality
- A universally calibrated RP unit
- Automatic monetary pricing
- Financial settlement
- Autonomous resource purchasing
- Mandatory digital signatures
- Distributed ledger infrastructure
- Production provider integrations
- Access to private chain-of-thought
- Automated budget enforcement

RRAP is a resource accounting protocol.

It is not an intelligence ranking system, payment network, or autonomous governance platform.

---

## 23. Privacy and Security

Resource accounting records should minimize sensitive information.

Raw prompts, private reasoning content, credentials, personal information, and proprietary model internals are not required for RRAP accounting.

Implementations should protect:

- Observation integrity
- Formula profile integrity
- Accounting record integrity
- Access permissions
- Sensitive metadata
- Measurement provenance

Append-only application behavior does not guarantee physical immutability or tamper-proof storage.

Storage protection and external trust mechanisms are deployment responsibilities.

---

## 24. Limitations

RRAP v0.1 is an experimental protocol.

Known limitations include:

- Incomplete provider telemetry
- Inconsistent token accounting semantics
- Uncalibrated cross-model comparisons
- Experimental RP-E coefficients
- Experimental RP-I factors
- Energy attribution uncertainty
- Limited observation authenticity verification
- Absence of production-scale validation

Reproducibility of a calculation does not establish the scientific validity of its formula.

Experimental profiles require empirical calibration and evaluation.

---

## 25. Design Philosophy

> Intelligence should not merely be expanded.
>
> Its resources should be observed, measured, regulated,
> conserved, and circulated.

Humans define purposes, priorities, and resource boundaries.

AI systems allocate resources within authorized boundaries.

Infrastructure provides observations and accounting records.

Auditing systems verify calculation reproducibility and record consistency.

RRAP aims to provide the measurement foundation for this collaboration.

---

## 26. License

License selection is pending.

Public availability of this repository does not by itself grant unrestricted reuse or redistribution rights.

---

## 27. Project Status

```text
Protocol Design        : In Progress
Observation Model      : Planned
Formula Profiles       : Planned
Audit Model            : Planned
Resource Ledger        : Planned
JSON Schemas           : Planned
Reference Validator    : Planned
PostgreSQL Reference   : Planned
Accounting Tests       : Planned
GitHub Actions         : Pending
Release v0.1.0         : Pending
```

---

## Final Declaration

RRAP does not seek to measure intelligence itself.

It seeks to make the resources consumed by intelligence observable, reproducible, and auditable.

The objective is not maximum intelligence at unlimited cost.

The objective is resource-aware intelligence within observable and accountable boundaries.

**Reasoning resources should become accountable before they become autonomous.**
