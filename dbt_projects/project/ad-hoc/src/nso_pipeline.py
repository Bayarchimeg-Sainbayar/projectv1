"""Reusable mini-pipeline helpers for Mongolia NSO 1212.mn exercises.

Live 1212 API usage is the default. Cached fallback is explicitly opt-in with
ALLOW_CACHED_FALLBACK=true and uses only values shown in the official POST API
documentation example for table DT_NSO_2600_004V1.
"""
from __future__ import annotations

import asyncio
import json
import os
import time
import uuid
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Callable, Iterable, Mapping, Sequence

import pandas as pd
import requests
from dotenv import dotenv_values
from prometheus_client import CollectorRegistry, Counter, Gauge, Histogram, generate_latest

DEFAULT_API_BASE_URL = "https://opendata.1212.mn"
DEFAULT_TABLE_ID = "DT_NSO_2600_004V1"
DEFAULT_PERIODS = ("201701", "201702", "201703")
DEFAULT_STATUS_CODES = ("1", "2")
DEFAULT_CODE1 = ("101",)
DEFAULT_TIMEOUT_SECONDS = 30.0
EXPECTED_ROW_COUNT = 6
EXPECTED_VALUES: dict[tuple[str, str], int] = {
    ("201701", "1"): 3577,
    ("201701", "2"): 1599,
    ("201702", "1"): 3746,
    ("201702", "2"): 1633,
    ("201703", "1"): 3802,
    ("201703", "2"): 1686,
}
EXPECTED_MONTHLY_TOTALS = {"201701": 5176, "201702": 5379, "201703": 5488}
EXPECTED_TOTAL = sum(EXPECTED_VALUES.values())

CACHED_API_RESPONSE: dict[str, Any] = {
    "DataList": [
        {
            "Indicator_RN": DEFAULT_TABLE_ID,
            "Period": "201703",
            "CODE": "1",
            "SCR_ENG": "Active",
            "CODE1": "101",
            "SCR_ENG1": "Agriculture, foresty, hunting and fishery",
            "CODE2": None,
            "SCR_ENG2": None,
            "DTVAL_CO": "3802",
        },
        {
            "Indicator_RN": DEFAULT_TABLE_ID,
            "Period": "201703",
            "CODE": "2",
            "SCR_ENG": "have not started activities",
            "CODE1": "101",
            "SCR_ENG1": "Agriculture, foresty, hunting and fishery",
            "CODE2": None,
            "SCR_ENG2": None,
            "DTVAL_CO": "1686",
        },
        {
            "Indicator_RN": DEFAULT_TABLE_ID,
            "Period": "201702",
            "CODE": "1",
            "SCR_ENG": "Active",
            "CODE1": "101",
            "SCR_ENG1": "Agriculture, foresty, hunting and fishery",
            "CODE2": None,
            "SCR_ENG2": None,
            "DTVAL_CO": "3746",
        },
        {
            "Indicator_RN": DEFAULT_TABLE_ID,
            "Period": "201702",
            "CODE": "2",
            "SCR_ENG": "have not started activities",
            "CODE1": "101",
            "SCR_ENG1": "Agriculture, foresty, hunting and fishery",
            "CODE2": None,
            "SCR_ENG2": None,
            "DTVAL_CO": "1633",
        },
        {
            "Indicator_RN": DEFAULT_TABLE_ID,
            "Period": "201701",
            "CODE": "1",
            "SCR_ENG": "Active",
            "CODE1": "101",
            "SCR_ENG1": "Agriculture, foresty, hunting and fishery",
            "CODE2": None,
            "SCR_ENG2": None,
            "DTVAL_CO": "3577",
        },
        {
            "Indicator_RN": DEFAULT_TABLE_ID,
            "Period": "201701",
            "CODE": "2",
            "SCR_ENG": "have not started activities",
            "CODE1": "101",
            "SCR_ENG1": "Agriculture, foresty, hunting and fishery",
            "CODE2": None,
            "SCR_ENG2": None,
            "DTVAL_CO": "1599",
        },
    ],
    "Response": "success",
    "_source_mode": "cached_official_documentation",
}
CACHED_TABLE_METADATA = {
    "tbl_id": DEFAULT_TABLE_ID,
    "unit_id": "documented-example",
    "unit_eng_nm": "official 1212 API documentation example",
    "obj": [],
    "_source_mode": "cached_official_documentation",
}


