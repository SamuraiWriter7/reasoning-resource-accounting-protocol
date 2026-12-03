
# Reasoning Resource Observation Protocol

## RP-LOG v0.1 — Observation Specification

| Property | Value |
|---|---|
| Specification | RP-LOG |
| Parent Protocol | RRAP |
| Version | 0.1 |
| Target Release | v0.1.0 |
| Status | Experimental |
| Category | Resource Observation |
| Dependency | RRAP Core v0.1 |
| Output | Reasoning Resource Event |

---

## 1. Abstract

The Reasoning Resource Observation Protocol (RP-LOG) defines a model-independent observation format for AI reasoning resource consumption.

RP-LOG is the observation layer of the Reasoning Resource Accounting Protocol (RRAP).

Its purpose is to preserve externally observable resource information independently of calculation formulas, accounting policies, economic valuation, and reasoning quality evaluation.

RP-LOG does not require access to private chain-of-thought, hidden model states, model weights, or proprietary reasoning mechanisms.

The protocol records what was observed, how it was observed, and the boundaries within which the observation applies.

---

## 2. Normative Terminology

- MUST: Mandatory requirement.
- MUST NOT: Mandatory prohibition.
- SHOULD: Recommended behavior.
- SHOULD NOT: Discouraged behavior.
- MAY: Optional behavior.

Implementations claiming RP-LOG v0.1 conformance MUST satisfy the applicable requirements of RRAP Core v0.1.

---

## 3. Design Objectives

RP-LOG establishes the following objectives:

1. Model-independent resource observation.
2. Explicit measurement provenance.
3. Preservation of unknown measurements.
4. Separation of measured and estimated values.
5. Explicit execution boundaries.
6. Preservation of unsuccessful execution records.
7. Prevention of ambiguous resource attribution.
8. Reproducible downstream normalization.
9. Append-only observation preservation.

RP-LOG records resource information.

It does not assign intelligence scores, monetary prices, knowledge value, or ownership rights.

---

## 4. Position within RRAP

```text
Execution Environment
         |
         v
      RP-LOG
   Resource Observation
         |
         v
   Observation Event
         |
         v
    RP-FORMULA
   Resource Calculation
         |
         v
      RP-AUDIT
   Calculation Verification
         |
         v
     RP-LEDGER
   Resource Accounting
```

RP-LOG MUST remain independent of downstream calculation profiles.

Changes to RP-FORMULA MUST NOT require modification of historical RP-LOG observation records.

---

## 5. Observation Principles

### LOG-P001 — Observation First

Resource observations MUST be recorded independently of their downstream interpretation.

### LOG-P002 — Explicit Uncertainty

Unavailable or uncertain observations MUST be represented explicitly.

### LOG-P003 — Provenance Preservation

Known measurements MUST identify their applicable observation source and boundary.

### LOG-P004 — Unit Preservation

Every metric MUST declare its measurement unit.

### LOG-P005 — Boundary Awareness

Resource observations MUST NOT claim a broader execution or measurement scope than the available evidence supports.

### LOG-P006 — Outcome Independence

Resource consumption MUST remain independent of execution success or failure.

### LOG-P007 — Historical Preservation

Accepted observation records MUST NOT be overwritten.

### LOG-P008 — Minimal Disclosure

Resource observation SHOULD avoid collecting unnecessary private or sensitive content.

---

## 6. Observation Event Model

The fundamental record of RP-LOG is the Reasoning Resource Event.

A resource event represents an observation of resource consumption within a declared execution scope.

Each observation event contains the following logical components:

```text
Reasoning Resource Event
 |
 +-- Protocol Identity
 +-- Event Identity
 +-- Actor Identity
 +-- Execution Identity
 +-- Execution Boundary
 +-- Observation Timestamp
 +-- Execution Outcome
 +-- Observation Source
 +-- Resource Metrics
 +-- Measurement Semantics
 +-- Related Event References
```

An observation event MUST NOT be interpreted as a direct representation of internal reasoning.

---

## 7. Event Structure

The following example illustrates a complete observation event.

```json
{
  "protocol": "RP-LOG",
  "version": "0.1",
  "event_id": "evt-001",
  "event_type": "observation",
  "timestamp": "2026-12-03T00:00:05Z",
  "actor": {
    "actor_id": "agent://example-agent",
    "actor_type": "ai_agent"
  },
  "execution": {
    "execution_id": "exec-001",
    "parent_execution_id": null,
    "session_id": "session-001",
    "scope": "model_request",
    "started_at": "2026-12-03T00:00:00Z",
    "ended_at": "2026-12-03T00:00:05Z",
    "outcome": "success"
  },
  "source": {
    "source_id": "provider://example",
    "source_type": "provider",
    "model_id": "example-model",
    "hardware_id": null
  },
  "boundary": {
    "boundary_id": "boundary-001",
    "coverage": "self_only",
    "description": "Single model request",
    "observed_from": "2026-12-03T00:00:00Z",
    "observed_until": "2026-12-03T00:00:05Z"
  },
  "metrics": {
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
    "latency_ms": {
      "value": 5000,
      "state": "measured",
      "unit": "ms"
    },
    "tool_calls": {
      "value": 0,
      "state": "measured",
      "unit": "count"
    },
    "accelerator_seconds": {
      "value": null,
      "state": "unknown",
      "unit": "device-second"
    },
    "energy_joule": {
      "value": null,
      "state": "unknown",
      "unit": "J"
    }
  },
  "measurement_semantics": {
    "tokenizer_id": "example-tokenizer",
    "token_definition_id": "example-token-definition-v1",
    "token_overlap": "disjoint",
    "latency_scope": "end_to_end",
    "tool_call_scope": "direct_only",
    "accelerator_attribution": null,
    "energy_boundary": null
  },
  "related_event_ids": []
}
```

