# Earthquake Analytics Pipeline — Makefile
# Set GCP_PROJECT_ID and GCS_BUCKET before running

# ── Infrastructure ──────────────────────────────────────────────────────────

tf-init:
	cd terraform && terraform init

tf-plan:
	cd terraform && terraform plan -var="project_id=$(GCP_PROJECT_ID)"

tf-apply:
	cd terraform && terraform apply -var="project_id=$(GCP_PROJECT_ID)" -auto-approve

tf-destroy:
	cd terraform && terraform destroy -var="project_id=$(GCP_PROJECT_ID)" -auto-approve

# ── Ingestion ────────────────────────────────────────────────────────────────

install:
	cd ingestion && uv sync

# Backfill from 2015-01 to today
backfill:
	cd ingestion && GCS_BUCKET=$(GCS_BUCKET) uv run python fetch_earthquakes.py \
		--year 2015 --month 1 --backfill

# Fetch a specific month: make fetch YEAR=2024 MONTH=3
fetch:
	cd ingestion && GCS_BUCKET=$(GCS_BUCKET) uv run python fetch_earthquakes.py \
		--year $(YEAR) --month $(MONTH)

# ── Kestra ───────────────────────────────────────────────────────────────────

kestra-up:
	cd kestra && docker compose up -d

kestra-down:
	cd kestra && docker compose down

# ── BigQuery ─────────────────────────────────────────────────────────────────

bq-setup:
	@echo "Run bigquery/setup.sql in BigQuery console after replacing project/bucket placeholders"
	@echo "Project: $(GCP_PROJECT_ID)  Bucket: earthquake-analytics-$(GCP_PROJECT_ID)"

# ── dbt ──────────────────────────────────────────────────────────────────────

dbt-install:
	pip install dbt-bigquery

dbt-debug:
	cd dbt && dbt debug

dbt-run:
	cd dbt && dbt run

dbt-test:
	cd dbt && dbt test

dbt-docs:
	cd dbt && dbt docs generate && dbt docs serve

# ── All ───────────────────────────────────────────────────────────────────────

setup: tf-apply install backfill dbt-run
	@echo "Pipeline complete! Connect Looker Studio to BigQuery dataset 'earthquakes'."
