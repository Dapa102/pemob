#!/bin/sh
# Membuat cadangan database dan foto bukti ke folder backups/.
# Pemakaian: sh scripts/backup.sh [berkas-compose]
set -e

COMPOSE="docker compose -f ${1:-docker-compose.yml}"
WAKTU=$(date +%Y%m%d-%H%M%S)
mkdir -p backups

echo "Mencadangkan database ke backups/db-$WAKTU.sql.gz ..."
# --single-transaction: salinan konsisten tanpa mengunci tabel InnoDB.
$COMPOSE exec -T mysql sh -c 'exec mysqldump --single-transaction \
    --no-tablespaces -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"' \
  | gzip > "backups/db-$WAKTU.sql.gz"

echo "Mencadangkan foto ke backups/uploads-$WAKTU.tar.gz ..."
$COMPOSE exec -T api tar -C /data -czf - uploads \
  > "backups/uploads-$WAKTU.tar.gz"

echo "Selesai:"
ls -lh "backups/db-$WAKTU.sql.gz" "backups/uploads-$WAKTU.tar.gz"
