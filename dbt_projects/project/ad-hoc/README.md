# Python Data Engineering with 1212.mn

This project is a complete 60-minute intermediate practice course that turns one real Mongolia National Statistics Office 1212.mn dataset into a small Python data engineering pipeline.

The course preserves the seven-section structure from `Python_in_Data_Engineering_v3.pptx`:

1. Data Ingestion & Extraction with `requests`
2. ETL / ELT Pipelines with `pandas`
3. CDC & Streaming Ingestion with `kafka-python`
4. Infrastructure & Automation with `asyncio`
5. Configuration & Secrets Management with `python-dotenv`
6. Monitoring & Alerting with `prometheus-client`
7. Pipeline Observability & Lineage Tracing with `opentelemetry-sdk`

## Source Data

The default source is the official 1212 API:

- Open data page: https://www.1212.mn/mn/data-base/open-data
- Data API documentation: https://opendata.1212.mn/en/doc/Api/POST-api-Data
- Metadata API documentation: https://opendata.1212.mn/en/doc/Api/GET-api-Itms-id

The practice dataset uses the documented table `DT_NSO_2600_004V1` with periods `201701`, `201702`, `201703`, status codes `1`, `2`, and `CODE1=101`.

Expected historical values from the official API documentation:

| Period | Status code | Value |
| --- | ---: | ---: |
| 201701 | 1 | 3577 |
| 201701 | 2 | 1599 |
| 201702 | 1 | 3746 |
| 201702 | 2 | 1633 |
| 201703 | 1 | 3802 |
| 201703 | 2 | 1686 |

Monthly totals are `201701=5176`, `201702=5379`, and `201703=5488`.

## Project Structure

```text
.
├── Python_in_Data_Engineering_v3.pptx
├── README.md
├── requirements.txt
├── .env.example
├── src
│   ├── __init__.py
│   └── nso_pipeline.py
├── tests
│   └── test_pipeline.py
├── python_data_engineering_1212_practice.ipynb
└── python_data_engineering_1212_course.html
```

## Setup in VS Code

Open this folder in VS Code, then create and activate a virtual environment:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Install dependencies:

```powershell
python -m pip install -r requirements.txt
```

Select the `.venv` Python interpreter as the Jupyter kernel, then open `python_data_engineering_1212_practice.ipynb` and run all cells.

## Configuration

Copy `.env.example` to `.env` only when you need local overrides:

```powershell
Copy-Item .env.example .env
```

Key settings:

- `NSO_API_BASE_URL`: default `https://opendata.1212.mn`
- `NSO_TABLE_ID`: default `DT_NSO_2600_004V1`
- `NSO_REQUEST_TIMEOUT`: request timeout in seconds
- `NSO_EXPECTED_ROW_COUNT`: expected API rows, default `6`
- `ALLOW_CACHED_FALLBACK`: default `false`

Do not put secrets in notebooks or logs. `NSO_API_TOKEN` is supported for future authenticated APIs, but the course never prints it.

## Live API and Fallback Behavior

The reusable code attempts the live 1212 API first. If live access fails and `ALLOW_CACHED_FALLBACK=false`, it raises a clear error with connectivity checks.

For a temporary classroom outage only, set:

```powershell
$env:ALLOW_CACHED_FALLBACK='true'
```

The cached fixture is intentionally small and is labeled as `cached_official_documentation`. It uses the historical values shown in the official POST API documentation example, not invented data.

## Run Tests

Normal unit tests mock network requests and are deterministic:

```powershell
pytest -q
```

Optional live integration test:

```powershell
pytest -q -m integration
```

## Execute Notebook from the Terminal

With live internet:

```powershell
jupyter nbconvert --to notebook --execute python_data_engineering_1212_practice.ipynb --output executed_practice.ipynb --ExecutePreprocessor.timeout=180
```

During a temporary outage:

```powershell
$env:ALLOW_CACHED_FALLBACK='true'
jupyter nbconvert --to notebook --execute python_data_engineering_1212_practice.ipynb --output executed_practice.ipynb --ExecutePreprocessor.timeout=180
```

## How the Seven Sections Connect

The pipeline starts with one `requests` POST to the 1212 Data endpoint. The raw rows are normalized in `pandas`, then converted into Kafka-compatible CDC events. `asyncio.to_thread` shows how to fetch data and metadata concurrently. `python-dotenv` externalizes runtime settings. `prometheus-client` records in-memory metrics for the same DataFrame. `opentelemetry-sdk` traces extraction, transformation, and validation spans for the same pipeline run.

Every section includes executable equality checks so learners prove that each step preserved or intentionally reshaped the data.

## Troubleshooting

Connection or DNS errors: confirm internet access and that `opendata.1212.mn` resolves from your network.

SSL errors: update local certificates or try from a trusted network. Avoid disabling certificate verification in course code.

Timeouts: increase `NSO_REQUEST_TIMEOUT` in `.env`, then rerun the notebook.

API schema issues: inspect `fetch_table_metadata()` and compare the response to the expected fields in `validate_api_rows()` and `normalize_records()`.

Unexpected row counts: confirm the table ID, periods, status codes, and `CODE1` match the documented payload.
