FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --prefer-dist --no-interaction --no-progress --no-scripts

FROM php:8.4-fpm-alpine
WORKDIR /var/www/html

RUN apk add --no-cache git libzip-dev oniguruma-dev libpq-dev bash autoconf g++ make librdkafka-dev \
    && docker-php-ext-install pdo pdo_pgsql zip

RUN pecl install redis rdkafka mongodb \
    && docker-php-ext-enable redis rdkafka mongodb

COPY . /var/www/html
COPY --from=vendor /app/vendor /var/www/html/vendor

RUN addgroup -g 1000 laravel && adduser -G laravel -u 1000 -D laravel \
    && chown -R laravel:laravel /var/www/html/storage /var/www/html/bootstrap/cache

USER laravel

