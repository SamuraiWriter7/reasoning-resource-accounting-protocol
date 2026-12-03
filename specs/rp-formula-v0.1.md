
# Reasoning Resource Calculation Protocol

## RP-FORMULA v0.1 — Calculation Specification

| Property | Value |
|---|---|
| Specification | RP-FORMULA |
| Parent Protocol | RRAP |
| Version | 0.1 |
| Target Release | v0.1.0 |
| Status | Experimental |
| Category | Resource Calculation |
| Dependencies | RRAP Core v0.1, RP-LOG v0.1 |
| Input | Accepted Reasoning Resource Event |
| Output | Reproducible Calculation Result |

---

## 1. Abstract

The Reasoning Resource Calculation Protocol (RP-FORMULA) defines a deterministic and model-independent framework for transforming observable reasoning resource measurements into reproducible resource indicators.

RP-FORMULA is the calculation layer of the Reasoning Resource Accounting Protocol (RRAP).

The protocol separates:

- Original observations
- Normalized calculation inputs
- Calculation expressions
- Formula coefficients
- Arithmetic rules
- Calculation results
- Aggregation policies

Calculation rules MAY evolve without modifying historical observation records.

RP-FORMULA does not measure intelligence, semantic complexity, reasoning quality, knowledge value, or monetary value.

---

## 2. Normative Terminology

- MUST: Mandatory requirement.
- MUST NOT: Mandatory prohibition.
- SHOULD: Recommended behavior.
- SHOULD NOT: Discouraged behavior.
- MAY: Optional behavior.

Implementations claiming RP-FORMULA v0.1 conformance MUST satisfy the applicable requirements of:

- RRAP Core v0.1
- RP-LOG v0.1
- This specification

---

## 3. Design Objectives

RP-FORMULA establishes the following objectives:

1. Deterministic resource calculation.
2. Model-independent calculation representation.
3. Reproducible numerical results.
4. Explicit arithmetic behavior.
5. Immutable formula profile versions.
6. Safe declarative expression evaluation.
7. Preservation of unknown observations.
8. Separation of resource indicators and physical quantities.
9. Historical calculation reproducibility.
10. Accounting compatibility verification.

---

## 4. Position within RRAP

```text
RP-LOG
   |
   v
Accepted Observation Event
   |
   v
RP-FORMULA
   |
   +-- Profile Resolution
   +-- Input Extraction
   +-- Input Normalization
   +-- Expression Evaluation
   +-- Decimal Arithmetic
   +-- Result Classification
   |
   v
Calculation Result
   |
   v
RP-AUDIT
   |
   v
RP-LEDGER
```

RP-FORMULA MUST NOT modify accepted observation records.

RP-FORMULA MUST NOT directly authorize resource ledger admission.

Ledger admission requires the applicable verification and accounting checks.

---

## 5. Calculation Principles

### FORMULA-P001 — Observation Independence

Calculation profiles MUST remain independent of historical observation records.

### FORMULA-P002 — Deterministic Evaluation

Identical normalized inputs and identical formula definitions MUST produce identical numerical results and result statuses.

### FORMULA-P003 — Explicit Arithmetic

Arithmetic precision, rounding, operation ordering, and error behavior MUST be explicitly defined.

### FORMULA-P004 — Versioned Calculation

Changes to normative calculation behavior MUST create a new formula profile version.

### FORMULA-P005 — Safe Evaluation

Calculation expressions MUST use a restricted declarative representation.

Arbitrary executable code MUST NOT be evaluated.

### FORMULA-P006 — Missing-value Preservation

Unknown observations MUST NOT be silently converted into zero.

### FORMULA-P007 — Unit Separation

Experimental indices and physical quantities MUST remain distinguishable.

### FORMULA-P008 — Historical Reproduction

Historical calculations MUST remain reproducible using the original profile version.

### FORMULA-P009 — Calibration Disclosure

Experimental coefficients and normalization constants MUST NOT be presented as empirically validated without supporting evidence.

---

## 6. Mathematical Model

A resource calculation is represented as:

```math
R = F_v(X)
```

Where:

- `R` is the calculation result.
- `F_v` is an immutable formula profile version.
- `X` is the normalized input snapshot.

The normalized input snapshot is derived from an accepted observation:

```math
X = N_v(O)
```

Where:

- `O` is the original observation event.
- `N_v` is the deterministic normalization procedure associated with the profile.

The complete calculation relationship is:

```math
R = F_v(N_v(O))
```

The original observation MUST remain available for verification.

---

## 7. Calculation Lifecycle

```mermaid
flowchart TD
    A[Accepted Observation] --> B[Resolve Formula Profile]
    B --> C[Validate Profile]
    C --> D[Extract Required Inputs]
    D --> E[Validate Units and Semantics]
    E --> F{Required Inputs Known?}
    F -->|No| G[Apply Missing-value Policy]
    F -->|Yes| H[Evaluate Expression]
    G --> H
    G --> I[Unavailable Result]
    H --> J{Arithmetic Valid?}
    J -->|No| K[Apply Arithmetic Error Policy]
    J -->|Yes| L[Round Output]
    L --> M[Classify Result]
    M --> N[Calculation Result]
    I --> N
    K --> N
    N --> O[RP-AUDIT]
```

Invalid observations or invalid profiles MUST be rejected before successful calculation.

---

## 8. Indicator Registry

RRAP defines the following indicator family.

| Indicator | Name | Classification | v0.1 |
|---|---|---|---|
| RP-E | Empirical Resource Index | Experimental index | Core |
| RP-I | Reasoning Intensity Index | Experimental index | Core |
| RP-J | Reasoning Energy | Physical quantity | Core |
| RP-S | Reasoning Saving | Comparative indicator | Reserved |
| RP-Q | Reasoning Quote | Estimated consumption | Reserved |
| RP-B | Reasoning Budget | Authorized budget | Reserved |
| RP-A | Reasoning Actual | Actual resource expenditure | Reserved |

RP-E, RP-I, and RP-J MUST NOT be treated as interchangeable units.

---

## 9. Formula Profile Model

A formula profile is an immutable calculation contract.

Each profile MUST contain the following fields.

| Field | Type | Required |
|---|---|---|
| protocol | string | Yes |
| version | string | Yes |
| profile_id | string | Yes |
| profile_version | string | Yes |
| indicator | string | Yes |
| classification | string | Yes |
| description | string | Yes |
| required_inputs | array | Yes |
| coefficients | object | Yes |
| expression | object | Yes |
| arithmetic | object | Yes |
| missing_value_policy | string | Yes |
| division_by_zero_policy | string | Yes |
| output_unit | string | Yes |
| aggregation_policy | string | Yes |
| calibration_scope | object | Yes |
| normalization_version | string | Yes |

