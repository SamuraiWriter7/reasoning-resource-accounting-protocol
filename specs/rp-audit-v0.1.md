
# Reasoning Resource Audit Protocol

## RP-AUDIT v0.1 — Audit Specification

| Property | Value |
|---|---|
| Specification | RP-AUDIT |
| Parent Protocol | RRAP |
| Version | 0.1 |
| Target Release | v0.1.0 |
| Status | Experimental |
| Category | Resource Verification and Audit |
| Dependencies | RRAP Core v0.1, RP-LOG v0.1, RP-FORMULA v0.1 |
| Input | Observation, Formula Profile, Calculation Receipt |
| Output | Audit Result |
| Hash Algorithm | SHA-256 |
| Canonicalization | RP-CANON-001 |

---

## 1. Abstract

The Reasoning Resource Audit Protocol (RP-AUDIT) defines a deterministic framework for verifying reasoning resource calculations and the integrity of their associated records.

RP-AUDIT is the verification layer of the Reasoning Resource Accounting Protocol (RRAP).

The protocol establishes procedures for:

- Canonical record representation
- Record hashing
- Observation binding
- Formula profile verification
- Calculation reproduction
- Measurement completeness verification
- Calculation receipt validation
- Audit outcome classification
- Historical verification

RP-AUDIT does not require access to private chain-of-thought, model weights, hidden states, or proprietary reasoning mechanisms.

Its purpose is to verify resource accounting records rather than internal reasoning processes.

---

## 2. Normative Terminology

- MUST: Mandatory requirement.
- MUST NOT: Mandatory prohibition.
- SHOULD: Recommended behavior.
- SHOULD NOT: Discouraged behavior.
- MAY: Optional behavior.

Implementations claiming RP-AUDIT v0.1 conformance MUST satisfy all applicable mandatory requirements of:

- RRAP Core v0.1
- RP-LOG v0.1
- RP-FORMULA v0.1
- This specification

---

## 3. Design Objectives

RP-AUDIT establishes the following objectives:

1. Deterministic record canonicalization.
2. Reproducible resource calculations.
3. Explicit observation binding.
4. Immutable formula profile verification.
5. Detection of record inconsistencies.
6. Historical calculation verification.
7. Independent audit execution.
8. Explicit audit outcomes.
9. Separation of integrity and authenticity.
10. Minimal disclosure of private information.

A successful audit MUST NOT be interpreted as proof of reasoning correctness or intelligence quality.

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
   +-- Canonicalization
   +-- Hash Verification
   +-- Observation Binding
   +-- Profile Verification
   +-- Recalculation
   +-- Completeness Verification
   |
   v
Audit Result
   |
   v
RP-LEDGER
```

RP-AUDIT MUST NOT modify accepted observations or formula profiles.

RP-AUDIT MUST NOT directly modify accounting balances.

Ledger admission remains the responsibility of RP-LEDGER.

---

## 5. Audit Principles

### AUDIT-P001 — Reproducibility

A recorded calculation MUST be reproducible from its preserved observation and formula profile.

### AUDIT-P002 — Deterministic Representation

Equivalent accepted record representations MUST produce identical canonical bytes under the same canonicalization version.

### AUDIT-P003 — Explicit Binding

A calculation receipt MUST be bound to its original observation and formula profile.

### AUDIT-P004 — Historical Preservation

Historical observations, formula profiles, and accepted calculation receipts MUST remain available for verification.

### AUDIT-P005 — Independent Verification

Verification MUST NOT require rerunning the original AI reasoning task.

### AUDIT-P006 — Explicit Failure

Verification failures MUST be reported explicitly.

Missing verification information MUST NOT be treated as successful verification.

### AUDIT-P007 — Trust Separation

Integrity verification, calculation reproduction, and observation authenticity MUST remain distinct.

### AUDIT-P008 — Minimal Disclosure

Audit procedures MUST NOT require private reasoning content.

---

## 6. Audit Trust Model

RP-AUDIT distinguishes three verification domains.

| Domain | Meaning | v0.1 Scope |
|---|---|---|
| Integrity | Consistency between records and their expected hashes | Core |
| Reproducibility | Ability to reproduce a declared calculation | Core |
| Authenticity | Verification of record origin and measurement truthfulness | External |

A verified calculation does not independently establish that its original observations are truthful.

A valid hash does not independently authenticate the record creator.

A reproducible formula does not establish scientific validity.

---

## 7. Auditable Record Types

RP-AUDIT defines four primary record categories.

| Record | Origin |
|---|---|
| Observation Event | RP-LOG |
| Normalized Input Snapshot | RP-FORMULA |
| Formula Profile | RP-FORMULA |
| Calculation Receipt | RP-AUDIT |

All four record categories MUST support deterministic canonicalization.

Historical records MUST remain interpretable according to their declared protocol and canonicalization versions.

---

## 8. Calculation Receipt

A Calculation Receipt is a structured record describing the relationship between:

- An original observation
- A normalized input snapshot
- An immutable formula profile
- A calculation result
- Measurement completeness
- Record integrity hashes

```text
Observation Event
       |
       +---- Observation Hash
       |
       v
Normalized Input Snapshot
       |
       +---- Input Snapshot Hash
       |
       v
Formula Profile
       |
       +---- Formula Profile Hash
       |
       v
Calculation Result
       |
       v
Calculation Receipt
       |
       +---- Receipt Hash