class PipelineDataError(RuntimeError):
    """Raised when live or cached 1212 data cannot be used safely."""


class DuplicateBusinessKeyError(ValueError):
    """Raised when normalized statistical rows are not unique by business key."""


@dataclass(frozen=True)
class PipelineConfig:
    """Runtime settings for the 1212 pipeline exercises."""

    api_base_url: str = DEFAULT_API_BASE_URL
    table_id: str = DEFAULT_TABLE_ID
    request_timeout: float = DEFAULT_TIMEOUT_SECONDS
    expected_row_count: int = EXPECTED_ROW_COUNT
    allow_cached_fallback: bool = False
    api_token: str | None = None

    @property
    def data_url(self) -> str:
        return f"{self.api_base_url.rstrip('/')}/api/Data?type=json"

    @property
    def metadata_url(self) -> str:
        return f"{self.api_base_url.rstrip('/')}/api/Itms/{self.table_id}?type=json"

    def payload(
        self,
        periods: Sequence[str] = DEFAULT_PERIODS,
        status_codes: Sequence[str] = DEFAULT_STATUS_CODES,
        code1: Sequence[str] = DEFAULT_CODE1,
    ) -> dict[str, Any]:
        return {
            "tbl_id": self.table_id,
            "Period": list(periods),
            "CODE": list(status_codes),
            "CODE1": list(code1),
        }


def _parse_bool(value: str | bool | None, *, default: bool = False) -> bool:
    if value is None:
        return default
    if isinstance(value, bool):
        return value
    normalized = value.strip().lower()
    if normalized in {"1", "true", "yes", "y", "on"}:
        return True
    if normalized in {"0", "false", "no", "n", "off"}:
        return False
    raise ValueError(f"Cannot parse boolean setting from {value!r}")


def load_config(env_file: str | Path | None = None, environ: Mapping[str, str] | None = None) -> PipelineConfig:
    """Load runtime configuration from .env and environment variables."""

    values: dict[str, str] = {}
    if env_file is not None and Path(env_file).exists():
        values.update({k: v for k, v in dotenv_values(env_file).items() if v is not None})
    values.update(dict(environ or os.environ))
    config = PipelineConfig(
        api_base_url=(values.get("NSO_API_BASE_URL") or values.get("API_BASE_URL") or DEFAULT_API_BASE_URL).rstrip("/"),
        table_id=values.get("NSO_TABLE_ID") or values.get("TABLE_ID") or DEFAULT_TABLE_ID,
        request_timeout=float(values.get("NSO_REQUEST_TIMEOUT") or values.get("REQUEST_TIMEOUT") or DEFAULT_TIMEOUT_SECONDS),
        expected_row_count=int(values.get("NSO_EXPECTED_ROW_COUNT") or values.get("EXPECTED_ROW_COUNT") or EXPECTED_ROW_COUNT),
        allow_cached_fallback=_parse_bool(values.get("ALLOW_CACHED_FALLBACK", "false")),
        api_token=values.get("NSO_API_TOKEN") or values.get("API_TOKEN"),
    )
    missing = [name for name in ("api_base_url", "table_id") if not getattr(config, name)]
    if missing:
        raise ValueError(f"Missing required configuration values: {', '.join(missing)}")
    return config


def _headers(config: PipelineConfig) -> dict[str, str]:
    headers = {"Content-Type": "application/json"}
    if config.api_token:
        headers["Authorization"] = f"Bearer {config.api_token}"
    return headers


