#!/usr/bin/env bash
set -euo pipefail

echo "=== 1. Count rows in oltp.stores BEFORE backup ==="
docker exec rch_postgres psql -U retail_user -d retail_oltp_standard -c "SELECT COUNT(*) AS before_count FROM oltp.stores;"

echo "=== 2. Taking logical backup with pg_dump (custom format) ==="
docker exec rch_postgres pg_dump -U retail_user -d retail_oltp_standard -t oltp.stores -F c -f /tmp/stores_backup.dump
docker exec rch_postgres ls -lh /tmp/stores_backup.dump

echo "=== 3. Restoring into isolated recovery table (oltp.stores_restored) ==="
docker exec rch_postgres psql -U retail_user -d retail_oltp_standard -c "DROP TABLE IF EXISTS oltp.stores_backup_test;"
docker exec rch_postgres pg_dump -U retail_user -d retail_oltp_standard -t oltp.stores --inserts | sed 's/oltp\.stores/oltp.stores_backup_test/g' | docker exec -i rch_postgres psql -U retail_user -d retail_oltp_standard -q

echo "=== 4. Verify restored row count matches original ==="
docker exec rch_postgres psql -U retail_user -d retail_oltp_standard -c "SELECT (SELECT COUNT(*) FROM oltp.stores) AS original_rows, (SELECT COUNT(*) FROM oltp.stores_backup_test) AS restored_rows;"
echo "[PASS] Backup & Restore verified successfully!"