The values and identifiers in this example are synthetic.

They do not describe an actual provider or measured AI execution.

The normative machine-readable representation is defined by:

`schemas/reasoning-event.schema.json`

---

## 8. Protocol Identity

Every event MUST identify its protocol and protocol version.

| Field | Type | Required |
|---|---|---|
| protocol | string | Yes |
| version | string | Yes |

For RP-LOG v0.1:

```json
{
  "protocol": "RP-LOG",
  "version": "0.1"
}
```

Unsupported protocol versions MUST NOT be silently interpreted as supported versions.

---

## 9. Event Identity

### 9.1 Event Identifier

Every observation event MUST contain a unique event identifier.

```json
{
  "event_id": "evt-001"
}
```

Identifiers MUST remain stable after acceptance.

An identifier MUST NOT be reused for an unrelated observation.

Globally unique identifiers SHOULD be used in distributed deployments.

UUID-based identifiers MAY be used, but are not mandatory in v0.1.

### 9.2 Event Type

RP-LOG v0.1 defines two event types.

| Event Type | Meaning |
|---|---|
| observation | Original resource observation |
| correction | Replacement observation referencing an earlier event |

Original and correction events MUST remain independently identifiable.

---

## 10. Actor Identity

Every event MUST identify the actor associated with the observed execution.

```json
{
  "actor": {
    "actor_id": "agent://example-agent",
    "actor_type": "ai_agent"
  }
}
```

### 10.1 Actor Fields

| Field | Type | Required |
|---|---|---|
| actor_id | string | Yes |
| actor_type | string | Yes |

### 10.2 Actor Types

| Actor Type | Meaning |
|---|---|
| human | Human-associated execution |
| ai_model | AI model execution |
| ai_agent | AI agent execution |
| workflow | Composite automated workflow |
| system | Infrastructure or system execution |
| unknown | Actor category unavailable |

An actor identifier does not establish authenticated identity.

RP-LOG v0.1 does not require identity verification or digital signatures.

Personal identifiers SHOULD be pseudonymized where practical.

Human-associated execution does not imply measurement of human biological energy or cognitive effort.

---

## 11. Execution Identity

Every observation MUST identify the execution to which its resource measurements apply.

```json
{
  "execution": {
    "execution_id": "exec-001",
    "parent_execution_id": null,
    "session_id": "session-001",
    "scope": "model_request",
    "started_at": "2026-12-03T00:00:00Z",
    "ended_at": "2026-12-03T00:00:05Z",
    "outcome": "success"
  }
}
```

### 11.1 Execution Fields

| Field | Type | Required |
|---|---|---|
| execution_id | string | Yes |
| parent_execution_id | string or null | Yes |
| session_id | string or null | Yes |
| scope | string | Yes |
| started_at | UTC timestamp or null | Yes |
| ended_at | UTC timestamp or null | Yes |
| outcome | string | Yes |

Multiple observations MAY reference the same execution.

Multiple observation events referencing the same execution MUST NOT automatically be interpreted as independent resource consumption.

---

## 12. Execution Scope

RP-LOG defines the following execution scope categories.

| Scope | Description |
|---|---|
| model_request | Individual AI model request |
| tool_invocation | Individual tool execution |
| agent_task | Agent task execution |
| agent_session | Agent session |
| workflow | Composite workflow |
| infrastructure_interval | Infrastructure measurement interval |
| unknown | Execution scope unavailable |

Every observation MUST declare its execution scope.

An unknown execution scope MAY be preserved for diagnostic or analytical purposes.

It MUST NOT be admitted to additive accounting when resource boundaries cannot be established.

---

## 13. Execution Hierarchy

RP-LOG supports parent-child execution relationships.

```text
Workflow Execution
 |
 +-- Agent A
 |    |
 |    +-- Model Request A1
 |    |
 |    +-- Tool Invocation A2
 |
 +-- Agent B
      |
      +-- Model Request B1
```

### 13.1 Parent References

A child execution MAY reference its parent execution identifier.

```json
{
  "execution_id": "exec-child-001",
  "parent_execution_id": "exec-parent-001"
}
```

### 13.2 Hierarchy Constraints

An execution MUST NOT reference itself as its parent.

Execution hierarchies MUST NOT contain cycles.

When multiple records describe the same execution, their parent relationship MUST remain consistent.

A missing parent record MAY be preserved as an unresolved reference.

Unresolved relationships MUST prevent additive accounting when overlap cannot be excluded.

### 13.3 Accounting Implications

Execution hierarchy alone does not establish independent resource consumption.

A parent observation MAY already include resources consumed by its children.

Downstream accounting MUST consider both hierarchy and observation coverage.

---

## 14. Execution Outcome

Execution outcome MUST remain independent of measured resource consumption.

The following outcomes are defined:

| Outcome | Description |
|---|---|
| success | Execution completed successfully |
| failed | Execution terminated unsuccessfully |
| cancelled | Execution was explicitly cancelled |
| incomplete | Completion has not been confirmed |

A failed execution MAY consume substantial resources.

A cancelled execution MAY consume resources before cancellation.

