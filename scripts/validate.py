#!/usr/bin/env python3
"""
Reasoning Resource Accounting Protocol (RRAP)
Reference Validator v0.1

File: scripts/validate.py

Requirements:
    Python 3.11+
    jsonschema >= 4.18, < 5

Usage:
    python scripts/validate.py

Reference implementation for:
    RP-LOG
    RP-FORMULA
    RP-AUDIT
    RP-LEDGER

This implementation does not establish source authenticity,
physical measurement accuracy or production authorization.
"""

from __future__ import annotations

import copy
import hashlib
import json
import re
import sys

from datetime import datetime
from decimal import (
    Context,
    Decimal,
    DecimalException,
    DivisionByZero,
    InvalidOperation,
    Overflow,
    Underflow,
    Subnormal,
    ROUND_HALF_EVEN,
    localcontext,
)
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker


# ============================================================
# 1. Configuration
# ============================================================

ROOT = Path(__file__).resolve().parents[1]

PROTOCOL_VERSION = "0.1"
CANONICALIZATION = "RP-CANON-001"
NORMALIZATION = "RP-NORM-001"
HASH_ALGORITHM = "sha256"

MAX_JSON_BYTES = 1048576
MAX_JSON_DEPTH = 128
MAX_NUMBER_DIGITS = 1024
MAX_NUMBER_EXPONENT = 1024
MAX_EXPANDED_NUMBER = 2048

MAX_EXPRESSION_DEPTH = 32
MAX_EXPRESSION_NODES = 256

SCALE = Decimal("0.000001")

METRIC_UNITS = {
    "input_tokens": "token",
    "visible_output_tokens": "token",
    "reasoning_tokens": "token",
    "latency_ms": "ms",
    "tool_calls": "count",
    "accelerator_seconds": "device-second",
    "energy_joule": "J",
}

INTEGER_METRICS = {
    "input_tokens",
    "visible_output_tokens",
    "reasoning_tokens",
    "tool_calls",
}

TOKEN_METRICS = {
    "input_tokens",
    "visible_output_tokens",
    "reasoning_tokens",
}

MEASUREMENT_STATES = {
    "measured",
    "provider_reported",
    "estimated",
    "unknown",
}

AUDIT_CHECKS = (
    "receipt_structure",
    "observation_validation",
    "profile_validation",
    "observation_hash",
    "input_snapshot_hash",
    "profile_hash",
    "receipt_hash",
    "observation_binding",
    "calculation_reproduction",
    "calculation_metadata",
    "measurement_completeness",
)

SCHEMA_FILES = {
    "observation": "schemas/reasoning-event.schema.json",
    "profile": "schemas/formula-profile.schema.json",
    "receipt": "schemas/calculation-receipt.schema.json",
    "ledger": "schemas/ledger-event.schema.json",
}

DECIMAL_PATTERN = re.compile(
    r"^-?(0|[1-9][0-9]*)(\.[0-9]+)?$"
)

HASH_PATTERN = re.compile(
    r"^sha256:[0-9a-f]{64}$"
)

UTC_PATTERN = re.compile(
    r"^\d{4}-\d{2}-\d{2}T"
    r"\d{2}:\d{2}:\d{2}"
    r"(\.\d+)?Z$"
)


# ============================================================
# 2. Error Model
# ============================================================

class ValidationError(Exception):

    def __init__(self, code, message, layer="semantic"):
        self.code = code
        self.message = message
        self.layer = layer

        super().__init__(f"{code}: {message}")


def require(condition, code, message, layer="semantic"):
    if not condition:
        raise ValidationError(code, message, layer)


def expect(condition, message):
    if not condition:
        raise AssertionError(message)


def expect_rejected(function, *args, **kwargs):
    try:
        function(*args, **kwargs)

    except ValidationError as error:
        return error

    raise AssertionError(
        "Expected rejection, but operation succeeded"
    )


# ============================================================
# 3. Strict JSON Parser
# ============================================================

def reject_duplicate_keys(pairs):
    result = {}

    for key, value in pairs:
        require(
            key not in result,
            "JSON-DUPLICATE",
            f"Duplicate property: {key}",
            "json_parser",
        )

        result[key] = value

    return result


def reject_non_finite(value):
    raise ValidationError(
        "JSON-NON-FINITE",
        f"Non-finite numeric value: {value}",
        "json_parser",
    )


def parse_decimal(value):
    try:
        number = Decimal(value)

    except DecimalException as error:
        raise ValidationError(
            "JSON-NUMBER",
            str(error),
            "json_parser",
        ) from error

    check_number_limits(number)

    return number


def check_number_limits(number):
    require(
        number.is_finite(),
        "JSON-NON-FINITE",
        "Non-finite number",
        "json_parser",
    )

    parts = number.as_tuple()

    require(
        len(parts.digits) <= MAX_NUMBER_DIGITS,
        "JSON-LIMIT",
        "Numeric significand limit exceeded",
        "json_parser",
    )

    require(
        abs(parts.exponent) <= MAX_NUMBER_EXPONENT,
        "JSON-LIMIT",
        "Numeric exponent limit exceeded",
        "json_parser",
    )


def validate_unicode(value):
    try:
        value.encode("utf-8", errors="strict")

    except UnicodeEncodeError as error:
        raise ValidationError(
            "JSON-UNICODE",
            "Invalid Unicode scalar value",
            "json_parser",
        ) from error


def validate_json_tree(value, depth=1):
    require(
        depth <= MAX_JSON_DEPTH,
        "JSON-LIMIT",
        "JSON depth limit exceeded",
        "json_parser",
    )

    if isinstance(value, dict):
        for key, item in value.items():

            require(
                isinstance(key, str),
                "JSON-KEY",
                "JSON object key must be a string",
                "json_parser",
            )

            validate_unicode(key)
            validate_json_tree(item, depth + 1)

    elif isinstance(value, list):
        for item in value:
            validate_json_tree(item, depth + 1)

    elif isinstance(value, str):
        validate_unicode(value)

    elif isinstance(value, bool) or value is None:
        return

    elif isinstance(value, (int, Decimal)):
        check_number_limits(Decimal(value))

    else:
        raise ValidationError(
            "JSON-TYPE",
            f"Unsupported JSON value: {type(value).__name__}",
            "json_parser",
        )


def strict_loads(raw):
    if isinstance(raw, str):
        validate_unicode(raw)
        raw = raw.encode("utf-8")

    require(
        len(raw) <= MAX_JSON_BYTES,
        "JSON-LIMIT",
        "JSON byte limit exceeded",
        "json_parser",
    )

    require(
        not raw.startswith(b"\xef\xbb\xbf"),
        "JSON-BOM",
        "UTF-8 BOM is not permitted",
        "json_parser",
    )

    try:
        value = json.loads(
            raw.decode("utf-8", errors="strict"),
            object_pairs_hook=reject_duplicate_keys,
            parse_float=parse_decimal,
            parse_int=parse_decimal,
            parse_constant=reject_non_finite,
        )

    except (
        UnicodeDecodeError,
        json.JSONDecodeError,
        RecursionError,
        ValueError,
    ) as error:

        raise ValidationError(
            "JSON-PARSE",
            str(error),
            "json_parser",
        ) from error

    validate_json_tree(value)

    return value


def load_json(relative_path):
    path = (ROOT / relative_path).resolve()

    require(
        path.is_relative_to(ROOT),
        "FILE-BOUNDARY",
        "File is outside the repository",
    )

    require(
        path.is_file(),
        "FILE-NOT-FOUND",
        str(relative_path),
    )

    require(
        path.stat().st_size <= MAX_JSON_BYTES,
        "JSON-LIMIT",
        f"File size limit exceeded: {relative_path}",
    )

    return strict_loads(path.read_bytes())


# ============================================================
# 4. RP-CANON-001
# ============================================================

def canonical_number(value):
    require(
        not isinstance(value, bool),
        "CANON-NUMBER",
        "Boolean is not a numeric resource",
    )

    number = Decimal(value)

    check_number_limits(number)

    if number.is_zero():
        return "0"

    parts = number.as_tuple()

    digit_count = len(parts.digits)
    exponent = parts.exponent

    expanded_length = max(
        digit_count,
        digit_count + exponent,
        2 - exponent,
    ) + 2

    require(
        expanded_length <= MAX_EXPANDED_NUMBER + 2,
        "CANON-LIMIT",
        "Expanded number limit exceeded",
    )

    text = format(number, "f")

    if "." in text:
        text = text.rstrip("0").rstrip(".")

    require(
        len(text) <= MAX_EXPANDED_NUMBER,
        "CANON-LIMIT",
        "Expanded number limit exceeded",
    )

    return text


def canonical_string(value):
    validate_unicode(value)

    return json.dumps(
        value,
        ensure_ascii=False,
        separators=(",", ":"),
    )


def canonical_text(value):

    if value is None:
        return "null"

    if value is True:
        return "true"

    if value is False:
        return "false"

    if isinstance(value, (int, Decimal)):
        return canonical_number(value)

    if isinstance(value, str):
        return canonical_string(value)

    if isinstance(value, list):

        return "[" + ",".join(
            canonical_text(item)
            for item in value
        ) + "]"

    if isinstance(value, dict):

        return "{" + ",".join(
            canonical_string(key)
            + ":"
            + canonical_text(value[key])

            for key in sorted(value)
        ) + "}"

    raise ValidationError(
        "CANON-TYPE",
        f"Unsupported type: {type(value).__name__}",
    )


def canonicalize(value):
    validate_json_tree(value)

    result = canonical_text(value).encode("utf-8")

    require(
        len(result) <= MAX_JSON_BYTES,
        "CANON-LIMIT",
        "Canonical byte limit exceeded",
    )

    return result


def sha256_hash(value):
    return (
        "sha256:"
        + hashlib.sha256(canonicalize(value)).hexdigest()
    )