```

A calculation receipt is not a digital signature.

A receipt hash is not proof of authenticated authorship.

---

## 9. Calculation Receipt Fields

Every calculation receipt MUST contain the following fields.

| Field | Type | Required |
|---|---|---|
| protocol | string | Yes |
| version | string | Yes |
| receipt_id | string | Yes |
| created_at | UTC timestamp | Yes |
| observation_event_id | string | Yes |
| observation_hash | string | Yes |
| normalization_version | string | Yes |
| input_snapshot | object | Yes |
| input_snapshot_hash | string | Yes |
| profile_id | string | Yes |
| profile_version | string | Yes |
| profile_hash | string | Yes |
| indicator | string | Yes |
| status | string | Yes |
| result | decimal string or null | Yes |
| output_unit | string | Yes |
| reason | string or null | Yes |
| aggregation_policy | string | Yes |
| calibration_scope | object | Yes |
| measurement_completeness | object | Yes |
| omitted_fields | array | Yes |
| substitutions | object | Yes |
| canonicalization | string | Yes |
| hash_algorithm | string | Yes |
| receipt_hash | string | Yes |

The normative machine-readable representation is defined by:

`schemas/calculation-receipt.schema.json`

---

## 10. Receipt Identity

Every receipt MUST have a unique identifier.

Example:

```json
{
  "receipt_id": "receipt-001"
}
```

Receipt identifiers MUST remain stable after acceptance.

An identifier MUST NOT be reused for unrelated receipt content.

Multiple receipts MAY describe the same observation and profile.

Multiple receipts MUST NOT automatically authorize multiple accounting entries for the same resource consumption.

Duplicate accounting prevention remains the responsibility of RP-LEDGER.

---

## 11. Receipt Protocol Identity

Every receipt MUST declare its protocol identity.

```json
{
  "protocol": "RP-AUDIT",
  "version": "0.1"
}
```

Unsupported protocol versions MUST NOT be silently interpreted as supported versions.

---

## 12. Observation Binding

Every receipt MUST identify the observation from which its calculation was derived.

```json
{
  "observation_event_id": "evt-001",
  "observation_hash": "sha256:<64-lowercase-hex-characters>"
}
```

The hash shown above is a notation placeholder, not a valid fixture value.

The verifier MUST establish that:

1. The referenced observation exists.
2. The observation identifier matches.
3. The observation satisfies applicable RP-LOG validation.
4. The canonical observation hash matches.
5. The normalized input snapshot corresponds to that observation.

A receipt MUST NOT pass verification merely because its numerical result is mathematically correct.

The result MUST be derived from the referenced observation.

---

## 13. Formula Profile Binding

Every receipt MUST identify its exact formula profile.

```json
{
  "profile_id": "RP-E-001",
  "profile_version": "1.0.0",
  "profile_hash": "sha256:<64-lowercase-hex-characters>"
}
```

The verifier MUST establish that:

- The referenced profile exists.
- The profile identifier matches.
- The profile version matches.
- The profile definition satisfies RP-FORMULA.
- The canonical profile hash matches.

The verifier MUST NOT automatically substitute the latest profile version.

Historical verification MUST use the exact profile referenced by the receipt.

---

## 14. Normalized Input Snapshot

The normalized input snapshot preserves the exact input basis used during calculation.

The initial normalization version is:

```text
RP-NORM-001
```

The snapshot MUST contain:

| Field | Type |
|---|---|
| normalization_version | string |
| observation_event_id | string |
| inputs | object |
| effective_boundaries | object |
| effective_provenance | object |
| measurement_semantics | object |

Only inputs required by the active formula profile MUST appear in the inputs object.

The effective_boundaries and effective_provenance objects MUST contain corresponding entries for every required input.

The complete event-level measurement_semantics object MUST be preserved.

---

## 15. Snapshot Construction

RP-NORM-001 defines the following deterministic snapshot construction procedure.

For every required input declared by the profile:

1. Resolve the corresponding RP-LOG metric.
2. Copy its value.
3. Copy its measurement state.
4. Copy its unit.
5. Resolve its effective observation boundary.
6. Preserve its effective provenance.
7. Preserve any estimation method.

The snapshot MUST NOT introduce calculated substitute values.

The snapshot MUST NOT silently change measurement states.

The snapshot MUST preserve unknown observations as null.

---

## 16. Effective Boundary Resolution

The effective boundary of an input metric is defined as follows:

```text
IF metric.boundary_override exists:
    effective_boundary = metric.boundary_override
ELSE:
    effective_boundary = observation.boundary