An incomplete execution MAY contain valid observations for a limited interval.

Observed resource consumption MUST NOT be discarded solely because the intended task was unsuccessful.

### 14.1 Failed Execution Example

```json
{
  "execution_id": "exec-failed-001",
  "parent_execution_id": null,
  "session_id": "session-001",
  "scope": "model_request",
  "started_at": "2026-12-03T00:10:00Z",
  "ended_at": "2026-12-03T00:10:03Z",
  "outcome": "failed"
}
```

This execution remains eligible for resource observation.

Accounting eligibility is determined separately by RP-FORMULA, RP-AUDIT, and RP-LEDGER.

---

## 15. Observation Source

Every observation event MUST identify its primary observation source.

```json
{
  "source": {
    "source_id": "provider://example",
    "source_type": "provider",
    "model_id": "example-model",
    "hardware_id": null
  }
}
```

### 15.1 Source Fields

| Field | Type | Required |
|---|---|---|
| source_id | string | Yes |
| source_type | string | Yes |
| model_id | string or null | Yes |
| hardware_id | string or null | Yes |

### 15.2 Source Types

| Source Type | Meaning |
|---|---|
| provider | AI or execution provider |
| local_runtime | Local execution environment |
| agent_runtime | Agent execution environment |
| monitoring_system | External monitoring system |
| manual | Manually recorded observation |
| estimator | Resource estimation system |
| unknown | Observation source unavailable |

An observation source identifier MUST NOT be interpreted as proof of authenticity.

Provider-specific metadata MAY be preserved where applicable.

### 15.3 Multiple Sources

Different metrics within the same event MAY originate from different sources.

For example:

- Token counts reported by a model provider.
- Latency measured by a local runtime.
- Energy measured by an external monitoring system.

When a metric originates from a source other than the event's primary source, metric-level provenance MUST identify the applicable source.

---

## 16. Observation Boundary

Every observation event MUST declare its observation boundary.

```json
{
  "boundary": {
    "boundary_id": "boundary-001",
    "coverage": "self_only",
    "description": "Single model request",
    "observed_from": "2026-12-03T00:00:00Z",
    "observed_until": "2026-12-03T00:00:05Z"
  }
}
```

### 16.1 Boundary Fields

| Field | Type | Required |
|---|---|---|
| boundary_id | string | Yes |
| coverage | string | Yes |
| description | string | Yes |
| observed_from | UTC timestamp or null | Yes |
| observed_until | UTC timestamp or null | Yes |

### 16.2 Coverage Types

| Coverage | Meaning |
|---|---|
| self_only | Resources attributed to the execution itself, excluding descendants |
| inclusive | Resources including some or all descendant executions |
| partial | Resources covering only a declared subset or interval |
| unknown | Resource coverage cannot be established |

### 16.3 Boundary Requirements

The boundary description MUST explain the observation scope.

An inclusive observation MUST NOT be assumed to exclude child resource consumption.

A partial observation MUST describe the observed subset or interval.

Observations with unknown coverage MUST NOT enter additive accounting unless non-overlap and resource attribution can be independently established.

### 16.4 Boundary Identity

A boundary identifier identifies an observation boundary.

Different boundary identifiers do not independently establish non-overlap.

Implementations MUST evaluate the actual scope and attribution semantics.

---

## 17. Resource Overlap

Resource overlap occurs when multiple observations describe the same underlying resource consumption.

Example:

```text
Workflow Total: 3000 tokens
 |
 +-- Agent A: 1000 tokens
 |
 +-- Agent B: 2000 tokens
```

If the workflow total already includes Agent A and Agent B, the combined resource consumption is not 6000 tokens.

The workflow total and child observations represent alternative observation levels.

### 17.1 Overlap Principle

```text
Inclusive Parent Observation
          +
Included Child Observation
          =
Potential Double Counting
```

Overlapping observations MAY coexist as original records.

RP-LOG does not discard useful observations merely because they overlap.

However, downstream accounting MUST NOT sum overlapping observations as independent resource consumption.

### 17.2 Time Overlap

Two observations covering overlapping time intervals are not necessarily duplicate resource observations.

They MAY describe independent executions or different allocated resources.

Conversely, observations with different timestamps MAY describe the same underlying resource consumption.

Time intervals alone MUST NOT determine accounting compatibility.

### 17.3 Unknown Overlap

When resource non-overlap cannot be established, combined additive accounting MUST be rejected or held as unavailable.

---

## 18. Core Resource Metrics

RP-LOG defines the following seven core resource metrics.

```math
\mathbf{X}_{RP}=(T_i,T_o,T_r,L,C,G,E)
```

| Metric | Symbol | Unit | Type |
|---|---|---|---|
| input_tokens | Ti | token | Integer |
| visible_output_tokens | To | token | Integer |
| reasoning_tokens | Tr | token | Integer |
| latency_ms | L | ms | Decimal |
| tool_calls | C | count | Integer |
| accelerator_seconds | G | device-second | Decimal |
| energy_joule | E | J | Decimal |

Every observation event MUST contain all seven core metric fields.

Unavailable metrics MUST be represented as unknown.

Additional metrics MAY be defined through future extensions.

Additional metrics MUST NOT silently change the interpretation of core metrics.

---

## 19. Metric Object

Every core metric MUST contain:

- value
- state
- unit

```json
{
  "value": 1200,
  "state": "provider_reported",
  "unit": "token"
}
```

### 19.1 Metric Fields