def hash_without_field(record, excluded_field):
    return sha256_hash({
        key: value
        for key, value in record.items()
        if key != excluded_field
    })


def canonical_equal(left, right):
    return canonicalize(left) == canonicalize(right)


# ============================================================
# 5. JSON Schema Validation
# ============================================================

_SCHEMA_VALIDATORS = {}


def get_schema_validator(schema_type):

    if schema_type not in _SCHEMA_VALIDATORS:

        # Schema documents contain ordinary JSON numeric
        # constraints. Use native integers for schema loading.

        schema_path = ROOT / SCHEMA_FILES[schema_type]

        schema = json.loads(
            schema_path.read_text(encoding="utf-8")
        )

        Draft202012Validator.check_schema(schema)

        # The strict parser uses Decimal for all JSON numbers.
        # Extend the schema type checker accordingly.

        from jsonschema import validators

        def is_number(checker, instance):
            return (
                isinstance(instance, (int, Decimal))
                and not isinstance(instance, bool)
            )

        def is_integer(checker, instance):
            return (
                is_number(checker, instance)
                and Decimal(instance).is_finite()
                and Decimal(instance)
                == Decimal(instance).to_integral_value()
            )

        checker = (
            Draft202012Validator.TYPE_CHECKER
            .redefine("number", is_number)
            .redefine("integer", is_integer)
        )

        validator_class = validators.extend(
            Draft202012Validator,
            type_checker=checker,
        )

        _SCHEMA_VALIDATORS[schema_type] = validator_class(
            schema,
            format_checker=FormatChecker(),
        )

    return _SCHEMA_VALIDATORS[schema_type]


def validate_schema(record, schema_type):

    validator = get_schema_validator(schema_type)

    errors = sorted(
        validator.iter_errors(record),
        key=lambda error: (
            tuple(map(str, error.absolute_path)),
            error.message,
        ),
    )

    if errors:
        error = errors[0]

        path = "/" + "/".join(
            map(str, error.absolute_path)
        )

        raise ValidationError(
            f"SCHEMA-{schema_type.upper()}",
            f"{path}: {error.message}",
            "schema",
        )

    return True


# ============================================================
# 6. Timestamp and Decimal Utilities
# ============================================================

def parse_timestamp(value):

    require(
        isinstance(value, str)
        and UTC_PATTERN.fullmatch(value),
        "RPLOG-E011",
        "Invalid UTC timestamp",
    )

    try:
        return datetime.fromisoformat(
            value.replace("Z", "+00:00")
        )

    except ValueError as error:

        raise ValidationError(
            "RPLOG-E011",
            str(error),
        ) from error


def validate_interval(start, end):

    if start is not None:
        start = parse_timestamp(start)

    if end is not None:
        end = parse_timestamp(end)

    if start is not None and end is not None:

        require(
            end >= start,
            "RPLOG-E011",
            "Interval end precedes its start",
        )


def is_resource_number(value):
    return (
        isinstance(value, (int, Decimal))
        and not isinstance(value, bool)
        and Decimal(value).is_finite()
    )


def decimal_literal(value):

    require(
        isinstance(value, str)
        and DECIMAL_PATTERN.fullmatch(value),
        "RRAP-E007",
        "Invalid decimal literal",
    )

    digits = value.replace("-", "").replace(".", "")

    require(
        len(digits) <= 34,
        "RRAP-E007",
        "Decimal literal precision exceeded",
    )

    return Decimal(value)


def decimal_context():

    context = Context(
        prec=34,
        rounding=ROUND_HALF_EVEN,
        Emin=-999,
        Emax=999,
    )

    for signal in (
        DivisionByZero,
        InvalidOperation,
        Overflow,
        Underflow,
        Subnormal,
    ):
        context.traps[signal] = True

    return context


def format_result(value):

    require(
        value.is_finite() and value >= 0,
        "RRAP-E007",
        "Invalid nonnegative calculation result",
    )

    with localcontext(decimal_context()):

        result = value.quantize(
            SCALE,
            rounding=ROUND_HALF_EVEN,
        )

    if result.is_zero():
        result = abs(result)

    text = format(result, ".6f")

    require(
        len(text.replace(".", "")) <= 34,
        "RRAP-E007",
        "Result precision exceeded",
    )

    return text


# Ledger arithmetic uses scaled integers to avoid
# context-dependent rounding during aggregation.

def amount_to_integer(value):

    require(
        isinstance(value, str)
        and re.fullmatch(
            r"-?(0|[1-9][0-9]*)\.[0-9]{6}",
            value,
        ),
        "RPL-E021",
        "Invalid six-decimal accounting amount",
    )

    require(
        value != "-0.000000",
        "RPL-E021",
        "Negative zero is not permitted",
    )

    digits = value.replace("-", "").replace(".", "")

    require(
        len(digits) <= 34,
        "RPL-E021",
        "Accounting amount exceeds precision limit",
    )

    return int(value.replace(".", ""))


def integer_to_amount(value):

    sign = "-" if value < 0 else ""

    integer_part, fraction = divmod(
        abs(value),
        1000000,
    )

    return f"{sign}{integer_part}.{fraction:06d}"


# ============================================================
# 7. RP-LOG Observation Validation
# ============================================================

def validate_observation(
    event,
    records=None,
    trusted_context=None,
):

    records = records or {}

    validate_schema(event, "observation")

    event_id = event["event_id"]

    parse_timestamp(event["timestamp"])

    execution = event["execution"]

    validate_interval(
        execution["started_at"],
        execution["ended_at"],
    )

    boundary = event["boundary"]

    validate_interval(
        boundary["observed_from"],
        boundary["observed_until"],
    )

    require(
        execution["execution_id"]
        != execution["parent_execution_id"],
        "RPLOG-E010",
        "Self-parent execution",
    )

    require(
        event_id not in event["related_event_ids"],
        "RPLOG-E010",
        "Self-referencing related event",
    )

    for name, unit in METRIC_UNITS.items():

        metric = event["metrics"][name]

        state = metric["state"]
        value = metric["value"]

        require(
            state in MEASUREMENT_STATES,
            "RPLOG-E006",
            f"Invalid state: {name}",
        )

        require(
            metric["unit"] == unit,
            "RPLOG-E008",
            f"Invalid unit: {name}",
        )

        if state == "unknown":

            require(
                value is None,
                "RPLOG-E007",
                f"Unknown value must be null: {name}",
            )

        else:

            require(
                is_resource_number(value)
                and value >= 0,
                "RPLOG-E005",
                f"Invalid resource value: {name}",
            )

            if name in INTEGER_METRICS:

                require(
                    Decimal(value)
                    == Decimal(value).to_integral_value(),
                    "RPLOG-E005",
                    f"Fractional count: {name}",
                )

        if state == "estimated":

            require(
                isinstance(
                    metric.get("estimation_method"),
                    dict,
                ),
                "RPLOG-E012",
                f"Missing estimation method: {name}",
            )

        override = metric.get("boundary_override")

        if override:

            validate_interval(
                override["observed_from"],
                override["observed_until"],
            )

        provenance = metric.get("provenance")

        if provenance and provenance.get("observed_at"):
            parse_timestamp(provenance["observed_at"])

    energy = event["metrics"]["energy_joule"]

    if energy["state"] != "unknown":

        require(
            bool(
                event["measurement_semantics"]
                .get("energy_boundary")
            ),
            "RPLOG-E009",
            "Known energy requires an energy boundary",
        )

    if trusted_context:

        metric = event["metrics"][
            trusted_context["metric"]
        ]

        if (
            trusted_context["actual_source_id"]
            != trusted_context["event_source_id"]
        ):

            require(
                metric.get("provenance", {})
                .get("source_id")
                == trusted_context["actual_source_id"],
                "RPLOG-E016",
                "Missing independent source provenance",
            )

    validate_execution_hierarchy(
        event,
        records,
    )

    if event["event_type"] == "correction":

        target_id = event["supersedes_event_id"]

        require(
            target_id != event_id,
            "RPLOG-E014",
            "Self-referencing correction",
        )

        require(
            target_id in records,
            "RPLOG-E013",
            "Correction target unavailable",
        )

        target = records[target_id]

        require(
            execution["execution_id"]
            == target["execution"]["execution_id"]

            and boundary["boundary_id"]
            == target["boundary"]["boundary_id"],

            "RPLOG-E013",
            "Correction identity mismatch",
        )

        for existing in records.values():

            require(
                existing["event_id"] == event_id
                or existing.get("supersedes_event_id")
                != target_id,

                "RPLOG-E014",
                "Conflicting correction branch",
            )

        seen = {event_id}
        current = target

        while current["event_type"] == "correction":

            current_id = current["event_id"]

            require(
                current_id not in seen,
                "RPLOG-E014",
                "Correction lineage cycle",
            )

            seen.add(current_id)

            next_id = current["supersedes_event_id"]

            require(
                next_id in records,
                "RPLOG-E013",
                "Unresolved correction lineage",
            )

            current = records[next_id]

    return True


def validate_execution_hierarchy(event, records):

    parents = {}

    for record in [
        *records.values(),
        event,
    ]:

        execution = record["execution"]

        execution_id = execution["execution_id"]

        parent = execution["parent_execution_id"]

        if execution_id in parents:

            require(
                parents[execution_id] == parent,
                "RPLOG-E010",
                "Conflicting execution hierarchy",
            )

        parents[execution_id] = parent

    for start in parents:

        seen = set()
        current = start

        while current is not None:

            require(
                current not in seen,
                "RPLOG-E010",
                "Execution hierarchy cycle",
            )

            seen.add(current)

            current = parents.get(current)