def fetch_1212_data(
    config: PipelineConfig | None = None,
    *,
    session: Any | None = None,
    payload: Mapping[str, Any] | None = None,
) -> dict[str, Any]:
    """Fetch statistical rows from the official 1212 Data API."""

    config = config or load_config()
    client = session or requests.Session()
    try:
        response = client.post(
            config.data_url,
            json=dict(payload or config.payload()),
            headers=_headers(config),
            timeout=config.request_timeout,
        )
        response.raise_for_status()
        data = response.json()
        if not isinstance(data, dict):
            raise PipelineDataError("1212 API returned a non-object JSON response")
        return data
    except (requests.RequestException, ValueError, PipelineDataError) as exc:
        if config.allow_cached_fallback:
            cached = json.loads(json.dumps(CACHED_API_RESPONSE))
            cached["_fallback_reason"] = str(exc)
            return cached
        raise PipelineDataError(
            "Live 1212 API request failed. Check DNS, internet connectivity, SSL certificates, "
            "the API URL, and request timeout. To use the official documentation fixture during "
            "a temporary classroom outage, set ALLOW_CACHED_FALLBACK=true."
        ) from exc


def fetch_table_metadata(config: PipelineConfig | None = None, *, session: Any | None = None) -> dict[str, Any]:
    """Fetch table metadata and classifications from the official 1212 Itms API."""

    config = config or load_config()
    client = session or requests.Session()
    try:
        response = client.get(config.metadata_url, headers=_headers(config), timeout=config.request_timeout)
        response.raise_for_status()
        metadata = response.json()
        if not isinstance(metadata, dict):
            raise PipelineDataError("1212 metadata API returned a non-object JSON response")
        return metadata
    except (requests.RequestException, ValueError, PipelineDataError) as exc:
        if config.allow_cached_fallback:
            cached = json.loads(json.dumps(CACHED_TABLE_METADATA))
            cached["_fallback_reason"] = str(exc)
            return cached
        raise PipelineDataError(
            "Live 1212 metadata request failed. Check connectivity and table ID. "
            "Set ALLOW_CACHED_FALLBACK=true only for temporary classroom outages."
        ) from exc


def validate_api_rows(
    api_response: Mapping[str, Any],
    *,
    expected_row_count: int = EXPECTED_ROW_COUNT,
    expected_periods: Iterable[str] = DEFAULT_PERIODS,
    expected_status_codes: Iterable[str] = DEFAULT_STATUS_CODES,
    expected_values: Mapping[tuple[str, str], int] = EXPECTED_VALUES,
) -> list[dict[str, Any]]:
    """Validate response success, row count, keys, and documented values."""

    if api_response.get("Response") != "success":
        raise AssertionError(f"API response did not report success: {api_response.get('Response')!r}")
    rows = api_response.get("DataList")
    if not isinstance(rows, list):
        raise AssertionError("API response DataList is missing or is not a list")
    if len(rows) != expected_row_count:
        raise AssertionError(f"Expected {expected_row_count} rows, got {len(rows)}")
    periods = {str(row.get("Period")) for row in rows}
    status_codes = {str(row.get("CODE")) for row in rows}
    if periods != set(expected_periods):
        raise AssertionError(f"Expected periods {set(expected_periods)}, got {periods}")
    if status_codes != set(expected_status_codes):
        raise AssertionError(f"Expected status codes {set(expected_status_codes)}, got {status_codes}")
    observed = {(str(row.get("Period")), str(row.get("CODE"))): int(row.get("DTVAL_CO")) for row in rows}
    for key, expected in expected_values.items():
        if observed.get(key) != expected:
            raise AssertionError(f"Expected {key} value {expected}, got {observed.get(key)}")
    return [dict(row) for row in rows]