| Field | Type | Required |
|---|---|---|
| value | number or null | Yes |
| state | string | Yes |
| unit | string | Yes |
| provenance | object | Conditional |
| estimation_method | object | Conditional |
| boundary_override | object | Conditional |

Metric-level provenance is required when the event-level source is insufficient to describe the metric.

An estimation method is required when the measurement state is estimated.

A boundary override is required when the metric applies to a different observation boundary.

### 19.2 Numeric Constraints

Known metric values MUST be:

- Finite.
- Non-negative.
- Compatible with the declared metric type.
- Expressed in the required unit.

NaN and infinity MUST be rejected.

Boolean values MUST NOT be accepted as numeric observations.

Integer metrics MUST be represented as non-negative integer JSON numbers.

Decimal observations MUST be represented as finite JSON numbers.

Normative decimal processing MUST preserve the decimal value without introducing binary floating-point approximation.

---

## 20. Measurement States

Each metric MUST declare exactly one measurement state.

| State | Meaning |
|---|---|
| measured | Directly measured within a declared observation boundary |
| provider_reported | Reported by an execution provider |
| estimated | Derived from an explicitly documented estimation method |
| unknown | No valid numerical observation is available |

### 20.1 Measured

```json
{
  "value": 5000,
  "state": "measured",
  "unit": "ms"
}
```

A measured observation MUST identify the applicable measurement boundary.

A measured state does not guarantee that the measurement equipment is accurate.

### 20.2 Provider Reported

```json
{
  "value": 1500,
  "state": "provider_reported",
  "unit": "token"
}
```

Provider-reported observations MUST preserve the applicable provider measurement semantics.

A provider-reported value MUST NOT automatically be relabeled as directly measured.

### 20.3 Estimated

```json
{
  "value": 35.5,
  "state": "estimated",
  "unit": "J",
  "estimation_method": {
    "method_id": "example-energy-estimator",
    "method_version": "0.1",
    "description": "Estimated from attributed device power and duration",
    "reference": null
  }
}
```

Estimated observations MUST identify the estimation method.

Estimated values MUST remain distinguishable from measured values.

The example method and value are illustrative and do not establish an empirically validated energy estimator.

### 20.4 Unknown

```json
{
  "value": null,
  "state": "unknown",
  "unit": "token"
}
```

An unknown observation MUST use null.

An unknown observation MUST NOT contain a numerical value.

### 20.5 State Consistency

| State | Numeric Value Required | Null Allowed |
|---|---|---|
| measured | Yes | No |
| provider_reported | Yes | No |
| estimated | Yes | No |
| unknown | No | Yes |

Inconsistent combinations MUST be rejected.

---

## 21. Unknown Versus Zero

Unknown and zero have distinct meanings.

```text
unknown = No valid numerical observation
zero    = Observed or estimated absence of consumption
```

Valid known zero:

```json
{
  "value": 0,
  "state": "measured",
  "unit": "count"
}
```

Valid unknown value:

```json
{
  "value": null,
  "state": "unknown",
  "unit": "count"
}
```

Invalid observation:

```json
{
  "value": 0,
  "state": "unknown",
  "unit": "count"
}
```

RP-LOG MUST NOT substitute zero for unavailable observations.

Downstream calculation profiles MUST preserve the distinction between unknown and zero.

---

## 22. Token Metrics

### 22.1 Input Tokens

`input_tokens` represents the number of input tokens attributed to the observed execution.

Depending on the provider, input tokens MAY include:

- User input
- System instructions
- Conversation context
- Tool definitions
- Retrieved context
- Cached input

The provider's token accounting definition MUST be preserved.

Cached token categories MUST NOT be added again when they are already included in the reported input total.

### 22.2 Visible Output Tokens

`visible_output_tokens` represents tokens attributed to externally emitted model output according to the declared token accounting definition.

Visible output MAY include:

- Natural language output
- Structured output
- Tool-call output generated by the model

The observation MUST identify applicable provider semantics.

Visible output tokens MUST NOT include separately reported reasoning tokens when both categories are used as disjoint accounting inputs.

### 22.3 Reasoning Tokens

`reasoning_tokens` represents separately reported token consumption attributed to reasoning activity.

RP-LOG MUST NOT require access to private reasoning text.

A reasoning token count MAY be recorded when a provider or execution environment exposes a numerical count.

If no reliable count is available:

```json
{
  "value": null,
  "state": "unknown",
  "unit": "token"
}
```

The absence of a reported reasoning token count does not establish the absence of reasoning activity.

---

## 23. Token Accounting Semantics

Token accounting definitions MAY differ between models and providers.

RP-LOG MUST preserve these differences.

### 23.1 Tokenizer Identity

The observation SHOULD identify the tokenizer or token accounting system.

```json
{
  "tokenizer_id": "example-tokenizer",
  "token_definition_id": "example-token-definition-v1"
}
```

Unknown tokenizer information MUST be represented as null.

### 23.2 Token Overlap

The `token_overlap` field declares the relationship among reported core token categories.

| Value | Meaning |
|---|---|
| disjoint | Core token categories are independently counted without overlap |
| overlapping | One or more token categories overlap |
| unknown | Overlap cannot be established |

For additive formulas involving multiple token categories, token overlap MUST be resolved before calculation admission.

### 23.3 Overlapping Token Example

A provider MAY report:

```text
Total completion tokens: 600
Reasoning tokens:        200
```

If reasoning tokens are included in the completion total, the completion total MUST NOT be directly recorded as 600 visible output tokens and then added to the 200 reasoning tokens.