def register_observation(records, event):

    event_id = event["event_id"]

    if event_id in records:

        require(
            canonical_equal(
                records[event_id],
                event,
            ),
            "RPLOG-E003",
            "Observation identity conflict",
        )

        return "idempotent_replay"

    validate_observation(event, records)

    records[event_id] = copy.deepcopy(event)

    return "accepted"


def lineage_root(event, records):

    current = event
    seen = set()

    while current["event_type"] == "correction":

        event_id = current["event_id"]

        require(
            event_id not in seen,
            "RPLOG-E014",
            "Correction lineage cycle",
        )

        seen.add(event_id)

        target = current["supersedes_event_id"]

        require(
            target in records,
            "RPLOG-E013",
            "Missing lineage target",
        )

        current = records[target]

    return current["event_id"]


# ============================================================
# 8. RP-FORMULA Profile Registry
# ============================================================

def profile_key(profile):
    return (
        profile["profile_id"],
        profile["profile_version"],
    )


def validate_expression(
    node,
    fields,
    coefficients,
    depth=1,
    counter=None,
):

    if counter is None:
        counter = [0]

    counter[0] += 1

    require(
        depth <= MAX_EXPRESSION_DEPTH
        and counter[0] <= MAX_EXPRESSION_NODES,
        "RRAP-E007",
        "Expression complexity limit exceeded",
    )

    require(
        isinstance(node, dict),
        "RRAP-E007",
        "Expression node must be an object",
    )

    keys = set(node)

    if keys == {"field"}:

        require(
            node["field"] in fields,
            "RRAP-E007",
            "Undeclared expression field",
        )

    elif keys == {"coefficient"}:

        require(
            node["coefficient"] in coefficients,
            "RRAP-E007",
            "Unknown expression coefficient",
        )

    elif keys == {"constant"}:

        decimal_literal(node["constant"])

    elif keys == {"op", "args"}:

        operation = node["op"]
        args = node["args"]

        require(
            operation in {
                "add",
                "subtract",
                "multiply",
                "divide",
            },
            "RRAP-E007",
            "Unsupported expression operation",
        )

        if operation in {"subtract", "divide"}:

            require(
                len(args) == 2,
                "RRAP-E007",
                "Invalid binary operation arity",
            )

        else:

            require(
                2 <= len(args) <= 32,
                "RRAP-E007",
                "Invalid operation arity",
            )

        for child in args:

            validate_expression(
                child,
                fields,
                coefficients,
                depth + 1,
                counter,
            )

    else:

        raise ValidationError(
            "RRAP-E007",
            "Invalid expression node",
        )


def expression_fields(node):

    if "field" in node:
        return {node["field"]}

    result = set()

    for child in node.get("args", []):
        result.update(expression_fields(child))

    return result


def validate_profile(profile):

    validate_schema(profile, "profile")

    inputs = profile["required_inputs"]

    fields = [item["field"] for item in inputs]

    require(
        len(fields) == len(set(fields)),
        "RRAP-E007",
        "Duplicate required input",
    )

    for item in inputs:

        require(
            METRIC_UNITS.get(item["field"])
            == item["unit"],
            "RRAP-E003",
            "Invalid required input unit",
        )

    for value in profile["coefficients"].values():
        decimal_literal(value)

    validate_expression(
        profile["expression"],
        set(fields),
        profile["coefficients"],
    )

    require(
        expression_fields(profile["expression"])
        == set(fields),
        "RRAP-E007",
        "Declared inputs and expression fields differ",
    )

    return True


class ProfileRegistry:

    def __init__(self, data):

        self.profiles = {}
        self.lifecycle = {}
        self.defaults = {}

        require(
            data["protocol"] == "RRAP"
            and data["protocol_version"] == "0.1",
            "RRAP-E004",
            "Unsupported registry version",
        )

        for profile in data["profiles"]:
            self.register(profile)

        for item in data["profile_lifecycle"]:

            key = (
                item["profile_id"],
                item["profile_version"],
            )

            require(
                key in self.profiles,
                "RRAP-E004",
                "Unknown lifecycle profile",
            )

            require(
                key not in self.lifecycle,
                "RRAP-E005",
                "Duplicate lifecycle identity",
            )

            self.lifecycle[key] = item["status"]

        for indicator, item in (
            data["default_profiles"].items()
        ):

            key = (
                item["profile_id"],
                item["profile_version"],
            )

            require(
                key in self.profiles
                and self.profiles[key]["indicator"]
                == indicator
                and self.lifecycle.get(key) == "active",
                "RRAP-E004",
                "Invalid default profile",
            )

            self.defaults[indicator] = key

    def register(self, profile):

        validate_profile(profile)

        key = profile_key(profile)

        if key in self.profiles:

            require(
                canonical_equal(
                    self.profiles[key],
                    profile,
                ),
                "RRAP-E005",
                "Conflicting profile identity",
            )

            return "idempotent_replay"

        self.profiles[key] = copy.deepcopy(profile)

        return "accepted"

    def resolve(self, profile_id, version):

        key = (profile_id, version)

        require(
            key in self.profiles,
            "RRAP-E004",
            f"Unknown profile: {key}",
        )

        return copy.deepcopy(self.profiles[key])

    def default(self, indicator):

        require(
            indicator in self.defaults,
            "RRAP-E004",
            "Unknown default indicator",
        )

        return self.resolve(*self.defaults[indicator])


# ============================================================
# 9. RP-NORM-001
# ============================================================

def normalize(event, profile):

    inputs = {}
    boundaries = {}
    provenance = {}

    for item in profile["required_inputs"]:

        name = item["field"]

        metric = event["metrics"][name]

        require(
            metric["unit"] == item["unit"],
            "RRAP-E003",
            f"Incompatible unit: {name}",
        )

        inputs[name] = {
            "value": metric["value"],
            "state": metric["state"],
            "unit": metric["unit"],
        }

        boundaries[name] = copy.deepcopy(
            metric.get("boundary_override")
            or event["boundary"]
        )

        provenance[name] = {
            "event_source": copy.deepcopy(
                event["source"]
            ),
            "metric_provenance": copy.deepcopy(
                metric.get("provenance")
            ),
            "estimation_method": copy.deepcopy(
                metric.get("estimation_method")
            ),
        }

    return {
        "normalization_version": NORMALIZATION,
        "observation_event_id": event["event_id"],
        "inputs": inputs,
        "effective_boundaries": boundaries,
        "effective_provenance": provenance,
        "measurement_semantics": copy.deepcopy(
            event["measurement_semantics"]
        ),
    }


def measurement_completeness(snapshot, profile):

    groups = {
        "unknown": [],
        "estimated": [],
        "provider_reported": [],
        "measured": [],
    }

    for item in profile["required_inputs"]:

        field = item["field"]

        state = snapshot["inputs"][field]["state"]

        groups[state].append(field)

    count = len(profile["required_inputs"])

    return {
        "required_count": count,
        "known_count": count - len(groups["unknown"]),
        "unknown_fields": groups["unknown"],
        "estimated_fields": groups["estimated"],
        "provider_reported_fields": groups[
            "provider_reported"
        ],
        "measured_fields": groups["measured"],
    }


# ============================================================
# 10. Deterministic Decimal Evaluation
# ============================================================

def evaluate_expression(
    node,
    inputs,
    coefficients,
):

    if "field" in node:

        return Decimal(
            inputs[node["field"]]["value"]
        )

    if "coefficient" in node:

        return decimal_literal(
            coefficients[node["coefficient"]]
        )

    if "constant" in node:

        return decimal_literal(node["constant"])

    values = [
        evaluate_expression(
            child,
            inputs,
            coefficients,
        )
        for child in node["args"]
    ]

    op = node["op"]

    result = values[0]

    for value in values[1:]:

        if op == "add":
            result += value

        elif op == "multiply":
            result *= value

        elif op == "subtract":
            result -= value

        elif op == "divide":
            result /= value

        else:

            raise ValidationError(
                "RRAP-E007",
                "Unsupported operation",
            )

    return result


def calculate(event, profile, records=None):

    validate_observation(event, records)

    validate_profile(profile)

    snapshot = normalize(event, profile)

    completeness = measurement_completeness(
        snapshot,
        profile,
    )

    result = {
        "observation_event_id": event["event_id"],
        "profile_id": profile["profile_id"],
        "profile_version": profile["profile_version"],
        "indicator": profile["indicator"],
        "status": "unavailable",
        "result": None,
        "output_unit": profile["output_unit"],
        "reason": None,
        "aggregation_policy": profile[
            "aggregation_policy"
        ],
        "calibration_scope": copy.deepcopy(
            profile["calibration_scope"]
        ),
        "measurement_completeness": completeness,
    }

    if completeness["unknown_fields"]:

        result["reason"] = "missing_required_input"

        return result

    semantics = snapshot["measurement_semantics"]

    token_fields = set(snapshot["inputs"]) & TOKEN_METRICS

    if (
        len(token_fields) > 1
        and semantics["token_overlap"] != "disjoint"
    ):

        result["reason"] = "unresolved_token_overlap"

        return result

    if profile["indicator"] == "RP-I":

        if (
            not semantics.get("accelerator_attribution")
            or semantics.get("latency_scope")
            in (None, "unknown")
        ):

            result["reason"] = (
                "missing_measurement_semantics"
            )

            return result

    try:

        with localcontext(decimal_context()):

            number = evaluate_expression(
                profile["expression"],
                snapshot["inputs"],
                profile["coefficients"],
            )

            result["result"] = format_result(number)

    except DivisionByZero:

        result["reason"] = "division_by_zero"

        return result

    except Overflow:

        result["reason"] = "arithmetic_overflow"

        return result

    except (Underflow, Subnormal):

        result["reason"] = "arithmetic_underflow"

        return result

    except DecimalException:

        result["reason"] = "invalid_arithmetic"

        return result

    result["status"] = "complete"

    return result


# ============================================================
# 11. RP-AUDIT Receipt Generation
# ============================================================

