#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; . ./.env; set +a
duckdb <<SQL
INSTALL httpfs; LOAD httpfs;
CREATE SECRET (TYPE s3, KEY_ID '$MINIO_APP_USER', SECRET '$MINIO_APP_PASSWORD',
  ENDPOINT '127.0.0.1:9000', URL_STYLE 'path', USE_SSL false, REGION 'us-east-1');
CREATE VIEW clinsense AS SELECT * FROM read_json_auto(
  's3://clinsense-raw/year=*/month=*/day=*/hour=*/*.json', hive_partitioning=true);
SELECT patient_id, AVG(bpm) FROM clinsense GROUP BY patient_id ORDER BY patient_id;
SQL