A provider adapter MAY derive a visible output value of 400 only when the provider's definitions establish that the remaining tokens correspond to the RP-LOG visible output category.

The derivation MUST preserve its method and source provenance.

A derived value using exact documented subtraction MAY retain the provider_reported state when its source and transformation are explicitly identified.

An uncertain or model-based derivation MUST be classified as estimated.

### 23.4 Unknown Token Definitions

When token categories cannot be safely mapped:

- The affected normalized metric MUST be unknown.
- The implementation MUST NOT fabricate disjoint token values.
- Downstream additive calculations MUST follow the applicable missing-value policy.

Token counts from different tokenizers MUST NOT be assumed to represent equivalent computational expenditure.

---

## 24. Latency

`latency_ms` represents elapsed time within a declared observation boundary.

Its unit is milliseconds.

```json
{
  "value": 2500,
  "state": "measured",
  "unit": "ms"
}
```

### 24.1 Latency Scope

| Scope | Meaning |
|---|---|
| end_to_end | Full observed request duration |
| model_execution | Model execution duration |
| queue_time | Waiting or queue duration |
| tool_execution | Tool execution duration |
| workflow_duration | Composite workflow duration |
| other | Explicitly documented duration |
| unknown | Measurement scope unavailable |

Latency scope MUST be preserved.

Queue time, network time, and execution time MUST NOT be treated as equivalent measurements.

Latency MUST NOT be interpreted as a direct measurement of computational work.

Parallel execution durations MUST NOT be summed and presented as total elapsed time.

The recorded latency MAY differ from execution end time minus start time when the measurement boundaries or clock sources differ.

Such differences SHOULD be documented.

---

## 25. Tool Calls

`tool_calls` represents the number of actual tool invocations attributed to the observation scope.

Its unit is count.

```json
{
  "value": 3,
  "state": "measured",
  "unit": "count"
}
```

### 25.1 Tool Call Scope

| Scope | Meaning |
|---|---|
| direct_only | Direct tool invocations only |
| inclusive | Direct and descendant tool invocations |
| partial | Declared subset of invocations |
| unknown | Counting scope unavailable |

Failed tool invocations MAY be included when actual execution was initiated.

Unexecuted tool proposals MUST NOT be counted as executed tool invocations.

Retries MAY be counted as separate invocations when separate executions actually occurred.

Tool call count MUST NOT be interpreted as an independent measure of tool complexity or resource expenditure.

Tool-specific resource consumption MAY be recorded as separate child execution events.

---

## 26. Accelerator Seconds

`accelerator_seconds` represents attributed accelerator device usage over time.

Its unit is device-second.

```math
G=\sum_{i=1}^{n}d_i
```

Where:

- `G` is total attributed accelerator usage.
- `d_i` is the attributed duration of accelerator device i.

Example:

```text
Device A: 2 seconds
Device B: 2 seconds

Total: 4 device-seconds
```

### 26.1 Measurement Example

```json
{
  "value": 4,
  "state": "measured",
  "unit": "device-second"
}
```

### 26.2 Attribution Requirements

Accelerator usage SHOULD preserve:

- Hardware identity or category
- Allocation method
- Measurement duration
- Shared-device attribution method
- Observation boundary

Allocated device time, active device time, and utilization-weighted device time MUST NOT be silently treated as equivalent.

### 26.3 Hardware Independence

Device-seconds are not a hardware-independent measure of computational work.

Equal device-seconds on different accelerators MAY represent different amounts of computation.

Cross-hardware comparisons require an explicitly defined calibration method.

---

## 27. Energy Consumption

`energy_joule` represents energy attributed to an observed execution.

Its unit is joule.

```math
E=\int_0^t P(\tau)\,d\tau
```

RP-LOG v0.1 records supplied energy observations.

It does not require a power measurement implementation or numerical integration engine.

### 27.1 Energy Observation

```json
{
  "value": 125.5,
  "state": "measured",
  "unit": "J"
}
```

### 27.2 Energy Boundary

Energy measurements MUST identify their applicable measurement boundary.

Examples include:

- Accelerator-only energy
- CPU energy
- Execution-node energy
- Allocated server energy
- Infrastructure energy
- Documented estimated energy

Energy observed at one boundary MUST NOT be presented as total energy at a broader boundary.

### 27.3 Shared Infrastructure

When energy consumption is attributed from shared infrastructure, the attribution method MUST be documented.

An uncertain allocation MUST be recorded as estimated.

### 27.4 Missing Energy Information

If energy telemetry is unavailable:

```json
{
  "value": null,
  "state": "unknown",
  "unit": "J"
}
```

Unknown energy consumption MUST NOT be converted into zero.

Token counts MUST NOT automatically be interpreted as joules.

---

## 28. Measurement Semantics

Every event MUST contain a measurement_semantics object.

```json
{
  "measurement_semantics": {
    "tokenizer_id": "example-tokenizer",
    "token_definition_id": "example-token-definition-v1",
    "token_overlap": "disjoint",
    "latency_scope": "end_to_end",
    "tool_call_scope": "direct_only",
    "accelerator_attribution": null,
    "energy_boundary": null
  }
}
```

### 28.1 Semantic Fields

| Field | Type | Required |
|---|---|---|
| tokenizer_id | string or null | Yes |
| token_definition_id | string or null | Yes |
| token_overlap | string | Yes |
| latency_scope | string | Yes |
| tool_call_scope | string | Yes |
| accelerator_attribution | string or null | Yes |
| energy_boundary | string or null | Yes |

