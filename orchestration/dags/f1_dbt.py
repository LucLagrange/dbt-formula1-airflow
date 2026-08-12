from __future__ import annotations

import os
from datetime import datetime

from airflow import DAG
from airflow.providers.docker.operators.docker import DockerOperator
from docker.types import Mount

# Host path (real filesystem path on your machine). The Docker engine resolves
# it outside of this container, so an empty value would only surface as an
# opaque "field Source must not be empty" error when a task starts.
HOST_REPO_PATH = os.environ.get("HOST_REPO_PATH", "").strip()
if not HOST_REPO_PATH:
    raise ValueError(
        "HOST_REPO_PATH is empty. Set it to the absolute path of the repository "
        "on the host, in the .env file at the root of the repository."
    )

# Container path (inside dbt containers)
REPO_MOUNT = "/workspace"
DBT_DIR = f"{REPO_MOUNT}/dbt"
DUCKDB_PATH = f"{REPO_MOUNT}/warehouse/duckdb/dev.duckdb"

COMMON = dict(
    image="dbt-formula1:local",
    docker_url="unix://var/run/docker.sock",
    network_mode="bridge",
    auto_remove="success",
    mount_tmp_dir=False,
    mounts=[Mount(source=HOST_REPO_PATH, target=REPO_MOUNT, type="bind")],
)

DBT_ENV = {
    "DBT_PROJECT_DIR": DBT_DIR,
    "DBT_PROFILES_DIR": DBT_DIR,
    "DUCKDB_PATH": DUCKDB_PATH,
    # Unit tests run on static fixtures, so they belong to CI rather than to
    # every scheduled run of the pipeline.
    "DBT_EXCLUDE_RESOURCE_TYPES": "unit_test",
}

with DAG(
    dag_id="f1__docker__dbt_warehouse",
    start_date=datetime(2025, 1, 1),
    schedule=None,
    catchup=False,
    tags=["f1", "dbt", "airflow3", "docker"],
) as dag:
    ingest_raw = DockerOperator(
        task_id="ingest_raw",
        command="python orchestration/scripts/ingest_raw.py",
        working_dir=REPO_MOUNT,
        **COMMON,
    )

    dbt_deps = DockerOperator(
        task_id="dbt_deps",
        command="dbt deps",
        working_dir=DBT_DIR,
        environment=DBT_ENV,
        **COMMON,
    )

    # One task per layer: a failing test in staging stops the run before any
    # mart is rebuilt on top of data we do not trust.
    dbt_build_staging = DockerOperator(
        task_id="dbt_build_staging",
        command="dbt build --select tag:staging",
        working_dir=DBT_DIR,
        environment=DBT_ENV,
        **COMMON,
    )

    dbt_build_intermediate = DockerOperator(
        task_id="dbt_build_intermediate",
        command="dbt build --select tag:intermediate",
        working_dir=DBT_DIR,
        environment=DBT_ENV,
        **COMMON,
    )

    dbt_build_marts = DockerOperator(
        task_id="dbt_build_marts",
        command="dbt build --select tag:marts",
        working_dir=DBT_DIR,
        environment=DBT_ENV,
        **COMMON,
    )

    dbt_docs_generate = DockerOperator(
        task_id="dbt_docs_generate",
        command="dbt docs generate",
        working_dir=DBT_DIR,
        environment=DBT_ENV,
        **COMMON,
    )

    (
        ingest_raw
        >> dbt_deps
        >> dbt_build_staging
        >> dbt_build_intermediate
        >> dbt_build_marts
        >> dbt_docs_generate
    )