The normative machine-readable representation is defined by:

`schemas/formula-profile.schema.json`

---

## 10. Profile Identity

A formula profile is uniquely identified by:

```text
profile_id + profile_version
```

Example:

```json
{
  "profile_id": "RP-E-001",
  "profile_version": "1.0.0"
}
```

Profile versions are independent of the RRAP protocol version.

For example:

```text
RRAP protocol version : 0.1
Formula profile ID    : RP-E-001
Formula version       : 1.0.0
```

A formula profile version MUST NOT be overwritten.

Profiles sharing the same identifier and version MUST have identical canonical content.

Conflicting definitions MUST be rejected.

---

## 11. Profile Classification

The following profile classifications are supported.

| Classification | Meaning |
|---|---|
| experimental | Formula requires empirical evaluation or calibration |
| calibrated | Formula has documented empirical calibration |
| physical | Output represents a declared physical quantity |

The initial RP-E and RP-I profiles MUST use the experimental classification.

The initial RP-J profile MUST use the physical classification.

A physical classification does not imply that every input measurement is accurate or directly measured.

A calibrated classification MUST be supported by documented evidence.

RRAP v0.1 does not define a certification authority for calibrated profiles.

---

## 12. Required Input Definition

Every formula profile MUST declare its required observation inputs.

Example:

```json
{
  "required_inputs": [
    {
      "field": "input_tokens",
      "unit": "token"
    },
    {
      "field": "visible_output_tokens",
      "unit": "token"
    },
    {
      "field": "reasoning_tokens",
      "unit": "token"
    },
    {
      "field": "tool_calls",
      "unit": "count"
    }
  ]
}
```

Each field MUST refer to a supported RP-LOG core metric.

Required input fields MUST be unique.

All observation fields referenced by an expression MUST appear in required_inputs.

Unused required inputs SHOULD be rejected to avoid misleading completeness requirements.

Input units MUST match the corresponding RP-LOG metric definitions.

---

## 13. Core Input Fields

| Field | Unit | Input Type |
|---|---|---|
| input_tokens | token | Integer |
| visible_output_tokens | token | Integer |
| reasoning_tokens | token | Integer |
| latency_ms | ms | Decimal |
| tool_calls | count | Integer |
| accelerator_seconds | device-second | Decimal |
| energy_joule | J | Decimal |

RP-FORMULA MUST use the metric names defined by RP-LOG.

Provider-specific fields MUST be normalized by an appropriate observation adapter before normative calculation.

---

## 14. Input Normalization

The initial normalization procedure is identified as:

```text
RP-NORM-001
```

Normalization MUST be deterministic.

For each required input, the procedure MUST:

1. Resolve the corresponding observation metric.
2. Validate its unit.
3. Validate its measurement state.
4. Validate its numerical type.
5. Preserve its measurement value.
6. Preserve applicable provenance.
7. Resolve its effective observation boundary.
8. Preserve applicable measurement semantics.

The normalization procedure MUST NOT:

- Fabricate observations.
- Introduce implicit unit conversion.
- Convert unknown values into zero.
- Silently remove observation boundaries.
- Alter measurement states.
- Infer reasoning quality from resource measurements.

Profile-specific mathematical normalization, such as division by a reference constant, MUST be represented in the calculation expression.

---

## 15. Normalized Input Snapshot

A normalized input snapshot MUST preserve the observation identity and required calculation inputs.

Example:

```json
{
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
  }
}
```

This example illustrates the numerical input portion of a snapshot.

The complete receipt representation MUST also preserve the applicable boundary, provenance, and measurement semantics defined by RP-AUDIT.

The verifier MUST be able to reconstruct the normalized snapshot from the referenced observation and normalization procedure.

---

## 16. Token Compatibility

Formulas referencing multiple token categories MUST verify the applicable token accounting semantics.

The following RP-LOG token overlap states are recognized:

```text
disjoint
overlapping
unknown
```

The initial RP-E and RP-I profiles require disjoint token accounting whenever all referenced token values are known.

An observation with overlapping token categories MUST NOT be used to produce a complete additive token-based resource result.

If token overlap cannot be resolved, the calculation MUST return an unavailable result.

RP-FORMULA MUST NOT silently redefine provider token categories.

Any necessary provider-specific token transformation MUST be performed and documented at the observation layer.

---

## 17. Declarative Expression Model

Formula expressions MUST use a restricted JSON expression tree.

The expression tree consists of:

- Field references
- Coefficient references
- Decimal constants
- Arithmetic operator nodes

Example:

```json
{
  "op": "add",
  "args": [
    {
      "field": "input_tokens"
    },
    {
      "field": "visible_output_tokens"
    }
  ]
}
```

This expression represents:

```math
T_i + T_o
```

Expression trees MUST NOT contain executable source code.

---

## 18. Expression Node Types

Every expression node MUST conform to exactly one supported node type.

### 18.1 Field Reference

```json
{
  "field": "input_tokens"
}
```

A field reference MUST resolve to a declared required input.

### 18.2 Coefficient Reference

```json
{
  "coefficient": "w_input"
}
```

A coefficient reference MUST resolve to a declared profile coefficient.

### 18.3 Decimal Constant

```json
{
  "constant": "1000"
}
```

Constants MUST use decimal strings.

Binary floating-point constants MUST NOT be used in formula expression definitions.

### 18.4 Operator Node

```json
{
  "op": "multiply",
  "args": [
    {
      "coefficient": "w_input"
    },
    {
      "field": "input_tokens"
    }
  ]
}
```

Operator nodes MUST contain an allowed operator and its required arguments.

### 18.5 Node Exclusivity

The following expression is invalid:

```json
{
  "field": "input_tokens",
  "constant": "1000"
}
```

A node MUST NOT represent multiple node types simultaneously.

Unsupported node properties MUST be rejected.

---

## 19. Allowed Arithmetic Operators

RP-FORMULA v0.1 supports the following operators.

| Operator | Symbol | Arity |
|---|---|---|
| add | + | 2 or more |
| subtract | - | Exactly 2 |
| multiply | * | 2 or more |
| divide | / | Exactly 2 |

Field references, coefficient references, and constants are terminal expression nodes.

### 19.1 Addition

```json
{
  "op": "add",
  "args": [
    {
      "constant": "10"
    },
    {
      "constant": "20"
    }
  ]
}
```

Result:

```text
30
```

### 19.2 Subtraction

```json
{
  "op": "subtract",
  "args": [
    {
      "constant": "20"
    },
    {
      "constant": "5"
    }
  ]
}
```

Result:

```text
15
```

### 19.3 Multiplication