def generate_receipt(
    event,
    profile,
    receipt_id,
    created_at,
    records=None,
):

    parse_timestamp(created_at)

    calculation = calculate(
        event,
        profile,
        records,
    )

    snapshot = normalize(event, profile)

    receipt = {
        "protocol": "RP-AUDIT",
        "version": PROTOCOL_VERSION,
        "receipt_id": receipt_id,
        "created_at": created_at,
        "observation_event_id": event["event_id"],
        "observation_hash": sha256_hash(event),
        "normalization_version": NORMALIZATION,
        "input_snapshot": snapshot,
        "input_snapshot_hash": sha256_hash(snapshot),
        "profile_id": profile["profile_id"],
        "profile_version": profile["profile_version"],
        "profile_hash": sha256_hash(profile),
        "indicator": calculation["indicator"],
        "status": calculation["status"],
        "result": calculation["result"],
        "output_unit": calculation["output_unit"],
        "reason": calculation["reason"],
        "aggregation_policy": calculation[
            "aggregation_policy"
        ],
        "calibration_scope": calculation[
            "calibration_scope"
        ],
        "measurement_completeness": calculation[
            "measurement_completeness"
        ],
        "omitted_fields": [],
        "substitutions": {},
        "canonicalization": CANONICALIZATION,
        "hash_algorithm": HASH_ALGORITHM,
    }

    receipt["receipt_hash"] = sha256_hash(receipt)

    validate_schema(receipt, "receipt")

    return receipt


def register_receipt(records, receipt):

    validate_schema(receipt, "receipt")

    receipt_id = receipt["receipt_id"]

    if receipt_id in records:

        require(
            canonical_equal(
                records[receipt_id],
                receipt,
            ),
            "RPA-E004",
            "Receipt identity conflict",
        )

        return "idempotent_replay"

    records[receipt_id] = copy.deepcopy(receipt)

    return "accepted"


# ============================================================
# 12. Independent Audit Engine
# ============================================================

def audit_receipt(
    receipt,
    observation,
    profile,
    records=None,
    audit_id="audit-reference-001",
    verified_at="2026-12-03T00:00:07Z",
):

    checks = {
        name: "not_run"
        for name in AUDIT_CHECKS
    }

    errors = []

    def check(name, condition, code, message):

        checks[name] = "pass" if condition else "fail"

        if not condition:

            errors.append({
                "code": code,
                "check": name,
                "record_id": receipt.get("receipt_id"),
                "message": message,
            })

    def unavailable(name, code, message):

        checks[name] = "unavailable"

        errors.append({
            "code": code,
            "check": name,
            "record_id": receipt.get("receipt_id"),
            "message": message,
        })

    structure_valid = True
    observation_valid = False
    profile_valid = False

    try:

        validate_schema(receipt, "receipt")

        check(
            "receipt_structure",
            True,
            "RPA-E002",
            "",
        )

    except ValidationError as error:

        structure_valid = False

        check(
            "receipt_structure",
            False,
            "RPA-E002",
            str(error),
        )

    if observation is None:

        unavailable(
            "observation_validation",
            "RPA-E005",
            "Observation unavailable",
        )

    else:

        try:

            validate_observation(
                observation,
                records,
            )

            observation_valid = True

            check(
                "observation_validation",
                True,
                "RPA-E006",
                "",
            )

        except ValidationError as error:

            check(
                "observation_validation",
                False,
                "RPA-E006",
                str(error),
            )

    if profile is None:

        unavailable(
            "profile_validation",
            "RPA-E007",
            "Historical profile unavailable",
        )

    else:

        try:

            validate_profile(profile)

            profile_valid = True

            check(
                "profile_validation",
                True,
                "RPA-E008",
                "",
            )

        except ValidationError as error:

            check(
                "profile_validation",
                False,
                "RPA-E008",
                str(error),
            )

    if structure_valid:

        check(
            "receipt_hash",

            receipt["receipt_hash"]
            == hash_without_field(
                receipt,
                "receipt_hash",
            ),

            "RPA-E016",
            "Receipt hash mismatch",
        )

        check(
            "input_snapshot_hash",

            receipt["input_snapshot_hash"]
            == sha256_hash(
                receipt["input_snapshot"]
            ),

            "RPA-E014",
            "Input snapshot hash mismatch",
        )

        if observation_valid:

            check(
                "observation_hash",

                receipt["observation_hash"]
                == sha256_hash(observation),

                "RPA-E013",
                "Observation hash mismatch",
            )

        if profile_valid:

            check(
                "profile_hash",

                receipt["profile_hash"]
                == sha256_hash(profile),

                "RPA-E015",
                "Profile hash mismatch",
            )

        if observation_valid and profile_valid:

            reconstructed = normalize(
                observation,
                profile,
            )

            binding_matches = (

                receipt["observation_event_id"]
                == observation["event_id"]

                and receipt["profile_id"]
                == profile["profile_id"]

                and receipt["profile_version"]
                == profile["profile_version"]

                and receipt["normalization_version"]
                == NORMALIZATION

                and canonical_equal(
                    receipt["input_snapshot"],
                    reconstructed,
                )
            )

            check(
                "observation_binding",
                binding_matches,
                "RPA-E017",
                "Observation or profile binding mismatch",
            )

            calculated = calculate(
                observation,
                profile,
                records,
            )

            reproduction_matches = (

                receipt["status"]
                == calculated["status"]

                and receipt["result"]
                == calculated["result"]

                and receipt["reason"]
                == calculated["reason"]
            )

            if (
                receipt["status"]
                != calculated["status"]
            ):
                reproduction_code = "RPA-E019"

            elif (
                receipt["result"]
                != calculated["result"]
            ):
                reproduction_code = "RPA-E018"

            else:
                reproduction_code = "RPA-E020"

            check(
                "calculation_reproduction",
                reproduction_matches,
                reproduction_code,
                "Independent calculation mismatch",
            )

            metadata_fields = (
                "indicator",
                "output_unit",
                "aggregation_policy",
                "calibration_scope",
            )

            metadata_matches = all(

                canonical_equal(
                    receipt[field],
                    calculated[field],
                )

                for field in metadata_fields
            )

            check(
                "calculation_metadata",
                metadata_matches,
                "RPA-E021",
                "Calculation metadata mismatch",
            )

            check(
                "measurement_completeness",

                canonical_equal(
                    receipt["measurement_completeness"],
                    calculated["measurement_completeness"],
                ),

                "RPA-E022",
                "Measurement completeness mismatch",
            )

    if "fail" in checks.values():
        outcome = "rejected"

    elif all(
        value == "pass"
        for value in checks.values()
    ):
        outcome = "verified"

    else:
        outcome = "unavailable"

    return {
        "protocol": "RP-AUDIT",
        "version": PROTOCOL_VERSION,
        "audit_id": audit_id,
        "receipt_id": receipt.get("receipt_id"),
        "receipt_hash": receipt.get("receipt_hash"),
        "verifier_id": "verifier://reference-validator",
        "verified_at": verified_at,
        "outcome": outcome,
        "checks": checks,
        "errors": errors,
        "authenticity": "not_verified",
    }


# ============================================================
# 13. Accounting Basis
# ============================================================

def create_accounting_basis(
    receipt,
    accounting_scope_id,
):

    require(
        receipt["status"] == "complete",
        "RPL-E010",
        "Incomplete calculation",
    )

    require(
        receipt["aggregation_policy"] == "additive"
        and receipt["indicator"] in {"RP-E", "RP-J"},
        "RPL-E011",
        "Non-additive indicator",
    )

    snapshot = receipt["input_snapshot"]

    semantics = snapshot["measurement_semantics"]

    if receipt["indicator"] == "RP-E":

        resource_semantics = {
            key: semantics[key]

            for key in (
                "tokenizer_id",
                "token_definition_id",
                "token_overlap",
                "tool_call_scope",
            )
        }

        require(
            bool(resource_semantics["tokenizer_id"])

            and bool(
                resource_semantics["token_definition_id"]
            )

            and resource_semantics["token_overlap"]
            == "disjoint"

            and resource_semantics["tool_call_scope"]
            in {"direct_only", "inclusive", "partial"},

            "RPL-E033",
            "Unresolved token accounting semantics",
        )

    else:

        provenance = snapshot[
            "effective_provenance"
        ]["energy_joule"]["metric_provenance"]

        boundary = snapshot[
            "effective_boundaries"
        ]["energy_joule"]

        require(
            provenance is not None
            and bool(provenance.get("method"))
            and boundary["coverage"]
            in {"self_only", "inclusive", "partial"},

            "RPL-E033",
            "Unresolved energy attribution",
        )

        resource_semantics = {
            "energy_boundary": semantics[
                "energy_boundary"
            ],
            "attribution_method": provenance["method"],
            "measurement_scope": boundary["coverage"],
        }

    return {
        "accounting_scope_id": accounting_scope_id,
        "indicator": receipt["indicator"],
        "output_unit": receipt["output_unit"],
        "profile_id": receipt["profile_id"],
        "profile_version": receipt["profile_version"],
        "profile_hash": receipt["profile_hash"],
        "calibration_scope_id": receipt[
            "calibration_scope"
        ]["scope_id"],
        "resource_semantics": resource_semantics,
    }


# ============================================================
# 14. RP-LEDGER Event Generation
# ============================================================

def create_consumption(
    ledger_id,
    event_id,
    sequence,
    recorded_at,
    basis,
    observation,
    receipt,
    audit,
):

    event = {
        "protocol": "RP-LEDGER",
        "version": PROTOCOL_VERSION,
        "ledger_id": ledger_id,
        "ledger_event_id": event_id,
        "sequence": sequence,
        "event_type": "consumption",
        "recorded_at": recorded_at,
        "accounting_basis": copy.deepcopy(basis),
        "accounting_basis_hash": sha256_hash(basis),
        "amount": receipt["result"],
        "observation_event_id": observation["event_id"],
        "observation_hash": sha256_hash(observation),
        "receipt_id": receipt["receipt_id"],
        "receipt_hash": receipt["receipt_hash"],
        "audit_id": audit["audit_id"],
        "canonicalization": CANONICALIZATION,
        "hash_algorithm": HASH_ALGORITHM,
    }

    event["ledger_event_hash"] = sha256_hash(event)

    return event


