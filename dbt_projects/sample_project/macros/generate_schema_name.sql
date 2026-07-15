{#
    Medallion schema routing.

    By default dbt builds every model into the *target* schema and, when a model
    sets a custom schema, it concatenates them (e.g. "silver_gold"). For a
    medallion project we want each layer to land in its own database verbatim:
    silver models -> `silver`, gold models -> `gold`, regardless of the active
    target. Models without an explicit +schema fall back to the target schema.
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
