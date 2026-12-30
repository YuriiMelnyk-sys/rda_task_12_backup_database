#! /bin/bash
set -euo pipefail

: "${DB_USER:?DB_USER is not set}"
: "${DB_PASSWORD:?DB_PASSWORD is not set}"

# Pass the password via the environment to keep it out of the process list
export MYSQL_PWD="$DB_PASSWORD"

# Dump to files first, so a failed dump never reaches the target databases
backup_dir=$(mktemp -d)
trap 'rm -rf "$backup_dir"' EXIT

# Full backup (schema and data): ShopDB -> ShopDBReserve
mysqldump --user="$DB_USER" ShopDB > "$backup_dir/full.sql"
mysql --user="$DB_USER" ShopDBReserve < "$backup_dir/full.sql"

# Data only: ShopDB -> ShopDBDevelopment
# --insert-ignore skips rows copied by previous runs, so the job can run every night
mysqldump --user="$DB_USER" --no-create-info --skip-triggers --insert-ignore ShopDB > "$backup_dir/data.sql"
mysql --user="$DB_USER" ShopDBDevelopment < "$backup_dir/data.sql"

echo "Backup and restore completed"