def create_adjustment(
    target,
    event_id,
    sequence,
    recorded_at,
    amount,
    adjustment_type,
    reason,
    authority,
    correction_receipt=None,
    correction_audit=None,
):

    event = {
        "protocol": "RP-LEDGER",
        "version": PROTOCOL_VERSION,
        "ledger_id": target["ledger_id"],
        "ledger_event_id": event_id,
        "sequence": sequence,
        "event_type": "adjustment",
        "recorded_at": recorded_at,
        "accounting_basis": copy.deepcopy(
            target["accounting_basis"]
        ),
        "accounting_basis_hash": target[
            "accounting_basis_hash"
        ],
        "amount": amount,
        "target_ledger_event_id": target[
            "ledger_event_id"
        ],
        "target_ledger_event_hash": target[
            "ledger_event_hash"
        ],
        "adjustment_type": adjustment_type,
        "adjustment_reason": reason,
        "authorized_by": authority,

        "correction_receipt_id": (
            correction_receipt["receipt_id"]
            if correction_receipt else None
        ),

        "correction_receipt_hash": (
            correction_receipt["receipt_hash"]
            if correction_receipt else None
        ),

        "correction_audit_id": (
            correction_audit["audit_id"]
            if correction_audit else None
        ),

        "canonicalization": CANONICALIZATION,
        "hash_algorithm": HASH_ALGORITHM,
    }

    event["ledger_event_hash"] = sha256_hash(event)

    return event


# ============================================================
# 15. In-memory Ledger Engine
#
# Single-process reference implementation.
# Production concurrency is outside this engine's scope.
# ============================================================

class Ledger:

    def __init__(
        self,
        ledger_id,
        registry,
        authorities=None,
        allow_test_profiles=False,
    ):

        self.ledger_id = ledger_id
        self.registry = registry

        self.authorities = set(authorities or [])

        self.allow_test_profiles = allow_test_profiles

        self.observations = {}
        self.receipts = {}
        self.audits = {}

        self.events = []

        # Trusted test-harness decisions only.
        # Never populate from an untrusted ledger event.

        self.boundary_evidence = {}

    def register_observation(self, event):

        return register_observation(
            self.observations,
            event,
        )

    def register_receipt(self, receipt):

        return register_receipt(
            self.receipts,
            receipt,
        )

    def verify(self, receipt_id, audit_id):

        receipt = self.receipts[receipt_id]

        observation = self.observations.get(
            receipt["observation_event_id"]
        )

        try:

            profile = self.registry.resolve(
                receipt["profile_id"],
                receipt["profile_version"],
            )

        except ValidationError:

            profile = None

        audit = audit_receipt(
            receipt,
            observation,
            profile,
            self.observations,
            audit_id=audit_id,
        )

        require(
            audit_id not in self.audits
            or canonical_equal(
                self.audits[audit_id],
                audit,
            ),
            "RPA-E004",
            "Audit identity conflict",
        )

        self.audits[audit_id] = copy.deepcopy(audit)

        return audit

    def head(self):

        return len(self.events)

    def find_event(self, event_id):

        return next(
            (
                event
                for event in self.events
                if event["ledger_event_id"] == event_id
            ),
            None,
        )

    def effective_amount(self, original):

        value = amount_to_integer(
            original["amount"]
        )

        for event in self.events:

            if (
                event["event_type"] == "adjustment"

                and event["target_ledger_event_id"]
                == original["ledger_event_id"]
            ):

                value += amount_to_integer(
                    event["amount"]
                )

        return value

    def current_observation(self, original):

        observation_id = original[
            "observation_event_id"
        ]

        for event in self.events:

            if (
                event["event_type"] == "adjustment"

                and event["target_ledger_event_id"]
                == original["ledger_event_id"]

                and event["adjustment_type"]
                == "observation_correction"
            ):

                receipt = self.receipts[
                    event["correction_receipt_id"]
                ]

                observation_id = receipt[
                    "observation_event_id"
                ]

        return self.observations[observation_id]

    def check_receipt(
        self,
        receipt_id,
        receipt_hash,
        audit_id,
        basis,
    ):

        require(
            receipt_id in self.receipts,
            "RPL-E007",
            "Receipt unavailable",
        )

        receipt = self.receipts[receipt_id]

        require(
            receipt["receipt_hash"] == receipt_hash,
            "RPL-E007",
            "Receipt hash reference mismatch",
        )

        audit = self.audits.get(audit_id)

        require(
            audit is not None
            and audit["outcome"] == "verified"
            and audit["receipt_id"] == receipt_id
            and audit["receipt_hash"] == receipt_hash,
            "RPL-E009",
            "Trusted local audit required",
        )

        # Repeat independent verification before admission.

        observation = self.observations[
            receipt["observation_event_id"]
        ]

        profile = self.registry.resolve(
            receipt["profile_id"],
            receipt["profile_version"],
        )

        repeated = audit_receipt(
            receipt,
            observation,
            profile,
            self.observations,
        )

        require(
            repeated["outcome"] == "verified",
            "RPL-E009",
            "Receipt reverification failed",
        )

        expected_basis = create_accounting_basis(
            receipt,
            basis["accounting_scope_id"],
        )

        require(
            canonical_equal(
                expected_basis,
                basis,
            ),
            "RPL-E013",
            "Accounting basis mismatch",
        )

        key = profile_key(profile)

        require(
            self.allow_test_profiles

            or self.registry.lifecycle.get(key)
            == "active",

            "RPL-E012",
            "Profile is not enabled for standard admission",
        )

        return receipt

    def set_boundary_evidence(
        self,
        first,
        second,
        basis_hash,
        decision,
    ):

        require(
            decision in {
                "disjoint",
                "overlapping",
                "unknown",
            },
            "RPL-E018",
            "Invalid boundary decision",
        )

        key = (
            basis_hash,
            tuple(sorted([
                sha256_hash(first),
                sha256_hash(second),
            ])),
        )

        self.boundary_evidence[key] = decision

    def overlap(self, first, second, basis_hash):

        first_execution = first["execution"]
        second_execution = second["execution"]

        if (
            first_execution["execution_id"]
            == second_execution["execution_id"]

            and first["boundary"]["boundary_id"]
            == second["boundary"]["boundary_id"]
        ):

            return "overlapping"

        def ancestors(event):

            parents = {
                item["execution"]["execution_id"]:
                item["execution"]["parent_execution_id"]

                for item in self.observations.values()
            }

            result = set()

            current = event["execution"][
                "parent_execution_id"
            ]

            while current is not None:

                if current in result:
                    break

                result.add(current)

                current = parents.get(current)

            return result

        def inclusive(event):

            return (
                event["boundary"]["coverage"]
                == "inclusive"

                or any(
                    metric.get("boundary_override", {})
                    .get("coverage") == "inclusive"

                    for metric in event["metrics"].values()
                )
            )

        if (
            inclusive(first)

            and first_execution["execution_id"]
            in ancestors(second)
        ):

            return "overlapping"

        if (
            inclusive(second)

            and second_execution["execution_id"]
            in ancestors(first)
        ):

            return "overlapping"

        key = (
            basis_hash,
            tuple(sorted([
                sha256_hash(first),
                sha256_hash(second),
            ])),
        )

        return self.boundary_evidence.get(
            key,
            "unknown",
        )

    def check_independence(
        self,
        candidate,
        basis_hash,
        excluded_target=None,
    ):

        for prior in self.events:

            if prior["event_type"] != "consumption":
                continue

            if (
                prior["accounting_basis_hash"]
                != basis_hash
            ):
                continue

            if (
                prior["ledger_event_id"]
                == excluded_target
            ):
                continue

            existing = self.current_observation(prior)

            decision = self.overlap(
                existing,
                candidate,
                basis_hash,
            )

            require(
                decision != "overlapping",
                "RPL-E017",
                "Resource overlap detected",
            )

            require(
                decision == "disjoint",
                "RPL-E018",
                "Resource independence unavailable",
            )

    def admit(self, event):

        validate_schema(event, "ledger")

        require(
            event["ledger_id"] == self.ledger_id,
            "RPL-E003",
            "Ledger identity mismatch",
        )

        require(
            event["ledger_event_hash"]
            == hash_without_field(
                event,
                "ledger_event_hash",
            ),
            "RPL-E027",
            "Ledger event hash mismatch",
        )

        basis = event["accounting_basis"]

        basis_hash = event["accounting_basis_hash"]

        require(
            basis_hash == sha256_hash(basis),
            "RPL-E028",
            "Accounting basis hash mismatch",
        )

        existing = self.find_event(
            event["ledger_event_id"]
        )

        if existing is not None:

            require(
                canonical_equal(existing, event),
                "RPL-E004",
                "Ledger identity conflict",
            )

            return "idempotent_replay"

        require(
            event["sequence"] == self.head() + 1,
            "RPL-E005",
            "Non-contiguous ledger sequence",
        )

        parse_timestamp(event["recorded_at"])

        amount = amount_to_integer(event["amount"])

        if event["event_type"] == "consumption":

            receipt = self.check_receipt(
                event["receipt_id"],
                event["receipt_hash"],
                event["audit_id"],
                basis,
            )

            observation_id = event[
                "observation_event_id"
            ]

            require(
                observation_id in self.observations,
                "RPL-E006",
                "Observation unavailable",
            )

            observation = self.observations[
                observation_id
            ]

            require(
                receipt["observation_event_id"]
                == observation_id

                and receipt["observation_hash"]
                == event["observation_hash"]

                and event["observation_hash"]
                == sha256_hash(observation),

                "RRAP-E015",
                "Observation binding mismatch",
            )

            require(
                observation["event_type"] == "observation",
                "RPL-E026",
                "Correction requires adjustment",
            )

            require(
                amount >= 0

                and event["amount"]
                == receipt["result"],

                "RPL-E015",
                "Consumption amount mismatch",
            )

            root = lineage_root(
                observation,
                self.observations,
            )

            for prior in self.events:

                if prior["event_type"] != "consumption":
                    continue

                if (
                    prior["accounting_basis_hash"]
                    != basis_hash
                ):
                    continue

                prior_observation = self.observations[
                    prior["observation_event_id"]
                ]

                prior_root = lineage_root(
                    prior_observation,
                    self.observations,
                )

                require(
                    prior_root != root,
                    "RPL-E016",
                    "Duplicate consumption lineage",
                )

            self.check_independence(
                observation,
                basis_hash,
            )

        else:

            self.validate_adjustment(event, amount)

        # Commit only after all admission checks succeed.

        self.events.append(copy.deepcopy(event))

        return "admitted"

    def validate_adjustment(self, event, amount):

        require(
            event["authorized_by"] in self.authorities,
            "RPL-E023",
            "Unauthorized adjustment",
        )

        target = self.find_event(
            event["target_ledger_event_id"]
        )

        require(
            target is not None
            and target["event_type"] == "consumption"
            and target["sequence"] < event["sequence"]
            and target["ledger_event_hash"]
            == event["target_ledger_event_hash"],
            "RPL-E019",
            "Invalid adjustment target",
        )

        require(
            target["accounting_basis_hash"]
            == event["accounting_basis_hash"],
            "RPL-E020",
            "Adjustment basis mismatch",
        )

        current = self.effective_amount(target)

        require(
            amount != 0,
            "RPL-E021",
            "Zero adjustment",
        )

        require(
            current + amount >= 0,
            "RPL-E022",
            "Negative effective consumption",
        )

        adjustment_type = event["adjustment_type"]

        if adjustment_type == "reversal":

            require(
                current > 0 and amount == -current,
                "RPL-E032",
                "Invalid full reversal",
            )

        correction_id = event[
            "correction_receipt_id"
        ]

        if correction_id is None:

            require(
                amount < 0

                and adjustment_type
                != "observation_correction",

                "RPL-E024",
                "Correction evidence required",
            )

            return True

        for prior in self.events:

            require(
                prior["accounting_basis_hash"]
                != event["accounting_basis_hash"]

                or prior.get("correction_receipt_id")
                != correction_id,

                "RPL-E025",
                "Correction receipt already applied",
            )

        receipt = self.check_receipt(
            correction_id,
            event["correction_receipt_hash"],
            event["correction_audit_id"],
            event["accounting_basis"],
        )

        corrected = self.observations[
            receipt["observation_event_id"]
        ]

        original = self.observations[
            target["observation_event_id"]
        ]

        require(
            lineage_root(
                corrected,
                self.observations,
            )
            == lineage_root(
                original,
                self.observations,
            ),
            "RPL-E026",
            "Correction lineage mismatch",
        )

        previous = self.current_observation(target)

        if adjustment_type == "observation_correction":

            require(
                corrected["event_type"] == "correction"

                and corrected["supersedes_event_id"]
                == previous["event_id"],

                "RPL-E026",
                "Invalid correction successor",
            )

            self.check_independence(
                corrected,
                event["accounting_basis_hash"],
                excluded_target=target["ledger_event_id"],
            )

        else:

            require(
                corrected["event_id"]
                == previous["event_id"],
                "RPL-E026",
                "New revision requires observation correction",
            )

        corrected_amount = amount_to_integer(
            receipt["result"]
        )

        require(
            amount == corrected_amount - current,
            "RPL-E021",
            "Incorrect correction delta",
        )

        return True

    def project(self, basis_hash, sequence=None):

        if sequence is None:
            sequence = self.head()

        require(
            isinstance(sequence, (int, Decimal))

            and not isinstance(sequence, bool)

            and sequence == int(sequence)

            and 0 <= sequence <= self.head(),

            "RPL-E029",
            "Invalid projection sequence",
        )

        prefix = self.events[:int(sequence)]

        for index, event in enumerate(prefix, 1):

            require(
                event["sequence"] == index

                and event["ledger_event_hash"]
                == hash_without_field(
                    event,
                    "ledger_event_hash",
                ),

                "RPL-E030",
                "Invalid ledger history prefix",
            )

        selected = [
            event
            for event in prefix
            if event["accounting_basis_hash"]
            == basis_hash
        ]

        if not selected:
            return None

        basis = selected[0]["accounting_basis"]

        gross = 0
        adjustment = 0

        original_count = 0
        adjustment_count = 0

        for event in selected:

            amount = amount_to_integer(
                event["amount"]
            )

            if event["event_type"] == "consumption":

                gross += amount
                original_count += 1

            else:

                adjustment += amount
                adjustment_count += 1

        return {
            "protocol": "RP-LEDGER",
            "version": PROTOCOL_VERSION,
            "ledger_id": self.ledger_id,
            "accounting_basis_hash": basis_hash,
            "projection_type": "basis_total",
            "projection_parameters": {},
            "source_sequence": int(sequence),
            "indicator": basis["indicator"],
            "output_unit": basis["output_unit"],
            "profile_id": basis["profile_id"],
            "profile_version": basis["profile_version"],
            "original_entry_count": original_count,
            "adjustment_count": adjustment_count,
            "gross_consumption": integer_to_amount(gross),
            "net_adjustment": integer_to_amount(adjustment),
            "effective_consumption": integer_to_amount(
                gross + adjustment
            ),
        }


