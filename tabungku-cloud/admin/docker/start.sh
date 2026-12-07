#!/bin/sh
set -e

if [ ! -f vendor/autoload.php ]; then
  composer install --no-interaction --prefer-dist
fi
[ -f .env ] || touch .env
mkdir -p storage/framework/cache storage/framework/sessions \
         storage/framework/views storage/logs bootstrap/cache

echo "Menunggu tabel milik FastAPI (Alembic)..."
until php artisan db:table kategori >/dev/null 2>&1; do sleep 2; done

# Migrasi Laravel hanya untuk tabel miliknya sendiri (admins, sessions,
# cache, jobs). Tabel domain tetap dimiliki Alembic.
php artisan migrate --force
php artisan db:seed --force
php artisan filament:upgrade

if [ "$APP_ENV" = "production" ]; then
  # Cache konfigurasi, rute, view, dan komponen Filament agar lebih cepat.
  php artisan optimize
  php artisan filament:optimize
fi

exec frankenphp php-server --root public/ --listen :8080