```

The effective boundary MUST be copied without semantic modification.

The effective_boundaries object MUST use core metric names as keys.

Example:

```json
{
  "effective_boundaries": {
    "input_tokens": {
      "boundary_id": "boundary-001",
      "coverage": "self_only",
      "description": "Single model request",
      "observed_from": "2026-12-03T00:00:00Z",
      "observed_until": "2026-12-03T00:00:05Z"
    }
  }
}
```

This is a fragment illustrating one input boundary.

---

## 17. Effective Provenance Resolution

The effective provenance of each required metric MUST preserve its source information.

Each entry in effective_provenance MUST contain:

| Field | Type |
|---|---|
| event_source | object |
| metric_provenance | object or null |
| estimation_method | object or null |

The event_source field MUST contain the observation's source object.

The metric_provenance field MUST contain the metric-level provenance object when present.

The estimation_method field MUST contain the metric's estimation method when present.

Missing optional metric-level provenance MUST be represented as null.

Required provenance MUST NOT be fabricated.

Example:

```json
{
  "effective_provenance": {
    "input_tokens": {
      "event_source": {
        "source_id": "provider://example",
        "source_type": "provider",
        "model_id": "example-model",
        "hardware_id": null
      },
      "metric_provenance": null,
      "estimation_method": null
    }
  }
}
```

When metric-level provenance is present, it describes the applicable metric-specific source or method.

The event-level source remains preserved for context.

---

## 18. Snapshot Example

The following example represents a complete normalized snapshot for a synthetic RP-J calculation.

```json
{
  "normalization_version": "RP-NORM-001",
  "observation_event_id": "evt-energy-001",
  "inputs": {
    "energy_joule": {
      "value": 125.5,
      "state": "measured",
      "unit": "J"
    }
  },
  "effective_boundaries": {
    "energy_joule": {
      "boundary_id": "boundary-energy-001",
      "coverage": "self_only",
      "description": "Single dedicated execution node",
      "observed_from": "2026-12-03T00:00:00Z",
      "observed_until": "2026-12-03T00:00:05Z"
    }
  },
  "effective_provenance": {
    "energy_joule": {
      "event_source": {
        "source_id": "monitor://example-node",
        "source_type": "monitoring_system",
        "model_id": null,
        "hardware_id": "example-node"
      },
      "metric_provenance": null,
      "estimation_method": null
    }
  },
  "measurement_semantics": {
    "tokenizer_id": null,
    "token_definition_id": null,
    "token_overlap": "unknown",
    "latency_scope": "unknown",
    "tool_call_scope": "unknown",
    "accelerator_attribution": null,
    "energy_boundary": "dedicated-execution-node"
  }
}
```

The values are synthetic.

They do not represent actual measured infrastructure consumption.

---

## 19. Canonicalization

Hash verification requires deterministic byte representation.

Ordinary JSON serialization does not necessarily produce identical bytes.

For example:

```json
{"a":1,"b":2}
```

and:

```json
{
  "b": 2,
  "a": 1
}
```

represent equivalent JSON objects but have different raw byte sequences.

RP-AUDIT therefore defines a protocol-specific canonicalization procedure.

The initial canonicalization identifier is:

```text
RP-CANON-001
```

RP-CANON-001 is an RRAP-specific canonicalization profile.

It MUST NOT be described as RFC 8785 JSON Canonicalization Scheme conformance.

---

## 20. Canonicalization Requirements

RP-CANON-001 MUST apply the following rules.

1. Parse valid JSON.
2. Reject duplicate object keys.
3. Reject non-finite numerical values.
4. Reject invalid Unicode scalar sequences.
5. Preserve JSON data types.
6. Sort object keys recursively.
7. Preserve array order.
8. Normalize JSON number representations.
9. Preserve string content.
10. Remove insignificant whitespace.
11. Serialize using UTF-8.
12. Exclude the applicable self-hash field when required.

Canonicalization MUST NOT alter the semantic content of a record.

---

## 21. JSON Object Ordering

JSON object keys MUST be sorted in ascending Unicode code-point order.

Sorting MUST be applied recursively to every object.

Example:

Input:

```json
{
  "z": 3,
  "a": 1,
  "m": 2
}
```

Canonical form:

```json
{"a":1,"m":2,"z":3}
```

Object key ordering MUST NOT depend on:

- System locale
- Natural language collation
- Original insertion order
- Database column order

---

## 22. JSON Array Ordering

JSON array order MUST remain unchanged.

Example:

```json
[3,1,2]
```

MUST NOT become:

```json
[1,2,3]
```

Array ordering may be semantically significant.

In particular, formula expression argument order MUST remain preserved.

---

## 23. JSON Number Normalization

JSON numbers MUST be parsed without introducing binary floating-point approximation.

Finite decimal values MUST be serialized in ordinary base-10 notation.

Canonical JSON numbers MUST NOT contain:

- Exponent notation
- Leading plus signs
- Unnecessary leading zeros
- Unnecessary trailing fractional zeros
- Unnecessary decimal separators
- Negative zero

Examples:

| Original JSON Number | Canonical Number |
|---|---|
| 1000 | 1000 |
| 1000.0 | 1000 |
| 1e3 | 1000 |
| 125.500 | 125.5 |
| 0.000 | 0 |
| -0.0 | 0 |
| 1e-3 | 0.001 |

Numerical canonicalization MUST preserve the exact mathematical decimal value.

It MUST NOT round observation numbers.

Numeric validation MUST occur according to the applicable record schema and semantic rules.

Canonicalization MUST NOT make an invalid observation valid.

---

## 24. Decimal Strings

Decimal strings MUST remain strings.

Example:

```json
{
  "result": "2400.000000"
}
```

The canonical representation MUST preserve the string exactly:

```json
{"result":"2400.000000"}
```

The following representation is not equivalent:

```json
{"result":2400}
```

The following decimal strings also remain distinct:

```text
"1.0"
"1.00"
"1"
```

Although their numerical interpretations may be equal, their canonical record representations differ.

This preserves declared formula and result formatting.

---

## 25. String Serialization

String content MUST preserve its original Unicode scalar sequence.

RP-CANON-001 MUST NOT apply:

- Unicode NFC normalization
- Unicode NFD normalization
- Case conversion
- Whitespace trimming
- Locale-dependent transformation

JSON string serialization MUST:

- Surround strings with double quotation marks.
- Escape quotation marks.
- Escape reverse solidus characters.
- Use standard short escapes for backspace, tab, line feed, form feed, and carriage return.
- Escape remaining control characters from U+0000 through U+001F using lowercase hexadecimal Unicode escapes.
- Preserve other valid Unicode scalar values directly in UTF-8.
- Leave forward slashes unescaped.

Invalid or unpaired surrogate code points MUST be rejected.

Equivalent JSON escape representations of the same Unicode string MUST produce identical canonical bytes.

---

## 26. JSON Boolean and Null Values

Boolean and null values MUST use their standard lowercase JSON representations.

```text
true
false
null
```

Boolean values MUST NOT be converted into integers.

Null MUST NOT be converted into zero, an empty string, or an absent property.

---

## 27. Whitespace and Encoding

Canonical records MUST:

- Use UTF-8 encoding.
- Omit a byte order mark.
- Omit insignificant whitespace.
- Omit trailing newlines.
- Use compact JSON separators.

Example:

```json
{"a":1,"b":2}
```

Canonicalization MUST produce bytes rather than an implementation-dependent textual representation.

---

## 28. Canonicalization Safety Limits

Implementations MUST enforce resource limits during parsing and canonicalization.

The initial reference implementation uses the following limits.

| Limit | Value |
|---|---:|
| Maximum JSON document size | 1048576 bytes |
| Maximum canonical record size | 1048576 bytes |
| Maximum JSON nesting depth | 128 |
| Maximum numeric significand digits | 1024 |
| Maximum absolute decimal exponent | 1024 |
| Maximum expanded numeric length | 2048 characters |

These limits are reference safety boundaries.

The numerical significand digit count includes all digits in the number's mantissa before exponent expansion.

The expanded numeric length includes the decimal separator and sign when present.

Implementations MUST check expansion limits before constructing excessively large decimal strings.

Resource limit violations MUST NOT produce successful audit results.

Deployments MAY impose stricter limits but MUST disclose resulting interoperability restrictions.

RP-FORMULA expression and arithmetic limits remain separately applicable.

---

## 29. Canonicalization Versioning

Every calculation receipt MUST identify its canonicalization version.

```json
{
  "canonicalization": "RP-CANON-001"
}
```

Changes to normative canonicalization behavior MUST receive a new canonicalization identifier.

Historical records MUST NOT be silently rehashed under a new canonicalization procedure.

A verifier MUST use the canonicalization version declared by the receipt.

---

## 30. Hash Algorithm

RP-AUDIT v0.1 uses SHA-256.

The hash algorithm identifier is:

```text
sha256
```

The normative hash representation is:

```text
sha256:<64-lowercase-hexadecimal-characters>
```

The corresponding lexical pattern is:

```text
^sha256:[0-9a-f]{64}$
```

Uppercase hexadecimal representations MUST NOT be accepted as canonical hash identifiers.

Unsupported hash algorithms MUST NOT be silently substituted.

---

## 31. Hash Calculation

The fundamental hash operation is:

```math
H(X)=SHA256(C(X))
```

Where:

- `X` is the record.
- `C(X)` is its canonical UTF-8 byte representation.
- `H(X)` is the resulting SHA-256 digest.

The digest MUST be serialized with the sha256 prefix and lowercase hexadecimal characters.

The prefix is part of the serialized hash identifier.

It is not part of the SHA-256 input bytes.

---

## 32. Observation Hash

The observation hash is calculated from the complete accepted RP-LOG observation event.

```math
H_O=SHA256(C(O))
```

All accepted observation properties MUST be included.

The observation event MUST NOT be silently modified before hashing.

Observation correction events have their own independent observation hashes.

A correction MUST NOT overwrite the hash of an earlier observation.

---

## 33. Input Snapshot Hash

The input snapshot hash is calculated from the complete normalized input snapshot.

```math
H_X=SHA256(C(X))
```

The hash MUST include:

- Normalization version
- Observation event identifier
- Required input values
- Measurement states
- Measurement units
- Effective boundaries
- Effective provenance
- Measurement semantics

A snapshot with altered provenance or measurement semantics MUST produce a different hash unless the canonical content remains identical.

---

## 34. Formula Profile Hash

The formula profile hash is calculated from the complete immutable formula profile.

```math
H_F=SHA256(C(F_v))
```

The hash MUST cover all accepted profile properties, including:

- Profile identity
- Profile version
- Required inputs
- Coefficients
- Expression tree
- Arithmetic rules
- Missing-value policy
- Division-by-zero policy
- Output unit
- Aggregation policy
- Calibration scope
- Normalization version

A profile MUST NOT contain a self-referential hash property within its normative definition.

Registry-level metadata outside the profile object is not part of the individual profile hash.

---

## 35. Receipt Hash

The receipt hash is calculated from the complete calculation receipt after excluding its top-level receipt_hash property.

```math
H_R=SHA256(C(R\setminus\{receipt\_hash\}))
```

The exclusion MUST apply only to the top-level receipt_hash field.

Other hash fields MUST remain included.

In particular, the following properties MUST remain in the receipt hash preimage:

- observation_hash
- input_snapshot_hash
- profile_hash

The receipt hash therefore binds the receipt metadata to the referenced observation, input snapshot, and formula profile.

---

## 36. Hash Dependency Structure

```text
Observation Event
       |
       v
