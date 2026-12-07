FROM dunglas/frankenphp:1-php8.4

RUN install-php-extensions pdo_mysql intl zip opcache
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1

WORKDIR /app

# Produksi: COMPOSER_NO_DEV=1 agar phpunit dan paket pengujian lain tidak
# ikut terpasang di image.
ARG COMPOSER_NO_DEV=0

# Dependensi dipasang lebih dulu agar layer ini di-cache.
COPY composer.json composer.lock ./
RUN if [ "$COMPOSER_NO_DEV" = "1" ]; then \
        composer install --no-dev --no-interaction --prefer-dist --no-scripts --no-autoloader; \
    else \
        composer install --no-interaction --prefer-dist --no-scripts --no-autoloader; \
    fi

COPY . .
RUN composer dump-autoload --optimize

EXPOSE 8080
CMD ["sh", "docker/start.sh"]