```json
{
  "op": "multiply",
  "args": [
    {
      "constant": "2"
    },
    {
      "constant": "5"
    }
  ]
}
```

Result:

```text
10
```

### 19.4 Division

```json
{
  "op": "divide",
  "args": [
    {
      "constant": "10"
    },
    {
      "constant": "4"
    }
  ]
}
```

Result:

```text
2.5
```

---

## 20. Unsupported Operations

RP-FORMULA v0.1 MUST NOT execute:

- Arbitrary Python code
- JavaScript expressions
- Shell commands
- Dynamic imports
- Network requests
- File access
- Database queries
- Recursive function definitions
- User-defined executable functions
- Random number generation
- System clock operations

The following operators are outside the initial expression language:

- Exponentiation
- Logarithms
- Trigonometric functions
- Conditional expressions
- Iterative loops
- Statistical functions

Future extensions MAY introduce additional explicitly specified operators.

---

## 21. Expression Evaluation Order

Expression trees MUST be evaluated from child nodes toward their parent nodes.

Arguments MUST be evaluated in their declared array order.

For operators accepting multiple arguments, evaluation MUST proceed from left to right.

Example:

```text
add(a, b, c)
```

MUST be evaluated as:

```text
add(add(a, b), c)
```

Implementations MUST NOT reorder arguments or apply algebraic optimizations that change normative decimal arithmetic behavior.

Mathematically equivalent expressions MAY produce different rounded intermediate results under finite precision arithmetic.

The expression tree structure is therefore part of the immutable calculation contract.

---

## 22. Expression Safety Limits

The initial reference implementation MUST enforce bounded expression evaluation.

| Limit | v0.1 Value |
|---|---|
| Maximum expression depth | 32 |
| Maximum expression nodes | 256 |
| Maximum operator arguments | 32 |
| Maximum decimal constant digits | 34 |
| Maximum coefficient digits | 34 |

The root expression node has depth 1.

Every operator and terminal node contributes to the total node count.

Decimal digit limits count digits in the lexical representation, excluding the sign and decimal separator.

Profiles exceeding these limits MUST be rejected.

Expression trees MUST NOT contain cyclic references.

The evaluator MUST NOT recursively resolve arbitrary external expressions.

---

## 23. Decimal Arithmetic

Normative calculation MUST use base-10 decimal arithmetic.

Implementations MUST NOT use binary floating-point arithmetic for normative calculations.

The initial arithmetic configuration is:

```json
{
  "arithmetic": {
    "precision": 34,
    "rounding": "ROUND_HALF_EVEN",
    "output_scale": 6,
    "emin": -999,
    "emax": 999
  }
}
```

### 23.1 Arithmetic Fields

| Field | Meaning |
|---|---|
| precision | Maximum significant digits during arithmetic operations |
| rounding | Arithmetic and final rounding method |
| output_scale | Number of decimal places in the serialized result |
| emin | Minimum adjusted decimal exponent |
| emax | Maximum adjusted decimal exponent |

The initial profiles MUST use the declared initial arithmetic configuration.

---

## 24. Intermediate Arithmetic

Every arithmetic operator MUST apply the declared decimal context.

Intermediate results MUST NOT be rounded to the final output scale after each operation.

Instead:

1. Evaluate the operation using the declared significant-digit precision.
2. Apply the declared decimal rounding behavior.
3. Preserve the intermediate decimal result.
4. Continue expression evaluation.
5. Quantize the final result to the output scale.

Arithmetic exceptions MUST be handled explicitly.

The evaluator MUST NOT silently accept non-finite or out-of-range intermediate results.

---

## 25. Rounding

The initial profiles use:

```text
ROUND_HALF_EVEN
```

This rounding method rounds a halfway value toward the nearest even retained digit.

Examples at two decimal places:

| Input | Output |
|---|---|
| 1.234 | 1.23 |
| 1.235 | 1.24 |
| 1.245 | 1.24 |
| 1.255 | 1.26 |

The initial output scale is six decimal places.

Example:

```text
2000.5
```

MUST be serialized as:

```text
2000.500000
```

---

## 26. Numerical Representation

### 26.1 Observation Values

RP-LOG observation values use JSON numbers.

Implementations MUST parse decimal observations without introducing binary floating-point approximation.

### 26.2 Formula Constants

Formula constants and coefficients MUST use decimal strings.

Valid examples:

```json
{
  "constant": "0.5"
}
```

```json
{
  "coefficients": {
    "w_input": "1",
    "w_output": "2",
    "w_reasoning": "3"
  }
}
```

Formula decimal strings MUST NOT contain:

- Scientific notation
- NaN
- Infinity
- Leading plus signs
- Thousands separators
- Whitespace

A decimal string MUST match the following lexical pattern:

```text
^-?(0|[1-9][0-9]*)(\.[0-9]+)?$
```

### 26.3 Calculation Results

Available numerical results MUST be serialized as fixed-scale decimal strings.

Example:

```json
{
  "result": "2400.000000",
  "output_unit": "RP-E"
}
```

Unavailable results MUST use null.

### 26.4 Signed Zero

Negative zero MUST be normalized to positive zero in serialized calculation results.

For the initial profiles:

```text
-0.000000 -> 0.000000
```

---

## 27. Arithmetic Error Handling

The evaluator MUST detect:

- Division by zero
- Invalid decimal operations
- Non-finite results
- Arithmetic overflow
- Arithmetic underflow
- Unsupported expressions
- Unresolved field references
- Unresolved coefficient references

Invalid formula structures MUST be rejected.

Valid formulas that cannot be evaluated under the declared inputs MUST produce an explicit unavailable result when permitted by the profile.

Arithmetic failures MUST NOT be converted into zero consumption.

Subnormal arithmetic results MUST NOT be accepted silently.

The final result MUST remain representable within the declared arithmetic context.

---

## 28. Missing-value Policies

RP-FORMULA recognizes three missing-value policies.

| Policy | Meaning | v0.1 Support |
|---|---|---|
| strict | Missing required input prevents calculation | Required |
| partial | Calculate an explicitly defined partial expression | Reserved |
| substitution | Apply an explicitly defined substitute value | Reserved |

The initial profiles MUST use:

```json
{
  "missing_value_policy": "strict"
}
```

The partial and substitution identifiers are reserved in v0.1.

An implementation MUST NOT accept them as executable policies without an explicit extension specification.

---

## 29. Strict Missing-value Handling

If a required observation has:

```json
{
  "value": null,
  "state": "unknown"
}
```

The calculation MUST return:

```json
{
  "status": "unavailable",
  "result": null,
  "reason": "missing_required_input"
}
```

The unavailable result MUST identify the missing input fields.

Unknown fields not required by the active profile MUST NOT prevent calculation.

Example:

```text
Energy observation: unknown
RP-E required inputs: all known
```

RP-E calculation MAY complete because energy is not required by the initial RP-E profile.

RP-J calculation MUST remain unavailable when energy is unknown.

---

## 30. Division-by-zero Policy

The following division-by-zero policies are recognized.

| Policy | Meaning |
|---|---|
| unavailable | Return an unavailable calculation result |
| reject | Reject the calculation attempt |

The initial profiles MUST use:

```json
{
  "division_by_zero_policy": "unavailable"
}
```

Example:

```json
{
  "op": "divide",
  "args": [
    {
      "constant": "10"
    },
    {
      "constant": "0"
    }
  ]
}
```

Expected outcome:

```json
{
  "status": "unavailable",
  "result": null,
  "reason": "division_by_zero"
}
```

Division by zero MUST NOT produce:

- Zero
- Infinity
- NaN
- An arbitrary substitute value
- A successful accounting result

A constant zero denominator SHOULD be detected during profile validation where possible.

---

## 31. Calculation Status

The following result statuses are defined.

| Status | Meaning |
|---|---|
| complete | All required inputs are known and calculation succeeded |
| partial | A declared partial calculation was performed |
| unavailable | Required information or valid calculation conditions are unavailable |
| invalid | Input or profile violates mandatory requirements |

The initial strict profiles produce complete, unavailable, or invalid outcomes.

Partial calculation is reserved for a future extension.

Invalid outcomes MUST NOT be admitted to the accepted calculation receipt or accounting record stores.

A complete result MAY contain estimated or provider-reported inputs.

Complete does not mean directly measured.

---

## 32. Result Classification

Calculation status MUST remain independent of measurement quality.

For example:

```text
All required inputs known
One required input estimated
Calculation succeeds
```

The result status is:

```text
complete
```

However, the measurement-state summary MUST disclose the estimated input.

The calculation result MUST NOT be relabeled as a directly measured resource quantity.

---

## 33. Measurement Completeness

Each calculation result MUST identify:

- Required input fields
- Known required input fields
- Unknown required input fields
- Estimated required input fields
- Provider-reported required input fields
- Directly measured required input fields

Example:

```json
{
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
  }
}
```

Completeness MUST be calculated relative to the active profile.

It MUST NOT be interpreted as complete visibility into every resource consumed by an execution.

---

## 34. Initial Profile Registry

RRAP v0.1 defines three initial calculation profiles.

| Profile ID | Version | Indicator | Classification |
|---|---|---|---|
| RP-E-001 | 1.0.0 | RP-E | experimental |
| RP-I-001 | 1.0.0 | RP-I | experimental |
| RP-J-001 | 1.0.0 | RP-J | physical |

The registry is maintained in:

`registry/formula-profiles.json`

The initial coefficients are synthetic experimental reference values.

They are provided for deterministic implementation testing.

They MUST NOT be presented as universally calibrated computational costs.

---

## 35. RP-E-001 — Empirical Resource Index

### 35.1 Purpose

RP-E-001 defines an experimental additive resource consumption index.

Its purpose is to establish a reproducible accounting example based on observed token counts and tool invocation counts.

### 35.2 Formula

```math
RP_E = w_iT_i+w_oT_o+w_rT_r+w_cC
```

Where:

- `Ti`: input tokens
- `To`: visible output tokens
- `Tr`: reasoning tokens
- `C`: tool calls

### 35.3 Initial Coefficients

| Coefficient | Symbol | Value |
|---|---|---|
| w_input | wi | 1 |
| w_output | wo | 2 |
| w_reasoning | wr | 3 |
| w_tool_call | wc | 50 |

The initial formula is therefore:

```math
RP_E=T_i+2T_o+3T_r+50C
```

The coefficients are expressed in profile-defined index contributions per corresponding input unit.

They do not represent joules, monetary prices, or measured computational operations.

### 35.4 Formula Profile

```json
{
  "protocol": "RP-FORMULA",
  "version": "0.1",
  "profile_id": "RP-E-001",
  "profile_version": "1.0.0",
  "indicator": "RP-E",
  "classification": "experimental",
  "description": "Experimental additive token and tool resource index",
  "required_inputs": [
    {
      "field": "input_tokens",
      "unit": "token"
    },
    {
      "field": "visible_output_tokens",
      "unit": "token"
    },
    {
      "field": "reasoning_tokens",
      "unit": "token"
    },
    {
      "field": "tool_calls",
      "unit": "count"
    }
  ],
  "coefficients": {
    "w_input": "1",
    "w_output": "2",
    "w_reasoning": "3",
    "w_tool_call": "50"
  },
  "expression": {
    "op": "add",
    "args": [
      {
        "op": "multiply",
        "args": [
          {
            "coefficient": "w_input"
          },
          {
            "field": "input_tokens"
          }
        ]
      },
      {
        "op": "multiply",
        "args": [
          {
            "coefficient": "w_output"
          },
          {
            "field": "visible_output_tokens"
          }
        ]
      },
      {
        "op": "multiply",
        "args": [
          {
            "coefficient": "w_reasoning"
          },
          {
            "field": "reasoning_tokens"
          }
        ]
      },
      {
        "op": "multiply",
        "args": [
          {
            "coefficient": "w_tool_call"
          },
          {
            "field": "tool_calls"
          }
        ]
      }
    ]
  },
  "arithmetic": {
    "precision": 34,
    "rounding": "ROUND_HALF_EVEN",
    "output_scale": 6,
    "emin": -999,
    "emax": 999
  },
  "missing_value_policy": "strict",
  "division_by_zero_policy": "unavailable",
  "output_unit": "RP-E",
  "aggregation_policy": "additive",
  "calibration_scope": {
    "scope_id": "experimental-reference",
    "status": "uncalibrated",
    "description": "Synthetic reference coefficients for deterministic testing"
  },
  "normalization_version": "RP-NORM-001"
}
```

### 35.5 Calculation Example

Given:

```text
Input tokens:          1000
Visible output tokens:  400
Reasoning tokens:       200
Tool calls:               0
```

Calculation:

```math
RP_E=1000+2(400)+3(200)+50(0)
```

```math
RP_E=2400
```

Serialized result:

```json
{
  "status": "complete",
  "result": "2400.000000",
  "output_unit": "RP-E",
  "reason": null
}
```

### 35.6 Accounting Boundary

RP-E-001 does not directly account for:

- Hardware type
- Accelerator utilization
- Cache efficiency
- Latency
- Energy consumption
- Network usage
- Actual tool execution complexity

Its additive nature applies to its defined index contributions only.

Tool-call contributions MUST NOT be described as direct measurements of tool resource consumption.

---

## 36. RP-I-001 — Reasoning Intensity Index