Observation Hash -----------+
                             |
Input Snapshot               |
       |                     |
       v                     |
Snapshot Hash --------------+|
                            ||
Formula Profile             ||
       |                    ||
       v                    ||
Profile Hash --------------+||
                           |||
                           vvv
                    Calculation Receipt
                             |
                             v
                       Receipt Hash
```

Each hash MUST be independently verified.

A matching receipt hash does not eliminate the requirement to verify its referenced records.

RP-AUDIT v0.1 does not define a blockchain, distributed consensus mechanism, or Merkle tree ledger.

---

## 37. Canonicalization Test Vectors

### 37.1 Empty Object

Canonical UTF-8 content:

```json
{}
```

Expected SHA-256 identifier:

```text
sha256:44136fa355b3678a1146ad16f7e8649e94fb4fc21fe77e8310c060f61caaff8a
```

### 37.2 Object Ordering

The following inputs MUST produce identical canonical bytes.

Input A:

```json
{"b":2,"a":1}
```

Input B:

```json
{
  "a": 1.0,
  "b": 2.00
}
```

Canonical result:

```json
{"a":1,"b":2}
```

Expected SHA-256 identifier:

```text
sha256:43258cff783fe7036d8a43033f830adfc60ec037382473548ac742b888292777
```

### 37.3 Distinct Array Ordering

The following records MUST produce different canonical representations.

```json
{"args":[1,2]}
```

```json
{"args":[2,1]}
```

### 37.4 Unknown Versus Zero

The following records MUST produce different canonical representations.

```json
{"value":null}
```

```json
{"value":0}
```

### 37.5 Decimal String Preservation

The following records MUST produce different canonical representations.

```json
{"result":"1.000000"}
```

```json
{"result":"1"}
```

These canonicalization vectors do not independently establish full record schema validity.

---

## 38. Calculation Receipt Generation

A receipt generator MUST perform the following steps.

1. Resolve the accepted observation.
2. Resolve the immutable formula profile.
3. Validate both records.
4. Construct the normalized input snapshot.
5. Execute the deterministic calculation.
6. Construct measurement completeness metadata.
7. Calculate the observation hash.
8. Calculate the snapshot hash.
9. Calculate the formula profile hash.
10. Construct the calculation receipt.
11. Calculate the receipt hash.
12. Preserve the receipt without overwriting earlier accepted records.

Invalid observations and invalid profiles MUST NOT produce accepted calculation receipts.

A valid unavailable calculation MAY produce a receipt.

---

## 39. Calculation Receipt Example

The following example describes a synthetic RP-E calculation.

The angle-bracket hash values and snapshot notation are placeholders.

This example is explanatory and is not a schema-valid executable fixture.

The executable fixture MUST be generated separately using the complete observation and registered formula profile.

```json
{
  "protocol": "RP-AUDIT",
  "version": "0.1",
  "receipt_id": "receipt-001",
  "created_at": "2026-12-03T00:00:06Z",
  "observation_event_id": "evt-001",
  "observation_hash": "sha256:<observation-digest>",
  "normalization_version": "RP-NORM-001",
  "input_snapshot": {
    "normalization_version": "RP-NORM-001",
    "observation_event_id": "evt-001",
    "inputs": {
      "input_tokens": {
        "value": 1000,
        "state": "provider_reported",
        "unit": "token"
      },
      "visible_output_tokens": {
        "value": 400,
        "state": "provider_reported",
        "unit": "token"
      },
      "reasoning_tokens": {
        "value": 200,
        "state": "provider_reported",
        "unit": "token"
      },
      "tool_calls": {
        "value": 0,
        "state": "measured",
        "unit": "count"
      }
    },
    "effective_boundaries": {},
    "effective_provenance": {},
    "measurement_semantics": {}
  },
  "input_snapshot_hash": "sha256:<snapshot-digest>",
  "profile_id": "RP-E-001",
  "profile_version": "1.0.0",
  "profile_hash": "sha256:<profile-digest>",
  "indicator": "RP-E",
  "status": "complete",
  "result": "2400.000000",
  "output_unit": "RP-E",
  "reason": null,
  "aggregation_policy": "additive",
  "calibration_scope": {
    "scope_id": "experimental-reference",
    "status": "uncalibrated",
    "description": "Synthetic reference coefficients for deterministic testing"
  },
  "measurement_completeness": {
    "required_count": 4,
    "known_count": 4,
    "unknown_fields": [],
    "estimated_fields": [],
    "provider_reported_fields": [
      "input_tokens",
      "visible_output_tokens",
      "reasoning_tokens"
    ],
    "measured_fields": [
      "tool_calls"
    ]
  },
  "omitted_fields": [],
  "substitutions": {},
  "canonicalization": "RP-CANON-001",
  "hash_algorithm": "sha256",
  "receipt_hash": "sha256:<receipt-digest>"
}
```

The complete executable receipt MUST contain all required boundary and provenance entries.

---

## 40. Receipt Calculation Status

Calculation status is inherited from RP-FORMULA.

| Status | Meaning |
|---|---|
| complete | Calculation succeeded using all required known inputs |
| partial | Declared partial calculation |
| unavailable | Calculation could not produce an available result |
| invalid | Mandatory calculation requirements were violated |

RP-AUDIT v0.1 accepts receipt generation for:

- complete
- unavailable

Partial calculation is reserved for a future extension.

Invalid calculation attempts MUST NOT enter the accepted receipt store.

An unavailable calculation MUST contain a null result and an explicit reason.

---

## 41. Measurement Completeness Verification

The verifier MUST independently reconstruct measurement completeness from the normalized input snapshot.

Measurement completeness MUST include:

- required_count
- known_count
- unknown_fields
- estimated_fields
- provider_reported_fields
- measured_fields

Field arrays MUST follow the order in which their corresponding inputs appear in the formula profile's required_inputs array.

Every required input MUST appear in exactly one measurement-state category.

The following relationship MUST hold:

```math
N_{required}=N_{known}+N_{unknown}
```

Where:

```math
N_{known}=N_{measured}+N_{reported}+N_{estimated}
```

A receipt with incorrect completeness metadata MUST be rejected.

A complete calculation MUST NOT be interpreted as complete visibility into all execution resources.

---

## 42. Omitted Fields and Substitutions

The initial strict profiles do not permit partial calculations or substitute values.

For RP-AUDIT v0.1 receipts:

```json
{
  "omitted_fields": [],
  "substitutions": {}
}
```

These properties are reserved for future extension compatibility.

Unknown required input fields MUST be identified through measurement_completeness.unknown_fields.

Unknown inputs MUST NOT be removed from the normalized snapshot.

A receipt containing unsupported substitutions or omitted inputs MUST be rejected.

---

## 43. Audit Result Model

An audit result is distinct from a calculation receipt.

A receipt records a calculation.

An audit result records the verification of that calculation.

The audit result MUST identify:

| Field | Type |
|---|---|
| protocol | string |
| version | string |
| audit_id | string |
| receipt_id | string |
| receipt_hash | string |
| verifier_id | string |
| verified_at | UTC timestamp |
| outcome | string |
| checks | object |
| errors | array |
| authenticity | string |

Audit results SHOULD be preserved as append-only records.

Audit results MUST NOT modify the original calculation receipt.

---

## 44. Audit Outcomes

RP-AUDIT defines three overall outcomes.

| Outcome | Meaning |
|---|---|
| verified | All mandatory verification checks passed |
| rejected | At least one mandatory check failed |
| unavailable | Required verification information or capabilities are unavailable |

The following distinctions are mandatory.

```text
Calculation status != Audit outcome
```

```text
Audit outcome != Authenticity status
```

A verified receipt MAY describe an unavailable calculation.

A complete calculation MAY have a rejected audit outcome.

A verified audit does not independently establish observation authenticity.

---

## 45. Audit Check Registry

Every audit result MUST identify the following checks.

| Check | Purpose |
|---|---|
| receipt_structure | Validate receipt structure |
| observation_validation | Validate referenced observation |
| profile_validation | Validate referenced profile |
| observation_hash | Verify observation hash |
| input_snapshot_hash | Verify snapshot hash |
| profile_hash | Verify profile hash |
| receipt_hash | Verify receipt hash |
| observation_binding | Verify snapshot derivation |
| calculation_reproduction | Reproduce the numerical result and status |
| calculation_metadata | Verify profile-derived metadata |
| measurement_completeness | Verify measurement-state metadata |

Each check MUST use one of the following states.

```text
pass
fail
unavailable
not_run
```

The not_run state indicates that a preceding condition prevented execution of the check.

A verified audit MUST have pass for every mandatory check.

---

## 46. Audit Result Example

The following is an illustrative audit result.

The receipt hash is represented by a placeholder.

```json
{
  "protocol": "RP-AUDIT",
  "version": "0.1",
  "audit_id": "audit-001",
  "receipt_id": "receipt-001",
  "receipt_hash": "sha256:<receipt-digest>",
  "verifier_id": "verifier://reference-validator",
  "verified_at": "2026-12-03T00:00:07Z",
  "outcome": "verified",
  "checks": {
    "receipt_structure": "pass",
    "observation_validation": "pass",
    "profile_validation": "pass",
    "observation_hash": "pass",
    "input_snapshot_hash": "pass",
    "profile_hash": "pass",
    "receipt_hash": "pass",
    "observation_binding": "pass",
    "calculation_reproduction": "pass",
    "calculation_metadata": "pass",
    "measurement_completeness": "pass"
  },
  "errors": [],
  "authenticity": "not_verified"
}
```

An audit result is a claim made by a verifier.

The verifier_id field does not independently authenticate the verifier.

An implementation MUST NOT trust an externally supplied audit result solely because its outcome field contains verified.

---

## 47. Verification Procedure

The reference verifier MUST perform verification in the following logical order.

1. Validate receipt structure.
2. Resolve the referenced observation and formula profile.
3. Validate the referenced observation.
4. Validate the referenced formula profile.
5. Verify the observation hash.
6. Verify the input snapshot hash.
7. Verify the formula profile hash.
8. Verify the receipt hash.
9. Reconstruct the normalized input snapshot.
10. Compare reconstructed and recorded snapshots.
11. Recalculate the resource result.
12. Compare calculation status, result, and reason.
13. Verify profile-derived calculation metadata.
14. Verify measurement completeness.
15. Produce the audit outcome.

The verifier MUST NOT accept a receipt before all mandatory checks pass.

---

## 48. Observation Binding Verification

Observation binding is a mandatory semantic verification step.

Let:

```math
X_r=N_v(O)
```

Where:

- `X_r` is the reconstructed normalized snapshot.
- `N_v` is the declared normalization procedure.
- `O` is the accepted observation.

Let `X_s` be the snapshot stored in the receipt.

Verification requires:

```math
C(X_r)=C(X_s)
```

A matching snapshot hash alone is insufficient.

The verifier MUST independently derive the expected snapshot from the original observation.

---

## 49. Input Substitution Attack

Consider the following original observation.

```text
Input tokens: 1000
```

A modified receipt contains:

```text
Input tokens: 500
```

The modified receipt also contains:

- A recalculated input snapshot hash.
- A recalculated numerical result.
- A recalculated receipt hash.

All of these modified values may be internally consistent.

However, the normalized snapshot no longer corresponds to the original observation.

The verifier MUST reject the receipt through observation-binding verification.

This protection applies when the original observation remains available and trusted as the reference record.

---

## 50. Formula Profile Substitution

A receipt referencing RP-E-001 version 1.0.0 MUST be verified against that exact immutable profile.

Suppose the original coefficients are:

```text
w_input     = 1
w_output    = 2
w_reasoning = 3
w_tool_call = 50
```

Replacing a coefficient while preserving the profile identifier and version creates a profile identity conflict.

The verifier MUST reject conflicting definitions.

A formula registry MUST NOT silently overwrite historical profiles.

---

## 51. Calculation Reproduction

The verifier MUST independently evaluate the formula expression using:

- The reconstructed input snapshot
- The referenced formula profile
- The declared decimal arithmetic context
- The declared missing-value policy
- The declared error policy

Let:

```math
R_r=F_v(N_v(O))
```

Where `R_r` is the reproduced result.

Let `R_s` be the recorded result.

Verification requires equality of the applicable:

- Calculation status
- Serialized numerical result
- Output unit
- Reason code

Available numerical results MUST be compared using their required fixed-scale decimal string representation.

The verifier MUST NOT use an implicit floating-point tolerance.

---

## 52. Calculation Metadata Verification

The following receipt properties MUST match the referenced formula profile.

- profile_id
- profile_version
- indicator
- output_unit
- aggregation_policy
- calibration_scope
- normalization_version

For example, a receipt derived from RP-I-001 MUST retain:

```json
{
  "indicator": "RP-I",
  "aggregation_policy": "non_additive"
}
```

Changing the aggregation policy to additive MUST cause verification failure.

The verifier MUST NOT allow a receipt to redefine its formula profile's accounting semantics.

---

## 53. Historical Verification

Historical verification MUST use the original referenced profile version.

Example:

```text
Observation: evt-001