def normalize_records(records: Sequence[Mapping[str, Any]] | Mapping[str, Any]) -> pd.DataFrame:
    """Normalize 1212 API rows into a typed DataFrame."""

    rows = records.get("DataList", []) if isinstance(records, Mapping) else records
    source = pd.DataFrame(list(rows))
    if source.empty:
        return pd.DataFrame(
            columns=[
                "indicator_id",
                "period",
                "status_code",
                "status_name_en",
                "classification_code",
                "classification_name_en",
                "value",
            ]
        )
    normalized = pd.DataFrame(
        {
            "indicator_id": source["Indicator_RN"].astype("string"),
            "period": source["Period"].astype("string"),
            "status_code": source["CODE"].astype("string"),
            "status_name_en": source.get("SCR_ENG", pd.Series([None] * len(source))).astype("string"),
            "classification_code": source["CODE1"].astype("string"),
            "classification_name_en": source.get("SCR_ENG1", pd.Series([None] * len(source))).astype("string"),
            "value": pd.to_numeric(source["DTVAL_CO"], errors="raise").astype("int64"),
        }
    ).sort_values(["period", "status_code"]).reset_index(drop=True)
    key_cols = ["indicator_id", "period", "status_code", "classification_code"]
    duplicate_mask = normalized.duplicated(key_cols, keep=False)
    if duplicate_mask.any():
        raise DuplicateBusinessKeyError(
            f"Duplicate business keys found: {normalized.loc[duplicate_mask, key_cols].to_dict('records')}"
        )
    return normalized


def calculate_monthly_totals(frame: pd.DataFrame) -> pd.Series:
    """Return monthly totals indexed by 1212 period."""

    return frame.groupby("period", sort=True)["value"].sum().astype("int64")


def validate_dataframe(frame: pd.DataFrame, raw_rows: Sequence[Mapping[str, Any]]) -> None:
    """Run the Pandas equality checks used in Section 2."""

    raw_total = sum(int(row["DTVAL_CO"]) for row in raw_rows)
    if int(frame["value"].sum()) != raw_total:
        raise AssertionError("Transformed total does not equal raw API total")
    if calculate_monthly_totals(frame).to_dict() != EXPECTED_MONTHLY_TOTALS:
        raise AssertionError("Grouped monthly totals differ from expected totals")
    if not pd.api.types.is_integer_dtype(frame["value"]):
        raise AssertionError("value column is not an integer dtype")
    if frame.duplicated(["indicator_id", "period", "status_code", "classification_code"]).any():
        raise AssertionError("Duplicate business keys exist")
    pivot = frame.pivot(index="period", columns="status_code", values="value")
    monthly = calculate_monthly_totals(frame)
    for period, total in monthly.items():
        if int(pivot.loc[period, "1"] + pivot.loc[period, "2"]) != int(total):
            raise AssertionError(f"Active + inactive does not equal total for {period}")


def create_cdc_events(frame: pd.DataFrame, *, table_id: str = DEFAULT_TABLE_ID) -> list[dict[str, Any]]:
    """Create Kafka-compatible CDC events from month-to-month changes."""

    events: list[dict[str, Any]] = []
    previous_by_status: dict[str, dict[str, Any]] = {}
    for period in sorted(frame["period"].unique()):
        for row in frame.loc[frame["period"] == period].sort_values("status_code").to_dict("records"):
            status_code = str(row["status_code"])
            previous = previous_by_status.get(status_code)
            after = {
                "period": str(row["period"]),
                "status_code": status_code,
                "classification_code": str(row["classification_code"]),
                "value": int(row["value"]),
            }
            event = {
                "event_id": f"{table_id}:{period}:{status_code}",
                "table_id": table_id,
                "period": str(period),
                "op": "insert" if previous is None else "update",
                "key": {"CODE1": after["classification_code"], "CODE": status_code},
                "before": previous,
                "after": after,
            }
            events.append(event)
            previous_by_status[status_code] = after
    return events