### 36.1 Purpose

RP-I-001 defines an experimental multiplicative activity index.

The profile evaluates selected normalized resource characteristics.

It is not a measurement of reasoning quality, intelligence, or semantic depth.

### 36.2 Formula

```math
RP_I=TC\times CF\times TF\times DF
```

Where:

- `TC`: normalized token activity factor
- `CF`: normalized accelerator activity factor
- `TF`: normalized elapsed-time factor
- `DF`: normalized tool activity factor

### 36.3 Token Activity Factor

```math
TC=\frac{T_i+T_o+T_r}{T_{ref}}
```

Initial reference:

```math
T_{ref}=1000
```

### 36.4 Accelerator Activity Factor

```math
CF=\frac{G}{G_{ref}}
```

Initial reference:

```math
G_{ref}=1
```

Where the reference unit is device-second.

### 36.5 Temporal Activity Factor

```math
TF=\frac{L}{L_{ref}}
```

Initial reference:

```math
L_{ref}=1000
```

Where the reference unit is milliseconds.

### 36.6 Tool Activity Factor

```math
DF=1+\frac{C}{C_{ref}}
```

Initial reference:

```math
C_{ref}=10
```

The baseline term 1 prevents the absence of tool calls from automatically reducing the entire index to zero.

### 36.7 Combined Formula

```math
RP_I=
\left(\frac{T_i+T_o+T_r}{1000}\right)
\left(\frac{G}{1}\right)
\left(\frac{L}{1000}\right)
\left(1+\frac{C}{10}\right)
```

### 36.8 Initial Reference Constants

| Coefficient | Value | Reference Unit |
|---|---|---|
| token_reference | 1000 | token |
| accelerator_reference | 1 | device-second |
| latency_reference | 1000 | ms |
| tool_reference | 10 | count |

All four factors are dimensionless ratios.

The result is a dimensionless experimental index.

### 36.9 Formula Profile

```json
{
  "protocol": "RP-FORMULA",
  "version": "0.1",
  "profile_id": "RP-I-001",
  "profile_version": "1.0.0",
  "indicator": "RP-I",
  "classification": "experimental",
  "description": "Experimental multiplicative resource activity index",
  "required_inputs": [
    {
      "field": "input_tokens",
      "unit": "token"
    },
    {
      "field": "visible_output_tokens",
      "unit": "token"
    },
    {
      "field": "reasoning_tokens",
      "unit": "token"
    },
    {
      "field": "accelerator_seconds",
      "unit": "device-second"
    },
    {
      "field": "latency_ms",
      "unit": "ms"
    },
    {
      "field": "tool_calls",
      "unit": "count"
    }
  ],
  "coefficients": {
    "token_reference": "1000",
    "accelerator_reference": "1",
    "latency_reference": "1000",
    "tool_reference": "10"
  },
  "expression": {
    "op": "multiply",
    "args": [
      {
        "op": "divide",
        "args": [
          {
            "op": "add",
            "args": [
              {
                "field": "input_tokens"
              },
              {
                "field": "visible_output_tokens"
              },
              {
                "field": "reasoning_tokens"
              }
            ]
          },
          {
            "coefficient": "token_reference"
          }
        ]
      },
      {
        "op": "divide",
        "args": [
          {
            "field": "accelerator_seconds"
          },
          {
            "coefficient": "accelerator_reference"
          }
        ]
      },
      {
        "op": "divide",
        "args": [
          {
            "field": "latency_ms"
          },
          {
            "coefficient": "latency_reference"
          }
        ]
      },
      {
        "op": "add",
        "args": [
          {
            "constant": "1"
          },
          {
            "op": "divide",
            "args": [
              {
                "field": "tool_calls"
              },
              {
                "coefficient": "tool_reference"
              }
            ]
          }
        ]
      }
    ]
  },
  "arithmetic": {
    "precision": 34,
    "rounding": "ROUND_HALF_EVEN",
    "output_scale": 6,
    "emin": -999,
    "emax": 999
  },
  "missing_value_policy": "strict",
  "division_by_zero_policy": "unavailable",
  "output_unit": "RP-I",
  "aggregation_policy": "non_additive",
  "calibration_scope": {
    "scope_id": "experimental-reference",
    "status": "uncalibrated",
    "description": "Synthetic reference factors for experimental activity analysis"
  },
  "normalization_version": "RP-NORM-001"
}
```

### 36.10 Calculation Example

Given:

```text
Input tokens:          1000
Visible output tokens:  400
Reasoning tokens:       200
Accelerator seconds:      2
Latency milliseconds:  5000
Tool calls:               3
```

Factors:

```math
TC=\frac{1600}{1000}=1.6
```

```math
CF=\frac{2}{1}=2
```

```math
TF=\frac{5000}{1000}=5
```

```math
DF=1+\frac{3}{10}=1.3
```

Result:

```math
RP_I=1.6\times2\times5\times1.3
```

```math
RP_I=20.8
```

Serialized result:

```json
{
  "status": "complete",
  "result": "20.800000",
  "output_unit": "RP-I",
  "reason": null
}
```

### 36.11 Analytical Limitations

RP-I-001 MUST remain non-additive.

Its multiplicative structure may amplify correlated resource observations.

For example, accelerator duration and elapsed latency MAY describe related aspects of the same execution.

Higher latency increases this experimental index even when the latency results from waiting rather than useful computation.

A known zero accelerator measurement produces a zero index under this profile, even when CPU or other non-accelerator resources were consumed.

The index MUST NOT be interpreted as:

- Total resource expenditure
- Resource efficiency
- Reasoning quality
- Reasoning depth
- Physical energy
- A validated measure of activity per unit time

Alternative factor definitions require new profile versions.

---

## 37. RP-J-001 — Reasoning Energy

### 37.1 Purpose

RP-J-001 preserves an externally supplied energy observation as a physical quantity.

Its unit is joule.

### 37.2 Theoretical Definition

```math
RP_J=\int_0^tP(\tau)d\tau
```

### 37.3 Initial Calculation Model

RP-FORMULA v0.1 does not perform numerical integration.

The initial profile uses:

```math
RP_J=E_{observed}
```

### 37.4 Formula Profile

```json
{
  "protocol": "RP-FORMULA",
  "version": "0.1",
  "profile_id": "RP-J-001",
  "profile_version": "1.0.0",
  "indicator": "RP-J",
  "classification": "physical",
  "description": "Pass-through energy observation expressed in joules",
  "required_inputs": [
    {
      "field": "energy_joule",
      "unit": "J"
    }
  ],
  "coefficients": {},
  "expression": {
    "field": "energy_joule"
  },
  "arithmetic": {
    "precision": 34,
    "rounding": "ROUND_HALF_EVEN",
    "output_scale": 6,
    "emin": -999,
    "emax": 999
  },
  "missing_value_policy": "strict",
  "division_by_zero_policy": "unavailable",
  "output_unit": "J",
  "aggregation_policy": "additive",
  "calibration_scope": {
    "scope_id": "physical-energy",
    "status": "not_applicable",
    "description": "Direct representation of supplied energy observations"
  },
  "normalization_version": "RP-NORM-001"
}
```