Unknown string-valued enumerations MUST use the defined unknown category.

Nullable semantic identifiers MUST use null when unavailable.

### 28.2 Metric-Level Overrides

A metric MAY contain a boundary_override when its observation boundary differs from the event-level boundary.

The override MUST use the observation boundary structure defined in Section 16.

Downstream systems MUST use the applicable metric-level boundary when present.

An override MUST NOT silently remove or contradict measurement provenance.

---

## 29. Measurement Provenance

Measurement provenance describes the origin and transformation of an observation.

A metric-level provenance object MAY include:

```json
{
  "provenance": {
    "source_id": "monitor://local-runtime",
    "method": "monotonic-clock",
    "reference": null,
    "observed_at": "2026-12-03T00:00:05Z"
  }
}
```

### 29.1 Provenance Fields

| Field | Type | Required |
|---|---|---|
| source_id | string | Yes |
| method | string | Yes |
| reference | string or null | Yes |
| observed_at | UTC timestamp or null | Yes |

Provenance SHOULD describe the actual measurement process rather than merely restating the measurement state.

References MAY identify provider reports, telemetry records, or local measurement artifacts.

References MUST NOT require credentials, private prompts, or confidential reasoning content.

### 29.2 Estimation Provenance

Every estimated metric MUST contain an estimation_method object.

| Field | Type | Required |
|---|---|---|
| method_id | string | Yes |
| method_version | string | Yes |
| description | string | Yes |
| reference | string or null | Yes |

The estimation method SHOULD remain available for later inspection.

An estimation method does not become empirically validated merely because it has been documented.

---

## 30. Time Representation

All protocol timestamps MUST use an unambiguous UTC date-time representation.

Example:

```text
2026-12-03T00:00:05Z
```

Implementations MUST validate timestamp syntax and calendar validity.

### 30.1 Timestamp Categories

RP-LOG distinguishes:

- Event recording time
- Execution start time
- Execution end time
- Observation interval
- Metric observation time

These timestamps have different meanings.

The event timestamp MUST NOT be assumed to equal execution completion time.

### 30.2 Temporal Constraints

When both execution start and end are available:

```math
t_{end} \geq t_{start}
```

When both observation interval endpoints are available:

```math
t_{observed\_until} \geq t_{observed\_from}
```

Negative execution intervals MUST be rejected.

An unavailable execution timestamp MAY be represented as null.

Observation and execution intervals SHOULD be compared only when their clock and scope semantics are compatible.

### 30.3 Clock Limitations

Clock differences, synchronization errors, and delayed reporting MAY affect timestamps.

A recorded timestamp does not establish cryptographically verified occurrence time.

---

## 31. Observation Updates

Accepted observation events are append-only.

Implementations MUST NOT overwrite an accepted event to incorporate newly available measurements.

Example:

```text
Initial Observation
 |
 +-- Input tokens: known
 +-- Energy: unknown
 |
 v
Additional Telemetry Arrives
 |
 v
Correction Event
 |
 v
Historical Records Preserved
```

A correction records a new observation representation.

It does not modify the original observation.

---

## 32. Correction Events

A correction event MUST contain the same core observation structure as an original observation event.

It MUST additionally identify the event being superseded and the correction reason.

The following is a fragment of a correction event:

```json
{
  "event_id": "evt-002",
  "event_type": "correction",
  "supersedes_event_id": "evt-001",
  "correction_reason": "Previously unavailable energy telemetry became available"
}
```

The remaining required observation fields MUST be present in the complete event.

### 32.1 Correction Requirements

A correction event MUST:

- Have a new unique event identifier.
- Reference an existing observation or correction event.
- Preserve the execution identity.
- Preserve the intended observation boundary identity.
- Provide a correction reason.
- Contain all seven core metric fields.
- Preserve the earlier event.

### 32.2 Correction Chains

```text
Original Observation
         |
         v
Correction 1
         |
         v
Correction 2
```

Correction chains MUST NOT contain cycles.

A correction MUST NOT supersede itself.

A correction MUST NOT reference an unrelated execution.

Conflicting correction branches MUST be rejected or held for explicit resolution.

An implementation MUST NOT select a correction branch solely because it has a later timestamp.

### 32.3 Accounting Separation

An RP-LOG correction does not automatically alter an accepted resource balance.

Previously accepted calculation receipts and accounting entries MUST remain preserved.

Accounting corrections require the adjustment mechanism defined by RP-LEDGER.

---

## 33. Related Event References

Observation events MAY reference related events.

```json
{
  "related_event_ids": [
    "evt-related-001",
    "evt-related-002"
  ]
}
```

References MAY represent:

- Related observations
- Supporting telemetry
- Associated tool executions
- Complementary resource measurements

Related event references MUST NOT be interpreted as proof of independent resource consumption.

An event MUST NOT include itself as a related event.

Duplicate references SHOULD be rejected.

A related event reference is not a correction relationship.

---

## 34. Observation Acceptance

Observation acceptance proceeds through the following stages.

```mermaid
flowchart TD
    A[Incoming Observation] --> B[Protocol Validation]
    B --> C[Identity Validation]
    C --> D[Metric Validation]
    D --> E[Measurement State Validation]
    E --> F[Boundary Validation]
    F --> G[Provenance Validation]
    G --> H{Valid Observation?}
    H -->|Yes| I[Append-only Observation Store]
    H -->|No| J[Reject or Diagnostic Store]
```