def replay_cdc_events(events: Sequence[Mapping[str, Any]]) -> pd.DataFrame:
    """Replay CDC events into the latest monthly snapshot."""

    state: dict[tuple[str, str], dict[str, Any]] = {}
    for event in events:
        key = (str(event["key"]["CODE1"]), str(event["key"]["CODE"]))
        if event["op"] == "delete":
            state.pop(key, None)
        elif event["op"] in {"insert", "update"}:
            state[key] = dict(event["after"])
        else:
            raise ValueError(f"Unsupported CDC operation: {event['op']!r}")
    return pd.DataFrame(state.values()).sort_values("status_code").reset_index(drop=True)


def produce_cdc_events(events: Sequence[Mapping[str, Any]], *, bootstrap_servers: str, topic: str) -> int:
    """Send CDC events to Kafka when a broker is available; not called by default."""

    from kafka import KafkaProducer

    producer = KafkaProducer(
        bootstrap_servers=bootstrap_servers,
        key_serializer=lambda value: value.encode("utf-8"),
        value_serializer=lambda value: json.dumps(value).encode("utf-8"),
    )
    for event in events:
        producer.send(topic, key=event["event_id"], value=event)
    producer.flush()
    return len(events)


async def fetch_resources_async(
    config: PipelineConfig | None = None,
    *,
    timeout: float | None = None,
    data_fetcher: Callable[[PipelineConfig], dict[str, Any]] | None = None,
    metadata_fetcher: Callable[[PipelineConfig], dict[str, Any]] | None = None,
) -> tuple[dict[str, Any], dict[str, Any]]:
    """Fetch statistical data and table metadata concurrently with a timeout."""

    config = config or load_config()
    data_fetcher = data_fetcher or fetch_1212_data
    metadata_fetcher = metadata_fetcher or fetch_table_metadata
    limit = timeout if timeout is not None else max(1.0, config.request_timeout + 5.0)

    async def run() -> tuple[dict[str, Any], dict[str, Any]]:
        data_task = asyncio.create_task(asyncio.to_thread(data_fetcher, config))
        metadata_task = asyncio.create_task(asyncio.to_thread(metadata_fetcher, config))
        try:
            return await asyncio.gather(data_task, metadata_task)
        except Exception as exc:
            for task in (data_task, metadata_task):
                if not task.done():
                    task.cancel()
            raise PipelineDataError(f"Async resource fetch failed clearly: {exc}") from exc

    try:
        return await asyncio.wait_for(run(), timeout=limit)
    except asyncio.TimeoutError as exc:
        raise PipelineDataError(f"Async resource fetch exceeded timeout of {limit} seconds") from exc


def build_metrics(
    frame: pd.DataFrame,
    *,
    table_id: str = DEFAULT_TABLE_ID,
    request_count: int = 1,
    latency_seconds: float = 0.0,
    validation_failures: int = 0,
) -> tuple[CollectorRegistry, str]:
    """Build in-memory Prometheus metrics for one pipeline run."""

    registry = CollectorRegistry()
    Counter("nso_api_requests_total", "1212 API request count", ["table_id"], registry=registry).labels(
        table_id=table_id
    ).inc(request_count)
    Histogram("nso_api_latency_seconds", "1212 API request latency", ["table_id"], registry=registry).labels(
        table_id=table_id
    ).observe(latency_seconds)
    Gauge("nso_returned_row_count", "Returned API row count", ["table_id"], registry=registry).labels(
        table_id=table_id
    ).set(len(frame))
    Gauge("nso_total_statistical_value", "Total statistical value", ["table_id"], registry=registry).labels(
        table_id=table_id
    ).set(float(frame["value"].sum()))
    monthly = calculate_monthly_totals(frame)
    latest_period = str(monthly.index.max())
    Gauge("nso_latest_period_total", "Latest period total", ["table_id", "period"], registry=registry).labels(
        table_id=table_id, period=latest_period
    ).set(float(monthly.loc[latest_period]))
    Counter("nso_validation_failures_total", "Validation failures", ["table_id"], registry=registry).labels(
        table_id=table_id
    ).inc(validation_failures)
    return registry, generate_latest(registry).decode("utf-8")