### 37.5 Calculation Example

Given:

```json
{
  "value": 125.5,
  "state": "measured",
  "unit": "J"
}
```

Assuming a valid declared energy boundary:

```math
RP_J=125.5
```

Serialized result:

```json
{
  "status": "complete",
  "result": "125.500000",
  "output_unit": "J",
  "reason": null
}
```

### 37.6 Unknown Energy

Given:

```json
{
  "value": null,
  "state": "unknown",
  "unit": "J"
}
```

Expected result:

```json
{
  "status": "unavailable",
  "result": null,
  "output_unit": "J",
  "reason": "missing_required_input"
}
```

### 37.7 Measurement Quality

RP-J MUST preserve the original measurement state.

An estimated energy observation MUST remain distinguishable from a directly measured energy observation.

A physical unit does not guarantee physical measurement accuracy.

RP-J MUST preserve the applicable energy attribution boundary.

---

## 38. Profile-specific Eligibility

The initial profiles have the following eligibility requirements.

| Profile | Required Semantic Conditions |
|---|---|
| RP-E-001 | Compatible units and disjoint token accounting |
| RP-I-001 | Compatible units, disjoint token accounting, declared latency scope and accelerator attribution |
| RP-J-001 | Compatible energy unit and declared energy boundary |

A valid observation MAY be ineligible for a particular calculation profile.

Unknown required semantics MUST result in an unavailable calculation when they prevent interpretation of the requested indicator.

Malformed or contradictory semantics MUST be rejected as invalid.

---

## 39. Non-negative Consumption Results

The initial RRAP resource profiles MUST produce non-negative numerical results.

If a calculation produces a negative resource result:

- The result MUST NOT be classified as complete.
- The result MUST NOT enter an additive resource ledger.
- The calculation attempt MUST identify the invalid result condition.

Negative accounting adjustments belong to RP-LEDGER.

They do not represent negative observed resource consumption.

---

## 40. Aggregation Policies

Every profile MUST declare its aggregation policy.

| Policy | Meaning |
|---|---|
| additive | Compatible non-overlapping results MAY be summed |
| non_additive | Results MUST NOT be summed as resource balances |

The initial policies are:

| Profile | Aggregation |
|---|---|
| RP-E-001 | additive |
| RP-I-001 | non_additive |
| RP-J-001 | additive |

An additive policy does not independently establish accounting compatibility.

RP-LEDGER MUST additionally verify:

- Indicator identity
- Output unit
- Profile identity
- Profile version
- Profile hash
- Calibration scope
- Observation boundaries
- Resource attribution
- Non-overlapping execution coverage

---

## 41. Unit Separation

The initial output units are:

```text
RP-E
RP-I
J
```

RP-E and RP-I are profile-dependent index labels.

J is a physical energy unit.

The following operation is invalid:

```text
RP-E + RP-I + J
```

The following operation is also invalid:

```text
RP-E version 1.0.0 + RP-E version 1.1.0
```

unless an explicitly defined compatibility mechanism permits such aggregation.

RRAP v0.1 does not define automatic conversion between profile versions.

---

## 42. Calibration Scope

Every profile MUST declare its calibration scope.

Example:

```json
{
  "calibration_scope": {
    "scope_id": "experimental-reference",
    "status": "uncalibrated",
    "description": "Synthetic coefficients for reference testing"
  }
}
```

### 42.1 Calibration Fields

| Field | Type | Required |
|---|---|---|
| scope_id | string | Yes |
| status | string | Yes |
| description | string | Yes |
| evidence_ref | string | Conditional |

### 42.2 Calibration Status

| Status | Meaning |
|---|---|
| uncalibrated | No documented empirical calibration |
| calibrated | Documented calibration is available |
| not_applicable | Index calibration is not applicable to the formula |

A calibrated status MUST include an evidence_ref.

The initial RP-E and RP-I profiles MUST remain uncalibrated.

The initial RP-J profile uses not_applicable because it preserves an externally supplied physical energy quantity.

Measurement equipment and attribution methods MAY still require independent calibration.

### 42.3 Cross-platform Comparison

An identical formula MAY produce numerical results for different AI models.

Such results MUST NOT automatically be interpreted as equivalent physical or computational expenditure.

Model independence of representation does not establish measurement equivalence.

---

## 43. Formula Profile Evolution

Formula coefficients MAY change as experimental evidence becomes available.

Example:

```text
RP-E-001 v1.0.0
    |
    +-- input weight:     1
    +-- output weight:    2
    +-- reasoning weight: 3
    +-- tool-call weight: 50

RP-E-001 v1.1.0
    |
    +-- input weight:     1
    +-- output weight:    2.5
    +-- reasoning weight: 4
    +-- tool-call weight: 50
```

The second profile is an illustrative version-change fixture.

It is not an additional empirically calibrated initial profile.

Both profile definitions MUST remain available when historical calculations reference them.

---

## 44. Historical Calculation Example

Given an immutable observation:

```text
Input tokens:          1000
Visible output tokens:  400
Reasoning tokens:       200
Tool calls:               0
```

Under RP-E-001 v1.0.0:

```math
R_1=1000+2(400)+3(200)=2400
```

Under the illustrative RP-E-001 v1.1.0:

```math
R_2=1000+2.5(400)+4(200)=2800
```

Both results MAY be valid under their respective calculation contracts.

```text
Observation Event
       |
       +-- RP-E-001 v1.0.0 -> 2400
       |
       +-- RP-E-001 v1.1.0 -> 2800
```

A historical calculation using v1.0.0 MUST continue to reproduce 2400.

The new result MUST NOT overwrite the historical result.

The two results MUST NOT be summed as independent consumption of the same execution.

---

## 45. Immutable Profile Registry

The profile registry MUST preserve every accepted formula profile version required for historical verification.

Registry operations MAY include:

- Register profile
- Resolve profile
- List profile versions
- Retrieve historical profile
- Verify profile identity

The registry MUST NOT silently replace an existing profile definition.

Registering an identical canonical profile under the same identity MAY be treated as an idempotent operation.

Registering different content under an existing identity MUST be rejected.

Canonical comparison is defined by RP-AUDIT.

---

## 46. Formula Profile Validation

A profile MUST be validated before calculation.