An accepted observation is structurally and semantically admissible.

Observation acceptance does not establish:

- Measurement authenticity
- Provider honesty
- Complete accounting eligibility
- Cross-platform comparability
- Scientific validity of downstream calculations

These properties require separate evaluation.

---

## 35. Duplicate Observation Handling

Every accepted event MUST have a unique event identifier.

### 35.1 Exact Replay

When an event with an existing identifier and identical canonical content is received again, the implementation MAY treat it as an idempotent replay.

An idempotent replay MUST NOT create another accepted observation record.

### 35.2 Identity Conflict

When an event identifier already exists but the event content differs, the new event MUST be rejected.

```text
Same Event ID
 |
 +-- Same Content      -> Replay
 |
 +-- Different Content -> Reject
```

Canonical content comparison MUST follow the record representation defined by RP-AUDIT.

### 35.3 Semantic Duplication

Different event identifiers MAY describe the same underlying resource consumption.

Unique event identifiers alone do not prevent double accounting.

Semantic duplication and overlapping consumption MUST be evaluated by RP-LEDGER.

---

## 36. Observation Normalization

RP-LOG defines the common observation representation used by downstream calculation systems.

The original accepted observation MUST remain preserved.

```text
Provider Telemetry
        |
        v
Provider Adapter
        |
        v
RP-LOG Observation Event
        |
        v
Accepted Observation Store
        |
        v
Profile-specific Input Snapshot
```

Provider adapters MAY normalize provider-specific telemetry into RP-LOG metrics.

Normalization MUST NOT:

- Fabricate unavailable measurements.
- Convert unknown values into zero.
- Conceal overlapping token categories.
- Remove relevant measurement boundaries.
- Relabel uncertain estimates as direct measurements.

Provider-specific transformations SHOULD be documented.

RP-FORMULA defines the deterministic extraction of calculation inputs from accepted observation events.

---

## 37. Integration with RP-FORMULA

RP-FORMULA consumes accepted RP-LOG observations.

The calculation layer MUST preserve the original observation identity.

Example:

```text
RP-LOG Event
 |
 +-- input_tokens
 +-- visible_output_tokens
 +-- reasoning_tokens
 +-- latency_ms
 +-- tool_calls
 +-- accelerator_seconds
 +-- energy_joule
 |
 v
RP-FORMULA
 |
 +-- Required Input Selection
 +-- Missing-value Handling
 +-- Decimal Calculation
 +-- Calculation Result
```

RP-LOG MUST NOT embed a mandatory RP-E or RP-I formula in an observation event.

Different formula profiles MAY evaluate the same original observation.

RP-LOG observations MUST remain independent of profile versions.

---

## 38. Integration with RP-AUDIT

RP-AUDIT verifies the relationship between an accepted observation and a calculation receipt.

The original observation MUST remain available for:

- Input extraction verification
- Observation hash calculation
- Measurement-state verification
- Boundary verification
- Historical reproduction

```text
Original Observation
         |
         +---- Observation Hash
         |
         +---- Normalized Input Snapshot
                         |
                         v
                Calculation Receipt
```

RP-AUDIT defines the canonical representation and hash procedure.

RP-LOG v0.1 does not require embedding a self-hash or cryptographic signature inside every observation event.

Observation integrity and observation authenticity MUST remain distinct.

---

## 39. Integration with RP-LEDGER

RP-LEDGER consumes verified calculation receipts derived from accepted RP-LOG observations.

RP-LOG acceptance does not automatically authorize ledger admission.

RP-LEDGER MUST evaluate:

- Accounting completeness
- Formula compatibility
- Additive eligibility
- Execution overlap
- Resource attribution
- Duplicate accounting
- Correction effects

An observation MAY remain valid even when no additive accounting result can be produced.

---

## 40. Error Categories

RP-LOG uses the following error categories.

| Code | Meaning |
|---|---|
| RPLOG-E001 | Unsupported protocol or version |
| RPLOG-E002 | Invalid event identifier |
| RPLOG-E003 | Duplicate event identity conflict |
| RPLOG-E004 | Missing required observation field |
| RPLOG-E005 | Invalid resource value |
| RPLOG-E006 | Invalid measurement state |
| RPLOG-E007 | Measurement state and value mismatch |
| RPLOG-E008 | Invalid resource unit |
| RPLOG-E009 | Invalid execution boundary |
| RPLOG-E010 | Invalid execution hierarchy |
| RPLOG-E011 | Invalid timestamp |
| RPLOG-E012 | Missing estimation method |
| RPLOG-E013 | Invalid correction reference |
| RPLOG-E014 | Correction cycle or unresolved branch conflict |
| RPLOG-E015 | Inconsistent measurement semantics |
| RPLOG-E016 | Missing required provenance |

Implementations MAY provide additional diagnostic information.

Error records SHOULD identify the affected event and field.

RP-LOG errors MAY be mapped to the common RRAP error registry.

Unknown resource measurements MUST NOT automatically be classified as invalid observations.

---

## 41. Validation Requirements

The RP-LOG reference validator SHOULD cover the following cases.