def get_metric_value(registry: CollectorRegistry, metric_name: str, labels: Mapping[str, str] | None = None) -> float:
    """Read a sample value from an in-memory Prometheus registry."""

    labels = labels or {}
    for metric in registry.collect():
        for sample in metric.samples:
            if sample.name == metric_name and all(sample.labels.get(k) == v for k, v in labels.items()):
                return float(sample.value)
    raise KeyError(f"Metric sample not found: {metric_name} {labels}")


def trace_pipeline(
    api_response: Mapping[str, Any],
    config: PipelineConfig | None = None,
    *,
    run_id: str | None = None,
) -> tuple[pd.DataFrame, list[Any]]:
    """Trace extraction, transformation, and validation with an in-memory exporter."""

    from opentelemetry.sdk.trace import TracerProvider
    from opentelemetry.sdk.trace.export import SimpleSpanProcessor
    from opentelemetry.sdk.trace.export.in_memory_span_exporter import InMemorySpanExporter

    config = config or load_config()
    run_id = run_id or str(uuid.uuid4())
    exporter = InMemorySpanExporter()
    provider = TracerProvider()
    provider.add_span_processor(SimpleSpanProcessor(exporter))
    tracer = provider.get_tracer("nso.pipeline")
    with tracer.start_as_current_span("nso_pipeline") as parent:
        parent.set_attribute("run.id", run_id)
        parent.set_attribute("table.id", config.table_id)
        parent.set_attribute("source", "1212.mn official API")
        with tracer.start_as_current_span("extraction") as span:
            raw_rows = validate_api_rows(api_response, expected_row_count=config.expected_row_count)
            span.set_attribute("input.row_count", len(raw_rows))
        with tracer.start_as_current_span("transformation") as span:
            frame = normalize_records(raw_rows)
            span.set_attribute("output.row_count", len(frame))
            span.set_attribute("total.value", int(frame["value"].sum()))
        with tracer.start_as_current_span("validation") as span:
            validate_dataframe(frame, raw_rows)
            monthly = calculate_monthly_totals(frame)
            latest_period = str(monthly.index.max())
            span.set_attribute("latest.period", latest_period)
            span.set_attribute("latest_period.total", int(monthly.loc[latest_period]))
            span.set_attribute("validation.result", "passed")
        parent.set_attribute("input.row_count", len(raw_rows))
        parent.set_attribute("output.row_count", len(frame))
        parent.set_attribute("total.value", int(frame["value"].sum()))
        parent.set_attribute("latest_period.total", int(calculate_monthly_totals(frame).iloc[-1]))
        parent.set_attribute("validation.result", "passed")
    return frame, list(exporter.get_finished_spans())


def run_pipeline(config: PipelineConfig | None = None) -> dict[str, Any]:
    """Run the complete synchronous mini-pipeline once."""

    config = config or load_config()
    start = time.perf_counter()
    response = fetch_1212_data(config)
    latency = time.perf_counter() - start
    raw_rows = validate_api_rows(response, expected_row_count=config.expected_row_count)
    frame = normalize_records(raw_rows)
    validate_dataframe(frame, raw_rows)
    events = create_cdc_events(frame, table_id=config.table_id)
    replayed = replay_cdc_events(events)
    registry, metrics_text = build_metrics(frame, table_id=config.table_id, latency_seconds=latency)
    traced_frame, spans = trace_pipeline(response, config)
    return {
        "response": response,
        "raw_rows": raw_rows,
        "frame": frame,
        "events": events,
        "replayed": replayed,
        "metrics_registry": registry,
        "metrics_text": metrics_text,
        "traced_frame": traced_frame,
        "spans": spans,
        "latency_seconds": latency,
    }
