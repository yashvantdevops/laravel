# 🚀 DevOps Freelance Portal (Laravel + Docker)

## Overview

A fullstack **Laravel** application where:

- Companies post freelance DevOps/security/ethical hacking jobs.
- Developers manage their own dashboards, proposals, and freelance projects.
- System integrates **PostgreSQL**, **MongoDB**, **Kafka**, **Redis**, and **Adminer** for DB management.

---

## 🏗️ Architecture

### Core Services

- **Laravel App (PHP-FPM)**: Business logic, APIs, dashboards.
- **Nginx**: Reverse proxy + static asset serving.
- **PostgreSQL**: Primary relational DB for users, jobs, proposals, contracts.
- **MongoDB**: Activity feeds, notifications, audit logs.
- **Redis**: Cache, sessions, queues.
- **Kafka + Zookeeper**: Event streaming (job posted, proposal submitted).
- **Adminer**: Lightweight DB admin UI for PostgreSQL.

---

## 📂 Data Models

### PostgreSQL

- **users**: id, name, email, role [developer/company], skills JSONB, rating.
- **companies**: id, owner_id, name, domain, billing_profile.
- **jobs**: id, company_id, title, description, budget_min/max, currency, contract_type, required_skills JSONB, status.
- **proposals**: id, job_id, developer_id, cover_letter, bid_amount, status.
- **contracts**: id, proposal_id, start_at, end_at, rate, terms, status.
- **payouts**: id, contract_id, amount, currency, status, provider_ref.

### MongoDB

- **activity_logs**: actor_id, verb, object_type, object_id, context, created_at.
- **notifications**: user_id, type, payload JSON, read_at.
- **audit_events**: source, action, before, after, meta, ts.

---

## ⚙️ Environment Variables (`.env`)

```
APP_ENV=local
APP_DEBUG=true
APP_KEY=base64:CHANGE_ME
APP_URL=http://localhost

DB_CONNECTION=pgsql
DB_HOST=postgres
DB_PORT=5432
DB_DATABASE=laravel
DB_USERNAME=laravel
DB_PASSWORD=laravel

MONGO_DB_HOST=mongo
MONGO_DB_PORT=27017
MONGO_DB_DATABASE=portal

REDIS_HOST=redis
REDIS_PORT=6379

QUEUE_CONNECTION=redis

KAFKA_BROKERS=kafka:9092
KAFKA_CLIENT_ID=portal-api
```

---

## 🐳 Docker Compose

```
version: "3.9"

services:
  nginx:
    image: nginx:1.25-alpine
    depends_on: [app]
    ports: ["80:80"]
    volumes:
      - ./docker/nginx/default.conf:/etc/nginx/conf.d/default.conf:ro
      - ./:/var/www/html
    networks: [appnet]

  app:
    build:
      context: .
      dockerfile: docker/app.Dockerfile
    env_file: .env
    volumes:
      - ./:/var/www/html
    depends_on: [postgres, mongo, redis, kafka]
    networks: [appnet]

  worker:
    build:
      context: .
      dockerfile: docker/app.Dockerfile
    command: php artisan queue:work --sleep=1 --tries=3 --timeout=90
    env_file: .env
    volumes:
      - ./:/var/www/html
    depends_on: [redis, kafka, postgres, mongo]
    networks: [appnet]

  scheduler:
    build:
      context: .
      dockerfile: docker/app.Dockerfile
    command: sh -c "while true; do php artisan schedule:run --verbose --no-interaction; sleep 60; done"
    env_file: .env
    volumes:
      - ./:/var/www/html
    depends_on: [redis, postgres]
    networks: [appnet]

  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: laravel
      POSTGRES_USER: laravel
      POSTGRES_PASSWORD: laravel
    ports: ["5432:5432"]
    volumes:
      - pgdata:/var/lib/postgresql/data
    networks: [appnet]

  mongo:
    image: mongo:7
    ports: ["27017:27017"]
    volumes:
      - mongodata:/data/db
    networks: [appnet]

  redis:
    image: redis:7-alpine
    ports: ["6379:6379"]
    networks: [appnet]

  kafka:
    image: bitnami/kafka:3.7
    environment:
      KAFKA_CFG_ZOOKEEPER_CONNECT: zookeeper:2181
      KAFKA_CFG_LISTENERS: PLAINTEXT://:9092
      KAFKA_CFG_ADVERTISED_LISTENERS: PLAINTEXT://kafka:9092
      ALLOW_PLAINTEXT_LISTENER: "yes"
    depends_on: [zookeeper]
    ports: ["9092:9092"]
    networks: [appnet]

  zookeeper:
    image: bitnami/zookeeper:3.9
    environment:
      ALLOW_ANONYMOUS_LOGIN: "yes"
    ports: ["2181:2181"]
    networks: [appnet]

  adminer:
    image: adminer:latest
    ports: ["8080:8080"]
    networks: [appnet]

networks:
  appnet:

volumes:
  pgdata:
  mongodata:
```

---

## 📦 Dockerfile (Laravel App)

```
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --prefer-dist --no-interaction --no-progress

FROM php:8.3-fpm-alpine
WORKDIR /var/www/html

RUN apk add --no-cache git libzip-dev oniguruma-dev libpq-dev bash \
    && docker-php-ext-install pdo pdo_pgsql zip

RUN pecl install redis rdkafka mongodb \
    && docker-php-ext-enable redis rdkafka mongodb

COPY . /var/www/html
COPY --from=vendor /app/vendor /var/www/html/vendor

RUN addgroup -g 1000 laravel && adduser -G laravel -u 1000 -D laravel \
    && chown -R laravel:laravel /var/www/html/storage /var/www/html/bootstrap/cache

USER laravel
```

---

## 🔄 Event Flow

1. **Company posts job** → Laravel saves to PostgreSQL → emits `JobPosted` event.
2. **Kafka producer** publishes event → consumers fan out to:
   - MongoDB activity log.
   - Redis queue for notifications.
   - Email service.
3. **Developer submits proposal** → stored in PostgreSQL → triggers `ProposalSubmitted` event → Kafka → notifications.

---

## ✅ Next Steps

- Scaffold Laravel project (`laravel new portal`).
- Configure DB connections (`config/database.php`).
- Add packages:
  - `laravel/sanctum`
  - `spatie/laravel-permission`
  - `jenssegers/mongodb`
  - `nmred/kafka-php`
- Run `docker compose up -d`.
- Migrate schema (`php artisan migrate`).
- Seed sample data (companies, jobs, developers).
- Implement dashboards (company HR, developer portal, admin moderation).

---