| Test ID | Scenario | Expected |
|---|---|---|
| LOG-T001 | Complete observation | PASS |
| LOG-T002 | Unknown resource value | PASS |
| LOG-T003 | Known zero resource value | PASS |
| LOG-T004 | Failed execution observation | PASS |
| LOG-T005 | Cancelled execution observation | PASS |
| LOG-T006 | Estimated value with method | PASS |
| LOG-T007 | Valid correction event | PASS |
| LOG-T008 | Identical event replay | IDEMPOTENT |
| LOG-T009 | Negative resource value | REJECT |
| LOG-T010 | Unknown state with numeric value | REJECT |
| LOG-T011 | Known state with null value | REJECT |
| LOG-T012 | Invalid resource unit | REJECT |
| LOG-T013 | Missing required metric | REJECT |
| LOG-T014 | Fractional token count | REJECT |
| LOG-T015 | Boolean resource value | REJECT |
| LOG-T016 | Missing estimation method | REJECT |
| LOG-T017 | Conflicting duplicate event ID | REJECT |
| LOG-T018 | Self-referencing execution | REJECT |
| LOG-T019 | Execution hierarchy cycle | REJECT |
| LOG-T020 | Invalid time interval | REJECT |
| LOG-T021 | Invalid correction reference | REJECT |
| LOG-T022 | Correction cycle | REJECT |
| LOG-T023 | Missing required provenance | REJECT |
| LOG-T024 | Overlapping valid observations | PASS |
| LOG-T025 | Combined accounting of unresolved overlapping observations | REJECT OR UNAVAILABLE |

LOG-T025 is an integration test involving RP-LEDGER.

Overlapping observations may be individually valid even when combined additive accounting is prohibited.

These are planned validation requirements.

They do not indicate completed test execution.

---

## 42. Privacy and Data Minimization

RP-LOG SHOULD collect only information necessary for resource observation and attribution.

The following information is not required:

- Raw prompts
- Private reasoning text
- Conversation contents
- Model weights
- Authentication credentials
- Personal messages
- Proprietary model internals

Resource telemetry MAY still reveal sensitive operational information.

Implementations SHOULD protect:

- Actor identifiers
- Execution metadata
- Provider information
- Infrastructure details
- Operational timestamps
- Resource usage patterns

Public observation examples SHOULD use synthetic or appropriately anonymized data.

---

## 43. Security Considerations

RP-LOG v0.1 does not independently provide:

- Authenticated observation identity
- Cryptographically signed measurements
- Trusted hardware attestation
- Tamper-proof physical storage
- Distributed consensus
- Verified provider telemetry

Append-only behavior is a protocol requirement.

Its enforcement depends on implementation and deployment controls.

An attacker with sufficient storage privileges MAY modify historical observations.

RP-AUDIT can verify consistency against preserved hashes but cannot independently establish original authenticity.

---

## 44. Conformance

An implementation claiming RP-LOG v0.1 conformance MUST:

1. Represent all seven core metrics.
2. Preserve metric units.
3. Validate measurement states.
4. Distinguish unknown values from zero.
5. Reject invalid resource values.
6. Preserve execution outcome.
7. Declare observation boundaries.
8. Preserve applicable measurement semantics.
9. Preserve required provenance.
10. Support stable event identities.
11. Reject event identity conflicts.
12. Preserve accepted observations.
13. Support append-only corrections.
14. Prevent cyclic execution relationships.
15. Prevent cyclic correction relationships.
16. Preserve information required for downstream overlap evaluation.
17. Avoid requiring disclosure of private reasoning content.

A conforming RP-LOG implementation is not automatically a fully conforming RRAP implementation.

RP-FORMULA, RP-AUDIT, and RP-LEDGER conformance MUST be evaluated separately.

---

## 45. Known Limitations

RP-LOG v0.1 has the following limitations:

- Some providers do not expose reasoning token counts.
- Token accounting definitions differ between providers.
- Energy telemetry may be unavailable.
- Shared infrastructure attribution may be uncertain.
- Accelerator time does not establish hardware-independent computational work.
- Observation boundaries may remain incomplete.
- Measurement authenticity is not independently guaranteed.
- Cross-platform measurement calibration is not standardized.

These limitations MUST NOT be concealed through fabricated numerical values.

---

## 46. Future Extensions

Future RP-LOG versions MAY introduce:

- Provider-specific observation adapters
- Streaming resource observations
- Signed observation receipts
- Hardware measurement attestations
- Detailed accelerator telemetry
- Cache accounting
- Network resource observations
- Storage resource observations
- Standardized resource attribution descriptors
- Cross-platform calibration metadata

Extensions MUST preserve historical observation interpretability.

New metrics MUST NOT silently redefine existing core metrics.

---

## 47. Specification Boundary

RP-LOG is an observation protocol.

It does not:

- Determine RP coefficients.
- Execute resource calculation formulas.
- Evaluate reasoning quality.
- Establish financial pricing.
- Enforce resource budgets.
- Assign knowledge ownership.
- Distribute economic value.
- Require private reasoning disclosure.

These responsibilities belong to other RRAP subprotocols or external systems.

---

## 48. Final Design Declaration

Resource accounting begins with observation.

Before calculating a resource index, the observation boundary must be established.

Before interpreting a measurement, its source and state must be preserved.

Before aggregating resource consumption, overlapping scopes must be identified.

Before correcting a record, its history must be preserved.

RP-LOG does not attempt to observe everything.

It preserves what can be observed and explicitly identifies what remains unknown.

> Observe what is observable.
>
> Preserve what is known.
>
> Declare what is unknown.
>
> Never fabricate what cannot be measured.

**Observation must precede resource accounting.**

---

End of RP-LOG v0.1 Observation Specification.