# ============================================================
# 16. Fixture Mutation Utilities
# ============================================================

def deep_merge(original, overrides):

    result = copy.deepcopy(original)

    for key, value in overrides.items():

        if (
            isinstance(value, dict)
            and isinstance(result.get(key), dict)
        ):

            result[key] = deep_merge(
                result[key],
                value,
            )

        else:

            result[key] = copy.deepcopy(value)

    return result


def remove_json_pointer(record, pointer):

    require(
        pointer.startswith("/"),
        "FIXTURE-POINTER",
        "Invalid JSON Pointer",
    )

    parts = [
        part.replace("~1", "/").replace("~0", "~")

        for part in pointer[1:].split("/")
    ]

    current = record

    for part in parts[:-1]:

        if isinstance(current, list):
            current = current[int(part)]

        else:
            current = current[part]

    if isinstance(current, list):
        del current[int(parts[-1])]

    else:
        del current[parts[-1]]


def materialize_observation(case):

    event = load_json(case["source"])

    event = deep_merge(
        event,
        case.get("overrides", {}),
    )

    for pointer in case.get("remove_fields", []):

        remove_json_pointer(event, pointer)

    return event


def expect_fields(actual, expected, fields):

    for field in fields:

        if field in expected:

            expect(
                canonical_equal(
                    actual.get(field),
                    expected[field],
                ),
                f"Field mismatch: {field}",
            )


# ============================================================
# 17. Reference Test Suite
# ============================================================