RP-E-001 v1.0.0
Result: 2400.000000

RP-E-001 v1.1.0
Result: 2800.000000
```

Both results MAY be valid under their respective profiles.

A verifier MUST NOT reject the historical result solely because a newer formula produces a different value.

The original profile definition, observation, and receipt MUST remain available for reproduction.

---

## 54. Historical Observation Corrections

An RP-LOG correction creates a new observation record.

Example:

```text
Observation A
      |
      v
Receipt A

Correction B
      |
      v
Receipt B
```

Receipt A MUST remain bound to Observation A.

Receipt B MUST remain bound to Correction B.

The existence of a newer correction MUST NOT automatically invalidate the mathematical reproducibility of an earlier receipt.

Historical verification and current accounting eligibility are separate decisions.

RP-LEDGER MUST determine the accounting consequences of observation corrections.

---

## 55. Unavailable Calculation Verification

An unavailable calculation MAY be successfully verified.

Example:

```json
{
  "status": "unavailable",
  "result": null,
  "output_unit": "J",
  "reason": "missing_required_input"
}
```

If the verifier reconstructs the same unavailable outcome using the original observation and profile, calculation reproduction passes.

The audit outcome MAY therefore be:

```text
verified
```

However, the unavailable calculation MUST NOT enter the standard additive resource balance.

---

## 56. Missing Verification Information

Verification may be unavailable when:

- The referenced observation cannot be retrieved.
- The historical formula profile cannot be retrieved.
- The required canonicalization procedure is unsupported.
- The required normalization procedure is unsupported.
- The required historical arithmetic behavior cannot be reproduced.

An unavailable verification MUST NOT be reported as successful.

Missing records MUST NOT be reconstructed through guessed resource measurements or coefficients.

An unavailable audit MAY be retried when the required information becomes available.

---

## 57. Audit Outcome Determination

The overall audit outcome MUST be determined as follows.

```text
IF any executed mandatory check is fail:
    outcome = rejected