Validation MUST include:

1. Protocol identity.
2. Protocol version.
3. Profile identifier.
4. Profile version.
5. Supported indicator.
6. Supported classification.
7. Required input definitions.
8. Input unit compatibility.
9. Coefficient representation.
10. Expression node validity.
11. Expression operator validity.
12. Expression argument counts.
13. Field reference resolution.
14. Coefficient reference resolution.
15. Expression safety limits.
16. Arithmetic configuration.
17. Missing-value policy.
18. Division-by-zero policy.
19. Output unit compatibility.
20. Aggregation policy.
21. Calibration scope.
22. Normalization version.

Malformed formula profiles MUST be rejected before evaluation.

Profile validation does not establish empirical correctness or scientific validity.

---

## 47. Calculation Result Model

A calculation result MUST identify:

- Observation event identifier
- Formula profile identifier
- Formula profile version
- Indicator
- Output unit
- Calculation status
- Numerical result
- Reason for unavailable or invalid outcomes
- Measurement completeness
- Aggregation policy
- Calibration scope

Example:

```json
{
  "observation_event_id": "evt-001",
  "profile_id": "RP-E-001",
  "profile_version": "1.0.0",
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
  }
}
```

The complete calculation receipt structure is defined by RP-AUDIT.

---

## 48. Calculation Reason Codes

The following machine-readable reason codes are defined.

| Reason | Meaning |
|---|---|
| missing_required_input | Required observation is unknown |
| unresolved_token_overlap | Token overlap cannot be resolved |
| missing_measurement_semantics | Required semantic information is unavailable |
| division_by_zero | Division denominator is zero |
| arithmetic_overflow | Arithmetic result exceeds supported range |
| arithmetic_underflow | Arithmetic result falls below supported range |
| invalid_arithmetic | Decimal evaluation failed |
| negative_result | Resource calculation produced a negative value |
| invalid_observation | Observation violates mandatory requirements |
| invalid_profile | Formula profile violates mandatory requirements |
| unknown_profile | Referenced profile cannot be resolved |

A complete result MUST use null for the reason field.

Unavailable and invalid results MUST identify an applicable reason.

Diagnostic messages MAY provide additional human-readable information.

---

## 49. Deterministic Failure Precedence

When multiple calculation conditions fail simultaneously, the reference implementation MUST use the following processing order.

1. Resolve and validate the observation.
2. Resolve and validate the formula profile.
3. Validate required input fields and units.
4. Detect unknown required inputs.
5. Validate profile-specific measurement semantics.
6. Evaluate the expression in declared order.
7. Validate arithmetic results.
8. Apply final output rounding.
9. Validate the final resource result.

The first failing stage determines the primary result status and reason.

Additional diagnostics MAY identify other detected conditions.

This processing order MUST NOT change between calculations using the same normalization and profile versions.

---

## 50. Deterministic Evaluation Procedure

The reference evaluator follows this logical procedure.

```text
FUNCTION calculate(observation, profile):

    validate observation

    validate profile

    extract required inputs

    validate input units

    build normalized input snapshot

    IF required input is unknown:
        return unavailable result

    validate measurement semantics

    create declared decimal context

    evaluate expression tree

    IF division by zero:
        apply division-by-zero policy

    IF arithmetic result is invalid:
        return unavailable result

    IF unrounded result is negative:
        reject result

    quantize final result

    normalize signed zero

    classify measurement completeness

    return complete calculation result
```

This procedure is explanatory pseudocode.

It MUST NOT be interpreted as a requirement to execute embedded source code.

---

## 51. Integration with RP-LOG

RP-FORMULA consumes accepted RP-LOG observation events.

The calculation process MUST preserve:

- Observation event identifier
- Original observation values
- Measurement states
- Resource units
- Observation boundaries
- Measurement provenance
- Token accounting semantics

RP-FORMULA MUST NOT overwrite or silently repair accepted observation events.

When an observation requires correction, the correction mechanism defined by RP-LOG MUST be used.

---

## 52. Integration with RP-AUDIT

RP-AUDIT verifies that a calculation result corresponds to its original observation and formula profile.

The calculation layer MUST provide sufficient information for:

- Observation hash verification
- Input snapshot reconstruction
- Input snapshot hash verification
- Formula profile hash verification
- Deterministic recalculation
- Calculation result comparison
- Result status comparison
- Measurement completeness comparison

A calculation with a correct numerical output but incorrect observation binding MUST NOT pass verification.

---

## 53. Integration with RP-LEDGER

RP-FORMULA produces resource indicators.

RP-LEDGER determines accounting admission.

The following conditions are necessary for standard additive accounting:

```text
Valid Observation
        +
Valid Formula Profile
        +
Complete Calculation
        +
Verified Receipt
        +
Additive Policy
        +
Compatible Accounting Boundary
        =
Potential Ledger Admission
```

Duplicate and overlap checks remain mandatory.

RP-I-001 MUST NOT enter the standard additive resource balance.

Unavailable results MAY remain available as verified diagnostic or analytical records.

---

## 54. Security Considerations

Formula profiles are untrusted input until validated.

Implementations MUST NOT use general-purpose expression execution functions to evaluate formula profiles.

Prohibited implementation approaches include:

```text
eval
exec
dynamic source compilation
unrestricted expression interpreters
```

Implementations SHOULD enforce:

- Expression depth limits
- Expression node limits
- Numeric input limits
- Decimal arithmetic limits
- Input document size limits
- Explicit operator dispatch
- Controlled error handling
- Duplicate JSON property detection

Duplicate JSON object keys MUST be rejected before canonical hashing or profile interpretation.

These controls reduce the risk of resource exhaustion and ambiguous profile interpretation.

They do not independently guarantee secure deployment.

---

## 55. Error Registry

| Code | Meaning |
|---|---|
| RPF-E001 | Unsupported protocol version |
| RPF-E002 | Invalid formula profile |
| RPF-E003 | Unresolved formula profile |
| RPF-E004 | Profile identity conflict |
| RPF-E005 | Invalid required input definition |
| RPF-E006 | Incompatible input unit |
| RPF-E007 | Missing required input |
| RPF-E008 | Invalid coefficient |
| RPF-E009 | Unsupported expression operator |
| RPF-E010 | Invalid expression structure |
| RPF-E011 | Unresolved field reference |
| RPF-E012 | Unresolved coefficient reference |
| RPF-E013 | Expression safety limit exceeded |
| RPF-E014 | Invalid arithmetic configuration |
| RPF-E015 | Division by zero |
| RPF-E016 | Invalid decimal operation |
| RPF-E017 | Arithmetic range exceeded |
| RPF-E018 | Invalid negative result |
| RPF-E019 | Invalid aggregation policy |
| RPF-E020 | Unresolved token overlap |
| RPF-E021 | Missing measurement semantics |
| RPF-E022 | Invalid calibration scope |
| RPF-E023 | Unsupported normalization version |
| RPF-E024 | Unsupported missing-value policy |