class ReferenceSuite:

    def __init__(self):

        self.registry = ProfileRegistry(
            load_json(
                "registry/formula-profiles.json"
            )
        )

        self.basic = load_json(
            "examples/basic-event.json"
        )

        self.agent = load_json(
            "examples/agent-event.json"
        )

        self.unknown = load_json(
            "examples/unknown-resource.json"
        )

        self.failed = load_json(
            "examples/failed-event.json"
        )

        self.receipt = load_json(
            "examples/calculation-receipt.json"
        )

        self.passed = 0
        self.failed_tests = 0

        self.authority = (
            "authority://local-accounting-operator"
        )

    def run_test(self, name, function):

        try:

            function()

            self.passed += 1

            print(f"[PASS] {name}")

        except Exception as error:

            self.failed_tests += 1

            print(
                f"[FAIL] {name}: "
                f"{type(error).__name__}: {error}"
            )

    def default_profile(self):

        return self.registry.default("RP-E")

    def new_ledger(
        self,
        ledger_id="ledger-research-001",
        scope_id="scope-project-001",
    ):

        ledger = Ledger(
            ledger_id,
            self.registry,
            authorities={self.authority},
        )

        ledger.register_observation(self.basic)

        ledger.register_receipt(self.receipt)

        audit = ledger.verify(
            self.receipt["receipt_id"],
            "audit-001",
        )

        expect(
            audit["outcome"] == "verified",
            f"Baseline audit failed: {audit['errors']}",
        )

        basis = create_accounting_basis(
            self.receipt,
            scope_id,
        )

        original = create_consumption(
            ledger_id,
            "ledger-event-001",
            1,
            "2026-12-03T00:00:08Z",
            basis,
            self.basic,
            self.receipt,
            audit,
        )

        expect(
            ledger.admit(original) == "admitted",
            "Baseline admission failed",
        )

        return ledger, original

    # --------------------------------------------------------
    # Canonicalization
    # --------------------------------------------------------

    def test_canonicalization(self):

        expect(
            sha256_hash({})
            ==
            "sha256:"
            "44136fa355b3678a1146ad16f7e8649e"
            "94fb4fc21fe77e8310c060f61caaff8a",
            "Empty object hash mismatch",
        )

        expect(
            canonicalize(
                strict_loads(
                    '{"b":2.0,"a":1e0}'
                )
            )
            == b'{"a":1,"b":2}',
            "Canonical ordering or decimal mismatch",
        )

        expect(
            canonicalize(
                strict_loads("-0.0000")
            ) == b"0",
            "Signed zero normalization failed",
        )

    # --------------------------------------------------------
    # Four observation examples
    # --------------------------------------------------------

    def test_basic(self):

        profile = self.default_profile()

        result = calculate(
            self.basic,
            profile,
        )

        expect(
            result["result"] == "2400.000000",
            "Basic calculation mismatch",
        )

        for indicator in ("RP-I", "RP-J"):

            result = calculate(
                self.basic,
                self.registry.default(indicator),
            )

            expect(
                result["status"] == "unavailable",
                f"Unexpected complete result: {indicator}",
            )

    def test_agent(self):

        expected = {
            "RP-E": "2550.000000",
            "RP-I": "20.800000",
            "RP-J": "125.500000",
        }

        for indicator, value in expected.items():

            result = calculate(
                self.agent,
                self.registry.default(indicator),
            )

            expect(
                result["status"] == "complete"
                and result["result"] == value,
                f"Agent result mismatch: {indicator}",
            )

    def test_unknown(self):

        for indicator in ("RP-E", "RP-I", "RP-J"):

            result = calculate(
                self.unknown,
                self.registry.default(indicator),
            )

            expect(
                result["status"] == "unavailable"
                and result["result"] is None
                and result["reason"]
                == "missing_required_input",
                f"Unknown handling failed: {indicator}",
            )

        expect(
            self.unknown["metrics"]["tool_calls"]["value"]
            == 0,

            "Known zero was lost",
        )

    def test_failed(self):

        expected = {
            "RP-E": "3300.000000",
            "RP-I": "54.720000",
            "RP-J": "180.000000",
        }

        expect(
            self.failed["execution"]["outcome"] == "failed",
            "Failed observation outcome mismatch",
        )

        for indicator, value in expected.items():

            result = calculate(
                self.failed,
                self.registry.default(indicator),
            )

            expect(
                result["status"] == "complete"
                and result["result"] == value,
                f"Failed execution result mismatch: {indicator}",
            )

    # --------------------------------------------------------
    # Stored calculation receipt
    # --------------------------------------------------------

    def test_calculation_receipt(self):

        profile = self.default_profile()

        generated = generate_receipt(
            self.basic,
            profile,
            self.receipt["receipt_id"],
            self.receipt["created_at"],
        )

        for field in (
            "observation_hash",
            "profile_hash",
            "input_snapshot_hash",
            "receipt_hash",
        ):

            expect(
                generated[field] == self.receipt[field],

                f"{field} mismatch: "
                f"stored={self.receipt[field]} "
                f"recalculated={generated[field]}",
            )

        expect(
            canonical_equal(
                generated,
                self.receipt,
            ),
            "Stored receipt differs from reconstruction",
        )

        audit = audit_receipt(
            self.receipt,
            self.basic,
            profile,
        )

        expect(
            audit["outcome"] == "verified",
            f"Baseline audit failed: {audit['errors']}",
        )

    # --------------------------------------------------------
    # Historical formula reproduction
    # --------------------------------------------------------

    def test_version_change(self):

        fixture = load_json(
            "examples/formula-version-change.json"
        )

        receipts = []

        for section in ("baseline", "revised"):

            definition = fixture[section]

            profile = self.registry.resolve(
                definition["profile_id"],
                definition["profile_version"],
            )

            expect(
                sha256_hash(profile)
                == definition["profile_hash"],
                f"Profile hash mismatch: {section}",
            )

            expect_fields(
                profile["coefficients"],
                definition["expected_coefficients"],
                definition["expected_coefficients"].keys(),
            )

            result = calculate(
                self.basic,
                profile,
            )

            expect_fields(
                result,
                definition["expected_calculation"],
                definition["expected_calculation"].keys(),
            )

            receipt = generate_receipt(
                self.basic,
                profile,
                f"receipt-version-{section}",
                "2026-12-03T00:04:00Z",
            )

            audit = audit_receipt(
                receipt,
                self.basic,
                profile,
            )

            expect(
                audit["outcome"] == "verified",
                "Historical calculation audit failed",
            )

            receipts.append(receipt)

        old, new = receipts

        expect(
            old["observation_hash"]
            == new["observation_hash"],
            "Observation changed across formula versions",
        )

        expect(
            old["input_snapshot_hash"]
            == new["input_snapshot_hash"],
            "Input snapshot changed unexpectedly",
        )

        expect(
            old["profile_hash"] != new["profile_hash"],
            "Profile identity was not separated",
        )

        expect(
            old["receipt_hash"] != new["receipt_hash"],
            "Receipt identity was not separated",
        )

        old_basis = create_accounting_basis(
            old,
            "scope-version-test-001",
        )

        new_basis = create_accounting_basis(
            new,
            "scope-version-test-001",
        )

        expect(
            sha256_hash(old_basis)
            != sha256_hash(new_basis),
            "Cross-version accounting basis collision",
        )

        expect(
            self.default_profile()["profile_version"]
            == "1.0.0",
            "Default profile changed unexpectedly",
        )

        self.test_calculation_receipt()

    # --------------------------------------------------------
    # Append-only correction
    # --------------------------------------------------------

    def test_ledger_adjustment(self):

        fixture = load_json(
            "examples/ledger-adjustment.json"
        )

        ledger, original = self.new_ledger()

        original_hash = original["ledger_event_hash"]

        correction = fixture[
            "observation_correction"
        ]

        ledger.register_observation(correction)

        generation = fixture[
            "corrected_receipt_generation"
        ]

        profile = self.registry.resolve(
            generation["profile_id"],
            generation["profile_version"],
        )

        receipt = generate_receipt(
            correction,
            profile,
            generation["receipt_id"],
            generation["created_at"],
            ledger.observations,
        )

        expect(
            receipt["result"] == "2300.000000",
            "Correction result mismatch",
        )

        ledger.register_receipt(receipt)

        audit = ledger.verify(
            receipt["receipt_id"],
            generation["audit_id"],
        )

        expect(
            audit["outcome"] == "verified",
            "Corrected receipt audit failed",
        )

        settings = fixture["adjustment"]

        adjustment = create_adjustment(
            original,
            settings["ledger_event_id"],
            2,
            settings["recorded_at"],
            settings["expected_amount"],
            settings["adjustment_type"],
            settings["adjustment_reason"],
            settings["authorized_by"],
            receipt,
            audit,
        )

        expect(
            ledger.admit(adjustment) == "admitted",
            "Correction admission failed",
        )

        for expected in fixture["expected_projections"]:

            actual = ledger.project(
                original["accounting_basis_hash"],
                expected["source_sequence"],
            )

            expect_fields(
                actual,
                expected,
                expected.keys(),
            )

        expect(
            ledger.events[0]["ledger_event_hash"]
            == original_hash,
            "Original event was modified",
        )

        # Independent negative cases.

        for case in fixture["negative_cases"]:

            isolated = copy.deepcopy(ledger)

            candidate = case["candidate"]

            target = isolated.find_event(
                candidate["target_ledger_event_id"]
            )

            correction_receipt = None
            correction_audit = None

            if candidate.get("correction_receipt_id"):

                correction_receipt = isolated.receipts[
                    candidate["correction_receipt_id"]
                ]

                correction_audit = isolated.audits[
                    candidate["correction_audit_id"]
                ]

            invalid = create_adjustment(
                target,
                candidate["ledger_event_id"],
                candidate["sequence"],
                "2026-12-03T00:10:01Z",
                candidate["amount"],
                candidate["adjustment_type"],
                candidate["adjustment_reason"],
                candidate["authorized_by"],
                correction_receipt,
                correction_audit,
            )

            before = copy.deepcopy(isolated.events)

            expect_rejected(
                isolated.admit,
                invalid,
            )

            expect(
                canonical_equal(
                    before,
                    isolated.events,
                ),
                "Rejected adjustment modified the ledger",
            )

        # Full reversal test in a separate branch.

        isolated = copy.deepcopy(ledger)

        candidate = fixture[
            "reversal_test"
        ]["candidate"]

        reversal = create_adjustment(
            original,
            candidate["ledger_event_id"],
            candidate["sequence"],
            candidate["recorded_at"],
            candidate["amount"],
            candidate["adjustment_type"],
            candidate["adjustment_reason"],
            candidate["authorized_by"],
        )

        expect(
            isolated.admit(reversal) == "admitted",
            "Full reversal failed",
        )

        projection = isolated.project(
            original["accounting_basis_hash"],
            3,
        )

        expect_fields(
            projection,
            fixture["reversal_test"]["expected_projection"],
            fixture["reversal_test"][
                "expected_projection"
            ].keys(),
        )

    # --------------------------------------------------------
    # Duplicate prevention core integration tests
    # --------------------------------------------------------

    def test_duplicate_event(self):

        fixture = load_json(
            "examples/duplicate-event.json"
        )

        context = fixture["ledger_context"]

        ledger, original = self.new_ledger(
            context["ledger_id"],
            context["accounting_scope_id"],
        )

        expect(
            ledger.register_observation(self.basic)
            == "idempotent_replay",
            "Observation replay failed",
        )

        conflicting = deep_merge(
            self.basic,
            {"metrics": {
                "input_tokens": {"value": 1100}
            }},
        )

        expect_rejected(
            ledger.register_observation,
            conflicting,
        )

        expect(
            ledger.register_receipt(self.receipt)
            == "idempotent_replay",
            "Receipt replay failed",
        )

        conflicting_receipt = deep_merge(
            self.receipt,
            {"created_at": "2026-12-03T00:05:00Z"},
        )

        conflicting_receipt["receipt_hash"] = (
            hash_without_field(
                conflicting_receipt,
                "receipt_hash",
            )
        )

        expect_rejected(
            ledger.register_receipt,
            conflicting_receipt,
        )

        expect(
            ledger.admit(original)
            == "idempotent_replay",
            "Ledger replay failed",
        )

        duplicate = deep_merge(
            original,
            {
                "ledger_event_id": "ledger-duplicate-002",
                "sequence": 2,
            },
        )

        duplicate["ledger_event_hash"] = (
            hash_without_field(
                duplicate,
                "ledger_event_hash",
            )
        )

        error = expect_rejected(
            ledger.admit,
            duplicate,
        )

        expect(
            error.code == "RPL-E016",
            "Incorrect duplicate rejection",
        )

        expect(
            ledger.head() == 1,
            "Rejected duplicate advanced sequence",
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        expect_fields(
            projection,
            fixture["baseline_projection"],
            fixture["baseline_projection"].keys(),
        )

        # Independent resource admission control.

        ledger.register_observation(self.agent)

        profile = self.default_profile()

        receipt = generate_receipt(
            self.agent,
            profile,
            "receipt-independent-012",
            "2026-12-03T00:05:13Z",
        )

        ledger.register_receipt(receipt)

        audit = ledger.verify(
            receipt["receipt_id"],
            "audit-independent-012",
        )

        candidate = create_consumption(
            ledger.ledger_id,
            "ledger-independent-012",
            2,
            "2026-12-03T00:05:15Z",
            original["accounting_basis"],
            self.agent,
            receipt,
            audit,
        )

        error = expect_rejected(
            ledger.admit,
            candidate,
        )

        expect(
            error.code == "RPL-E018",
            "Unknown independence was not held",
        )

        ledger.set_boundary_evidence(
            self.basic,
            self.agent,
            original["accounting_basis_hash"],
            "disjoint",
        )

        expect(
            ledger.admit(candidate) == "admitted",
            "Independent consumption admission failed",
        )

        projection = ledger.project(
            original["accounting_basis_hash"]
        )

        expect(
            projection["effective_consumption"]
            == "4950.000000",
            "Independent consumption total mismatch",
        )

    # --------------------------------------------------------
    # Tampered receipt cases
    # --------------------------------------------------------

    def test_tampered_receipt(self):

        fixture = load_json(
            "examples/tampered-receipt.json"
        )

        self.test_calculation_receipt()

        for case in fixture["cases"]:

            observation = deep_merge(
                self.basic,
                case.get("observation_overrides", {}),
            )

            profile = self.default_profile()

            if "resolved_profile_override" in case:

                selector = case[
                    "resolved_profile_override"
                ]

                profile = self.registry.resolve(
                    selector["profile_id"],
                    selector["profile_version"],
                )

            profile = deep_merge(
                profile,
                case.get("profile_overrides", {}),
            )

            receipt = deep_merge(
                self.receipt,
                case.get("receipt_overrides", {}),
            )

            rehash = case.get("rehash", [])

            if "observation_hash" in rehash:

                receipt["observation_hash"] = (
                    sha256_hash(observation)
                )

            if "profile_hash" in rehash:

                receipt["profile_hash"] = (
                    sha256_hash(profile)
                )

            if "input_snapshot_hash" in rehash:

                receipt["input_snapshot_hash"] = (
                    sha256_hash(receipt["input_snapshot"])
                )

            if "receipt_hash" in rehash:

                receipt["receipt_hash"] = (
                    hash_without_field(
                        receipt,
                        "receipt_hash",
                    )
                )

            resolution = case.get(
                "resolution_context",
                {},
            )

            if not resolution.get(
                "observation_available",
                True,
            ):
                observation = None

            if not resolution.get(
                "profile_available",
                True,
            ):
                profile = None

            result = audit_receipt(
                receipt,
                observation,
                profile,
            )

            expected = case["expected"]

            expect(
                result["outcome"]
                == expected["audit_outcome"],

                f"{case['case_id']}: "
                f"Unexpected audit outcome",
            )

            for name in expected.get(
                "required_failed_checks",
                [],
            ):

                expect(
                    result["checks"][name] == "fail",
                    f"{case['case_id']}: "
                    f"Expected failed check {name}",
                )

            for name in expected.get(
                "required_passed_checks",
                [],
            ):

                expect(
                    result["checks"][name] == "pass",
                    f"{case['case_id']}: "
                    f"Expected passed check {name}",
                )

            error_codes = {
                error["code"]
                for error in result["errors"]
            }

            for code in expected.get(
                "required_error_codes",
                [],
            ):

                expect(
                    code in error_codes,
                    f"{case['case_id']}: "
                    f"Missing error code {code}",
                )

            if "acceptable_error_codes" in expected:

                matches = error_codes.intersection(
                    expected["acceptable_error_codes"]
                )

                expect(
                    len(matches) >= expected.get(
                        "minimum_matching_error_codes",
                        1,
                    ),
                    f"{case['case_id']}: "
                    "No acceptable diagnostic",
                )

            print(
                f"       {case['case_id']}: "
                f"{result['outcome']}"
            )

    # --------------------------------------------------------
    # Invalid observations and raw JSON cases
    # --------------------------------------------------------

    def test_invalid_event(self):

        fixture = load_json(
            "examples/invalid-event.json"
        )

        for case in fixture["cases"]:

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

            before = copy.deepcopy(records)

            expect_rejected(
                validate_observation,
                candidate,
                records,
                case.get("trusted_test_context"),
            )

            expect(
                canonical_equal(records, before),
                "Invalid observation modified records",
            )

            print(
                f"       {case['case_id']}: rejected"
            )

        for case in fixture["raw_json_cases"]:

            error = expect_rejected(
                strict_loads,
                case["raw_json"],
            )

            expect(
                error.layer == "json_parser",
                "Invalid raw JSON was not rejected by parser",
            )

            print(
                f"       {case['case_id']}: rejected"
            )

        for case in fixture["positive_controls"]:

            candidate = materialize_observation(case)

            validate_observation(candidate)

            expected = case["expected"]

            profile = self.registry.resolve(
                expected["profile_id"],
                expected["profile_version"],
            )

            result = calculate(
                candidate,
                profile,
            )

            expect(
                result["status"]
                == expected["calculation_status"]

                and result["result"]
                == expected["result"],

                f"{case['case_id']}: "
                "Positive control mismatch",
            )

            if "reason" in expected:

                expect(
                    result["reason"]
                    == expected["reason"],
                    "Unavailable reason mismatch",
                )

            if "estimated_fields" in expected:

                expect(
                    result["measurement_completeness"][
                        "estimated_fields"
                    ] == expected["estimated_fields"],
                    "Estimated field classification mismatch",
                )

            if "known_count" in expected:

                expect(
                    result["measurement_completeness"][
                        "known_count"
                    ] == expected["known_count"],
                    "Known input count mismatch",
                )

            print(
                f"       {case['case_id']}: accepted"
            )

    # --------------------------------------------------------
    # Safe division-by-zero control
    # --------------------------------------------------------

    def test_division_by_zero(self):

        event = deep_merge(
            self.agent,
            {"metrics": {
                "tool_calls": {"value": 0}
            }},
        )

        profile = self.registry.default("RP-I")

        # Isolated arithmetic test.
        # Do not register this mutated historical profile.

        expression = {
            "op": "divide",
            "args": [
                {"constant": "1"},
                {"field": "tool_calls"},
            ],
        }

        snapshot = normalize(event, profile)

        with localcontext(decimal_context()):

            try:

                evaluate_expression(
                    expression,
                    snapshot["inputs"],
                    profile["coefficients"],
                )

            except DivisionByZero:

                return

        raise AssertionError(
            "Division by zero was not detected"
        )

    # --------------------------------------------------------
    # Execute reference test groups
    # --------------------------------------------------------

    def run(self):

        groups = [
            (
                "RP-CANON-001",
                self.test_canonicalization,
            ),
            (
                "basic-event.json",
                self.test_basic,
            ),
            (
                "agent-event.json",
                self.test_agent,
            ),
            (
                "unknown-resource.json",
                self.test_unknown,
            ),
            (
                "failed-event.json",
                self.test_failed,
            ),
            (
                "calculation-receipt.json",
                self.test_calculation_receipt,
            ),
            (
                "formula-version-change.json",
                self.test_version_change,
            ),
            (
                "ledger-adjustment.json",
                self.test_ledger_adjustment,
            ),
            (
                "duplicate-event.json",
                self.test_duplicate_event,
            ),
            (
                "tampered-receipt.json",
                self.test_tampered_receipt,
            ),
            (
                "invalid-event.json",
                self.test_invalid_event,
            ),
            (
                "division-by-zero control",
                self.test_division_by_zero,
            ),
        ]

        for name, function in groups:

            self.run_test(name, function)

        print()
        print("=" * 64)
        print("RRAP v0.1 Reference Validation")
        print("=" * 64)

        print(f"Passed groups : {self.passed}")
        print(f"Failed groups : {self.failed_tests}")

        print()
        print("Coverage boundaries:")
        print("- Core integration checks only")
        print("- Not every fixture assertion is executed")
        print("- No production concurrency validation")
        print("- No PostgreSQL execution validation")
        print("- No source authenticity verification")
        print("- No production authorization validation")

        if self.failed_tests:

            print()
            print("RESULT: FAILED")

            return 1

        print()
        print("RESULT: CORE REFERENCE CHECKS PASSED")

        return 0


# ============================================================
# 18. Main Entry Point
# ============================================================

def main():

    print("=" * 64)
    print("Reasoning Resource Accounting Protocol")
    print("RRAP v0.1 Reference Validator")
    print("=" * 64)
    print()

    try:

        for schema_type in SCHEMA_FILES:

            get_schema_validator(schema_type)

            print(
                f"[SCHEMA] Loaded {schema_type}"
            )

        suite = ReferenceSuite()

        return suite.run()

    except Exception as error:

        print(
            f"[FATAL] {type(error).__name__}: {error}",
            file=sys.stderr,
        )

        return 1


if __name__ == "__main__":
    sys.exit(main())