ELSE IF every mandatory check is pass:
    outcome = verified

ELSE:
    outcome = unavailable
```

Checks prevented by missing information or unsupported capabilities MAY use unavailable or not_run as applicable.

A malformed receipt, hash mismatch, or known semantic inconsistency MUST be classified as a verification failure rather than mere unavailability.

Implementations MAY stop dependent verification operations after a mandatory failure.

Independent checks MAY continue to provide additional diagnostics.

---

## 58. Integrity and Authenticity

RP-AUDIT v0.1 verifies consistency against available reference records.

It does not independently authenticate:

- Observation producers
- Model providers
- Infrastructure operators
- Measurement hardware
- Formula authors
- Receipt issuers
- Audit verifiers

The authenticity property of a core v0.1 audit result MUST use:

```text
not_verified
```

External authenticity evidence MAY be preserved separately.

Such evidence MUST NOT silently change the meaning of the core audit outcome.

---

## 59. Coordinated Record Replacement

Consider an attacker able to replace:

- The original observation
- The normalized input snapshot
- The formula profile
- The calculation result
- Every associated hash

A hash-only audit MAY fail to detect coordinated replacement when no independently preserved reference remains available.

RP-AUDIT v0.1 MUST disclose this limitation.

Hashes are integrity mechanisms.

They are not independent trust anchors.

Future extensions MAY introduce:

- Digital signatures
- Independently preserved hash anchors
- Trusted timestamps
- External transparency logs
- Hardware attestation

These mechanisms are outside mandatory v0.1 scope.

---

## 60. Audit Record Preservation

Audit results SHOULD be stored separately from calculation receipts.

```text
Calculation Receipt
       |
       +-- Audit Result 1
       |
       +-- Audit Result 2
       |
       +-- Audit Result 3
```

Repeated audits MAY occur.

New audits MUST NOT overwrite earlier accepted audit records.

A later audit MAY discover a previously undetected inconsistency.

Historical audit results MUST remain distinguishable from current verification decisions.

---

## 61. Audit Timestamps

Receipt creation and verification timestamps MUST use unambiguous UTC date-time representations.

Example:

```text
2026-12-03T00:00:07Z
```

Timestamp syntax and calendar validity MUST be validated.

Timestamps MUST NOT be interpreted as independently authenticated occurrence times.

RP-AUDIT v0.1 does not require trusted timestamp authorities.

Receipt timestamps are included in the receipt hash.

They are not inputs to resource calculation determinism.

---

## 62. Duplicate Receipt Handling

When an existing receipt identifier is received again:

```text
Same Receipt ID
    |
    +-- Identical Canonical Content
    |       -> Idempotent Replay
    |
    +-- Different Canonical Content
            -> Reject
