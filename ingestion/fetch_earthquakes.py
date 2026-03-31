"""
Fetches USGS earthquake data for a given month and uploads to GCS as parquet.

Usage:
  uv run python fetch_earthquakes.py --year 2024 --month 1
  uv run python fetch_earthquakes.py --year 2015 --month 1 --backfill  # fetches 2015-01 to now

Environment variables:
  GCS_BUCKET   — GCS bucket name (e.g. earthquake-analytics-my-project)
  GOOGLE_APPLICATION_CREDENTIALS — path to service account JSON
"""

import argparse
import io
import os
from datetime import date, timedelta

import pandas as pd
import requests
from google.cloud import storage

USGS_URL = "https://earthquake.usgs.gov/fdsnws/event/1/query"
COLUMNS = [
    "time", "latitude", "longitude", "depth",
    "mag", "magType", "place", "type", "status", "net", "id",
]


def fetch_month(year: int, month: int) -> pd.DataFrame:
    start = date(year, month, 1)
    if month == 12:
        end = date(year + 1, 1, 1)
    else:
        end = date(year, month + 1, 1)

    print(f"Fetching {start} → {end} ...")
    resp = requests.get(USGS_URL, params={
        "format": "csv",
        "starttime": start.isoformat(),
        "endtime": end.isoformat(),
        "minmagnitude": 1.0,
        "orderby": "time-asc",
        "limit": 20000,
    }, timeout=60)
    resp.raise_for_status()

    df = pd.read_csv(io.StringIO(resp.text), usecols=COLUMNS)
    df["time"] = pd.to_datetime(df["time"], utc=True)
    df["year"] = df["time"].dt.year
    df["month"] = df["time"].dt.month
    print(f"  → {len(df):,} events")
    return df


def upload_to_gcs(df: pd.DataFrame, bucket_name: str, year: int, month: int):
    buf = io.BytesIO()
    df.to_parquet(buf, index=False)
    buf.seek(0)

    client = storage.Client()
    blob_path = f"raw/{year}/{month:02d}/earthquakes.parquet"
    blob = client.bucket(bucket_name).blob(blob_path)
    blob.upload_from_file(buf, content_type="application/octet-stream")
    print(f"  Uploaded → gs://{bucket_name}/{blob_path}")


def months_range(start_year: int, start_month: int):
    """Yield (year, month) from start to the previous complete month."""
    today = date.today()
    y, m = start_year, start_month
    while (y, m) < (today.year, today.month):
        yield y, m
        m += 1
        if m > 12:
            m = 1
            y += 1


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--year", type=int, required=True)
    parser.add_argument("--month", type=int, required=True)
    parser.add_argument("--backfill", action="store_true",
                        help="Fetch from --year/--month up to today")
    args = parser.parse_args()

    bucket = os.environ["GCS_BUCKET"]

    if args.backfill:
        for y, m in months_range(args.year, args.month):
            df = fetch_month(y, m)
            if not df.empty:
                upload_to_gcs(df, bucket, y, m)
    else:
        df = fetch_month(args.year, args.month)
        if not df.empty:
            upload_to_gcs(df, bucket, args.year, args.month)


if __name__ == "__main__":
    main()
