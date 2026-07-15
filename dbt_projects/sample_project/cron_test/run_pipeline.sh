meltano run postgres-to-clickhouse
dbt build --select models/silver
dbt build --select models/gold