```

An idempotent replay MUST NOT create an additional accepted receipt record.

A conflicting receipt identity MUST be rejected.

Different receipt identifiers MAY refer to equivalent calculations.

RP-LEDGER MUST independently prevent duplicate consumption accounting.

---

## 63. Integration with RP-LOG

RP-AUDIT consumes accepted RP-LOG observation records.

Verification MUST preserve:

- Event identity
- Execution identity
- Execution hierarchy
- Measurement states
- Resource units
- Observation boundaries
- Provenance
- Measurement semantics
- Correction relationships

RP-AUDIT MUST NOT repair invalid observations silently.

Observation corrections MUST follow the RP-LOG correction mechanism.

---

## 64. Integration with RP-FORMULA

RP-AUDIT verifies calculations according to RP-FORMULA.

The verifier MUST use:

- The exact referenced formula profile
- The declared normalization version
- The declared expression tree
- The declared decimal context
- The declared output precision
- The declared failure precedence

Implementations SHOULD allow an independently implemented verifier to reproduce the same result.

Using the same software for receipt generation and verification MAY reproduce shared implementation defects.

Independent implementation testing is therefore recommended.

---

## 65. Integration with RP-LEDGER

RP-AUDIT provides verification results for accounting admission.

A receipt is eligible for consideration by the standard additive ledger only when:

```text
Audit Outcome       = verified
Calculation Status  = complete
Aggregation Policy  = additive
```

These conditions are necessary but not sufficient.

RP-LEDGER MUST additionally verify:

- Accounting basis compatibility
- Resource attribution
- Non-overlapping resource scopes
- Duplicate accounting prevention
- Correction eligibility

RP-LEDGER MUST obtain verification evidence from a trusted local verifier or an explicitly authorized verification mechanism.

An externally supplied verified label alone MUST NOT authorize accounting admission.

---

## 66. Audit Error Registry

| Code | Meaning |
|---|---|
| RPA-E001 | Unsupported audit protocol version |
| RPA-E002 | Invalid receipt structure |
| RPA-E003 | Invalid receipt identity |
| RPA-E004 | Receipt identity conflict |
| RPA-E005 | Observation unavailable |
| RPA-E006 | Invalid observation |
| RPA-E007 | Formula profile unavailable |
| RPA-E008 | Invalid formula profile |
| RPA-E009 | Formula profile identity conflict |
| RPA-E010 | Unsupported canonicalization |
| RPA-E011 | Unsupported hash algorithm |
| RPA-E012 | Invalid canonical representation |
| RPA-E013 | Invalid hash representation |
| RPA-E014 | Observation hash mismatch |
| RPA-E015 | Input snapshot hash mismatch |
| RPA-E016 | Formula profile hash mismatch |
| RPA-E017 | Receipt hash mismatch |
| RPA-E018 | Observation binding mismatch |
| RPA-E019 | Calculation result mismatch |
| RPA-E020 | Calculation status mismatch |
| RPA-E021 | Calculation reason mismatch |
| RPA-E022 | Calculation metadata mismatch |
| RPA-E023 | Measurement completeness mismatch |
| RPA-E024 | Unsupported substitution or omission |
| RPA-E025 | Unsupported normalization version |
| RPA-E026 | Invalid timestamp |
| RPA-E027 | Canonicalization resource limit exceeded |
| RPA-E028 | Historical verification unavailable |

Errors SHOULD identify:

- Error code
- Affected check
- Affected record
- Human-readable diagnostic message

Error records MUST NOT disclose unnecessary sensitive information.

---

## 67. Audit Error Object

An audit error MAY use the following representation.

```json
{
  "code": "RPA-E018",
  "check": "observation_binding",
  "record_id": "receipt-001",
  "message": "Recorded input snapshot does not match the referenced observation."
}
```

Machine-readable error codes SHOULD remain stable within a protocol version.

Diagnostic messages MAY vary without changing the underlying verification meaning.

---

## 68. Verification Pseudocode

```text
FUNCTION verify(receipt, observations, profiles):

    validate receipt structure

    resolve referenced observation

    resolve exact formula profile version

    validate observation

    validate formula profile

    verify observation hash

    verify input snapshot hash

    verify formula profile hash

    verify receipt hash

    reconstruct expected input snapshot

    compare expected and recorded snapshots

    reproduce calculation

    compare status

    compare result

    compare reason

    verify profile-derived metadata

    reconstruct measurement completeness

    compare completeness metadata

    determine audit outcome

    return audit result
