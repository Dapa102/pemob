#!/bin/sh
# Memulihkan database dan foto bukti dari folder backups/.
# Pemakaian: sh scripts/restore.sh WAKTU [berkas-compose]
# Contoh:    sh scripts/restore.sh 20261006-175155 docker-compose.prod.yml
set -e

WAKTU=${1:?Pemakaian: sh scripts/restore.sh WAKTU [berkas-compose]}
COMPOSE="docker compose -f ${2:-docker-compose.yml}"
DB="backups/db-$WAKTU.sql.gz"
FOTO="backups/uploads-$WAKTU.tar.gz"

for berkas in "$DB" "$FOTO"; do
  if [ ! -f "$berkas" ]; then
    echo "Berkas cadangan tidak ditemukan: $berkas" >&2
    exit 1
  fi
done

echo "Restore database dari $DB ..."
gunzip -c "$DB" | $COMPOSE exec -T mysql sh -c \
  'exec mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"'

echo "Restore foto dari $FOTO ..."
$COMPOSE exec -T api sh -c \
  'rm -rf /data/uploads/* && tar -C /data -xzf -' < "$FOTO"

echo "Restore selesai. Muat ulang dashboard dan aplikasi."