Error records SHOULD identify the affected profile and observation.

An unavailable calculation MUST remain distinguishable from an invalid profile or malformed observation.

---

## 56. Reference Validation Cases

The reference validator SHOULD cover the following scenarios.

| Test ID | Scenario | Expected |
|---|---|---|
| F-T001 | Valid RP-E profile | PASS |
| F-T002 | Valid RP-I profile | PASS |
| F-T003 | Valid RP-J profile | PASS |
| F-T004 | RP-E calculation equals 2400.000000 | PASS |
| F-T005 | RP-I calculation equals 20.800000 | PASS |
| F-T006 | RP-J calculation equals 125.500000 | PASS |
| F-T007 | Repeated deterministic calculation | PASS |
| F-T008 | Historical formula reproduction | PASS |
| F-T009 | Known zero input | PASS |
| F-T010 | Unknown required input | UNAVAILABLE |
| F-T011 | Unknown unused input | PASS |
| F-T012 | Estimated required input | PASS |
| F-T013 | Failed execution calculation | PASS |
| F-T014 | Division by zero under default policy | UNAVAILABLE |
| F-T015 | Unsupported operator | REJECT |
| F-T016 | Arbitrary executable expression | REJECT |
| F-T017 | Unresolved field reference | REJECT |
| F-T018 | Unresolved coefficient reference | REJECT |
| F-T019 | Invalid operator argument count | REJECT |
| F-T020 | Expression depth exceeded | REJECT |
| F-T021 | Expression node count exceeded | REJECT |
| F-T022 | Non-finite coefficient | REJECT |
| F-T023 | Incompatible input unit | REJECT |
| F-T024 | Negative resource result | REJECT |
| F-T025 | Unresolved token overlap | UNAVAILABLE |
| F-T026 | Formula profile identity conflict | REJECT |
| F-T027 | Unsupported missing-value policy | REJECT |
| F-T028 | Missing calibration evidence | REJECT |
| F-T029 | Half-even rounding behavior | PASS |
| F-T030 | Negative zero normalization | PASS |
| F-T031 | Non-additive ledger admission | REJECT |
| F-T032 | Mixed profile balance aggregation | REJECT |
| F-T033 | Duplicate JSON property | REJECT |
| F-T034 | Missing energy boundary | UNAVAILABLE |

F-T031 and F-T032 require integration with RP-LEDGER.

These requirements describe planned validation behavior.

They do not represent completed test execution.

---

## 57. Conformance Requirements

An implementation claiming RP-FORMULA v0.1 conformance MUST:

1. Resolve immutable formula profiles.
2. Validate profile identities.
3. Validate required input definitions.
4. Preserve original observation references.
5. Normalize inputs deterministically.
6. Validate measurement units.
7. Preserve measurement states.
8. Distinguish unknown observations from zero.
9. Evaluate only supported expression nodes.
10. Reject unsupported executable expressions.
11. Enforce expression safety limits.
12. Use deterministic decimal arithmetic.
13. Apply declared rounding behavior.
14. Handle missing values explicitly.
15. Handle division by zero safely.
16. Reject invalid resource results.
17. Preserve calculation status.
18. Preserve measurement completeness.
19. Preserve output units.
20. Preserve aggregation policies.
21. Preserve calibration scopes.
22. Support historical formula reproduction.
23. Produce sufficient information for RP-AUDIT.
24. Avoid claiming unsupported physical or economic equivalence.

Passing the reference test suite alone does not establish complete protocol conformance.

---

## 58. Known Limitations

RP-FORMULA v0.1 has the following limitations.

### Experimental RP-E Coefficients

The initial RP-E weights are not empirically calibrated.

They MUST NOT be interpreted as universal computational costs.

### Experimental RP-I Factors

The initial RP-I factors provide a reproducible multiplicative activity index.

Their relationship to useful reasoning activity remains unvalidated.

### Correlated Resource Metrics

Multiple observed resource metrics MAY represent correlated aspects of an execution.

Combining them does not independently establish a physical resource quantity.

### Incomplete Telemetry

Required observations MAY be unavailable.

Strict calculation policies may therefore produce unavailable results.

### Hardware Differences

Accelerator seconds do not establish equivalent computational work across hardware types.

### Tokenizer Differences

Equal token counts do not necessarily represent equal computational expenditure.

### Energy Attribution

Reported energy quantities depend on measurement and attribution boundaries.

### Cross-platform Calibration

RRAP v0.1 does not establish universally comparable RP indices across providers.

### Decimal Quantization

Fixed-scale output rounding MAY introduce quantization differences.

Accounting sums of serialized values MAY differ from sums calculated from unrounded observations.

RP-LEDGER MUST use a declared and reproducible aggregation basis.

---

## 59. Future Extensions

Future RP-FORMULA versions MAY introduce:

- Empirically calibrated RP-E coefficients
- Hardware-specific calibration profiles
- Alternative RP-I factor definitions
- Partial resource calculation
- Explicit substitution profiles
- Resource estimation models
- Numerical energy integration
- Reasoning saving calculations
- Reasoning quote calculations
- Comparative efficiency profiles
- Resource budget conversion mechanisms
- Measurement uncertainty intervals

Extensions MUST preserve historical profile interpretability.

New calculation behavior MUST NOT silently modify existing profile versions.

---

## 60. Specification Boundary

RP-FORMULA defines calculation behavior.

It does not:

- Observe private reasoning.
- Fabricate unavailable telemetry.
- Authenticate measurement providers.
- Authorize resource expenditure.
- Enforce execution budgets.
- Assign intelligence scores.
- Establish knowledge value.
- Determine ownership rights.
- Calculate monetary settlement.
- Admit entries directly into the resource ledger.

These responsibilities belong to other RRAP subprotocols or external systems.

---

## 61. Final Design Declaration

Observation is the foundation of resource accounting.

Calculation transforms observations into explicit and reproducible indicators.

A formula is not a hidden implementation detail.

It is a versioned and auditable calculation contract.

Experimental coefficients may evolve.

Historical observations must remain preserved.

Different formula profiles may provide different interpretations of the same resource event.

Those interpretations must remain distinguishable.

> Preserve the observation.
>
> Declare the formula.
>
> Fix the arithmetic.
>
> Reproduce the result.
>
> Separate the units.
>
> Preserve the history.

**A calculation becomes accountable when its rules become reproducible.**

---

End of RP-FORMULA v0.1 Calculation Specification.