```

This procedure is explanatory pseudocode.

Implementations MUST apply the normative verification and outcome rules defined in this specification.

---

## 69. Reference Validation Cases

The initial reference validator SHOULD cover the following cases.

| Test ID | Scenario | Expected |
|---|---|---|
| A-T001 | Valid calculation receipt | VERIFIED |
| A-T002 | Deterministic canonicalization | PASS |
| A-T003 | Different object key ordering | SAME HASH |
| A-T004 | Equivalent JSON decimal numbers | SAME HASH |
| A-T005 | Different array ordering | DIFFERENT HASH |
| A-T006 | Unknown versus zero | DIFFERENT HASH |
| A-T007 | Different decimal strings | DIFFERENT HASH |
| A-T008 | UTF-8 canonical serialization | PASS |
| A-T009 | Canonicalization test vectors | PASS |
| A-T010 | Correct numerical reproduction | VERIFIED |
| A-T011 | Historical profile reproduction | VERIFIED |
| A-T012 | Valid unavailable calculation | VERIFIED |
| A-T013 | Failed execution resource receipt | VERIFIED |
| A-T014 | Estimated measurement receipt | VERIFIED |
| A-T015 | Modified observation | REJECTED |
| A-T016 | Modified input snapshot | REJECTED |
| A-T017 | Modified formula profile | REJECTED |
| A-T018 | Modified calculation result | REJECTED |
| A-T019 | Modified receipt metadata | REJECTED |
| A-T020 | Incorrect receipt hash | REJECTED |
| A-T021 | Incorrect observation hash | REJECTED |
| A-T022 | Incorrect formula profile hash | REJECTED |
| A-T023 | Rehashed substituted input snapshot | REJECTED |
| A-T024 | Incorrect calculation status | REJECTED |
| A-T025 | Incorrect completeness metadata | REJECTED |
| A-T026 | Modified aggregation policy | REJECTED |
| A-T027 | Unsupported substitution | REJECTED |
| A-T028 | Duplicate JSON object key | REJECTED |
| A-T029 | Non-finite JSON number | REJECTED |
| A-T030 | Invalid Unicode scalar sequence | REJECTED |
| A-T031 | Canonicalization limit exceeded | REJECTED |
| A-T032 | Missing historical profile | UNAVAILABLE |
| A-T033 | Missing original observation | UNAVAILABLE |
| A-T034 | Unsupported canonicalization | UNAVAILABLE |
| A-T035 | Identical receipt replay | IDEMPOTENT |
| A-T036 | Conflicting receipt identifier | REJECTED |
| A-T037 | Historical receipt after observation correction | VERIFIED |
| A-T038 | Unavailable calculation ledger admission | REJECTED |
| A-T039 | Non-additive calculation ledger admission | REJECTED |
| A-T040 | Untrusted external audit label | NOT ADMITTED |

A-T038 through A-T040 require integration with RP-LEDGER.

These cases describe planned validation behavior.

They do not represent completed test execution.

---

## 70. Reference Implementation Requirements

The planned Python reference implementation SHOULD use the standard library wherever practical.

Relevant implementation components include:

- json
- decimal
- hashlib
- datetime
- unittest

The implementation MUST preserve exact decimal observations.

It MUST NOT parse normative decimal observations through binary floating-point values.

It MUST reject duplicate JSON object keys.

Canonicalization MUST be explicitly implemented according to RP-CANON-001.

Default JSON serialization settings alone are insufficient.

The reference implementation MUST distinguish:

- Record validation
- Canonicalization
- Hash calculation
- Snapshot reconstruction
- Formula reproduction
- Receipt verification
- Accounting admission

---

## 71. Security Considerations

All externally supplied records MUST be treated as untrusted until validated.

Implementations SHOULD protect against:

- Oversized JSON documents
- Excessive nesting
- Numeric expansion attacks
- Duplicate object properties
- Invalid Unicode sequences
- Unsupported formula operations
- Profile identity conflicts
- Receipt identity conflicts
- Input substitution
- Misleading audit claims
- Unauthorized record replacement

The verifier MUST NOT execute arbitrary code contained in observations, profiles, or receipts.

Hash equality MUST NOT substitute for semantic validation.

Append-only storage requirements MUST be enforced through appropriate deployment controls.

---

## 72. Privacy and Data Minimization

RP-AUDIT MUST NOT require:

- Private chain-of-thought
- Raw prompts
- Personal conversations
- Authentication secrets
- Model weights
- Proprietary hidden states

Audit records MAY contain sensitive operational metadata.

Implementations SHOULD protect:

- Observation identifiers
- Actor references
- Infrastructure identifiers
- Provider metadata
- Resource consumption patterns
- Measurement timestamps
- Historical accounting records

Public fixtures SHOULD use synthetic or appropriately anonymized data.

A hash of sensitive information does not necessarily prevent disclosure or guessing attacks.

Sensitive information SHOULD NOT be collected merely to create a hash.

---

## 73. Conformance Requirements

An implementation claiming RP-AUDIT v0.1 conformance MUST:

1. Validate calculation receipt structure.
2. Resolve original observations.
3. Resolve immutable formula profile versions.
4. Implement deterministic canonicalization.
5. Reject duplicate JSON object keys.
6. Preserve exact decimal observations.
7. Calculate SHA-256 record hashes.
8. Verify observation hashes.
9. Verify input snapshot hashes.
10. Verify formula profile hashes.
11. Verify receipt hashes.
12. Reconstruct normalized input snapshots.
13. Verify observation binding.
14. Reproduce deterministic calculations.
15. Compare calculation status and reason.
16. Verify profile-derived metadata.
17. Verify measurement completeness.
18. Support historical verification.
19. Distinguish rejected and unavailable audits.
20. Preserve the distinction between integrity and authenticity.
21. Avoid requiring private reasoning disclosure.
22. Prevent unverified receipts from being represented as verified.

Passing the reference test suite alone does not establish complete protocol conformance.

---

## 74. Known Limitations

RP-AUDIT v0.1 has the following limitations.

### Hash-only Integrity

Hash verification does not independently establish authentic record origin.

### Coordinated Replacement

Complete replacement of records and hashes may remain undetected without external trust anchors.

### Measurement Accuracy

A reproducible calculation may use inaccurate or misleading observations.

### Formula Validity

A deterministic formula may be scientifically invalid or poorly calibrated.

### Shared Implementation Defects

A generator and verifier using identical faulty arithmetic code may reproduce the same incorrect result.

### Historical Availability

Verification depends on continued access to historical observations and formula profiles.

### Canonicalization Interoperability

RP-CANON-001 requires independent implementation testing across programming languages.

### Operational Metadata

Resource observations and audit records may reveal sensitive execution patterns.

These limitations MUST remain visible in implementations and experimental reports.

---

## 75. Future Extensions

Future RP-AUDIT versions MAY introduce:

- Signed observation receipts
- Signed calculation receipts
- Signed audit results
- Public key registries
- Trusted timestamps
- External hash anchoring
- Hash-linked event chains
- Merkle tree verification
- Transparency logs
- Hardware-backed measurement attestation
- Independent verifier certification
- Cross-platform canonicalization test suites
- Selective disclosure mechanisms

Extensions MUST preserve historical record interpretability.

New trust mechanisms MUST NOT silently redefine the meaning of earlier unsigned receipts.

---

## 76. Specification Boundary

RP-AUDIT defines resource accounting verification.

It does not:

- Authenticate every observation producer.
- Guarantee provider honesty.
- Certify measurement hardware.
- Establish scientific formula validity.
- Evaluate reasoning quality.
- Determine monetary value.
- Assign knowledge ownership.
- Enforce execution budgets.
- Distribute economic value.
- Directly modify accounting balances.
- Require private reasoning disclosure.

These responsibilities belong to external trust systems, other RRAP subprotocols, or future specifications.

---

## 77. Final Design Declaration

Resource accounting requires more than recorded numbers.

An observation must remain identifiable.

A calculation rule must remain reproducible.

A calculation result must remain bound to its original inputs.

A historical record must remain interpretable.

An audit must disclose what it has verified and what it has not verified.

RP-AUDIT does not attempt to prove everything.

It verifies explicitly defined relationships between observations, calculation rules, and recorded results.

> Preserve the original.
>
> Declare the calculation.
>
> Bind the inputs.
>
> Reproduce the result.
>
> Verify the integrity.
>
> Disclose the limits of trust.

**Reproducibility is a foundation of accountability, not a substitute for truth.**

---

End of RP-AUDIT v0.1 Audit Specification.
