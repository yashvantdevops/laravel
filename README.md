# DevOps Freelance Portal – Dockerized Laravel Stack

Full-stack Laravel 12 app for DevOps/security freelancing, containerized end to end. This document explains how to bootstrap, run, and work inside the Docker environment (including interactive shells and DB tooling).

---

## Stack

| Service    | Image                              | Purpose                               |
|-----------|-------------------------------------|---------------------------------------|
| `nginx`   | `nginx:1.25-alpine`                 | Reverse proxy & static assets         |
| `app`     | Custom (`docker/app.Dockerfile`)    | PHP 8.4 FPM + Composer deps           |
| `worker`  | Custom                              | Runs `php artisan queue:work`         |
| `scheduler` | Custom                            | Executes `artisan schedule:run`       |
| `postgres`| `postgres:16-alpine`                | Primary relational store              |
| `redis`   | `redis:7-alpine`                    | Cache, sessions, queues               |
| `mongo`   | `mongo:7`                           | Activity logs / audit events          |
| `zookeeper` | `zookeeper:3.9`                   | Coordination for Kafka                |
| `kafka`   | `confluentinc/cp-kafka:7.6.1`       | Event streaming bus                   |
| `adminer` | `adminer:latest`                    | DB admin UI for PostgreSQL            |

> **Note on Kafka**: Docker Compose includes Kafka + Zookeeper but they may need manual intervention on low-resource machines. The rest of the stack runs independently if Kafka stays stopped.

---

## Prerequisites

- Docker Desktop 4.x+ (or Docker Engine 25+) with Compose v2.
- No local PHP/Composer required; everything runs in containers.

---

## First-Time Setup

1. **Clone** the repository and `cd` into it.
2. **Environment file**: `.env` is preconfigured for the Docker services. Adjust secrets as needed.
3. **Install Composer deps** (inside container):
   ```bash
   docker compose run --rm app composer install
   ```
4. **Generate app key** (if not already set):
   ```bash
   docker compose run --rm app php artisan key:generate
   ```
5. **Build images**:
   ```bash
   docker compose build
   ```

---

## Running the Stack

```bash
# Start everything (detached)
docker compose up -d

# Stop containers
docker compose down
```

Key endpoints:

- App: http://localhost (Nginx → PHP-FPM)
- Adminer: http://localhost:8080  
  - System: PostgreSQL  
  - Server: `postgres`  
  - Database/User/Password: `laravel`

---

## Artisan, Composer & Shell Access

All commands run inside the `app` container unless noted.

```bash
# One-off Artisan command
docker compose run --rm app php artisan migrate

# Queue worker logs
docker compose logs -f worker

# Scheduler logs
docker compose logs -f scheduler

# Composer actions
docker compose run --rm app composer require vendor/package

# Interactive shell
docker compose exec app sh

# PostgreSQL shell
docker compose exec postgres psql -U laravel -d laravel

# Redis CLI
docker compose exec redis redis-cli

# Mongo shell
docker compose exec mongo mongosh

# Kafka CLI (when running)
docker compose exec kafka kafka-topics --bootstrap-server kafka:9092 --list

# Zookeeper CLI
docker compose exec zookeeper zkCli.sh
```

Common lifecycle commands:

```bash
# Rebuild PHP image after Dockerfile changes
docker compose build app worker scheduler

# View container status
docker compose ps

# Tail all services
docker compose logs -f
```

---

## Database & Queues

1. **Migrations**
   ```bash
   docker compose run --rm app php artisan migrate
   ```
2. **Seeders** (optional):
   ```bash
   docker compose run --rm app php artisan db:seed
   ```
3. **Queues**: `worker` service runs `php artisan queue:work`. Configure queue jobs to use the Redis connection defined in `.env`.

---

## Kafka & Zookeeper

- Kafka uses `PLAINTEXT://kafka:9092` internally, with advertised listener `kafka:9092`.
- If Kafka fails to start (common on limited RAM), comment out the `kafka` and `zookeeper` services in `docker-compose.yml` or allocate more memory.
- When running, you can inspect topics:
  ```bash
  docker compose exec kafka kafka-topics --bootstrap-server kafka:9092 --list
  ```

---

## Adminer Login Recap

- URL: http://localhost:8080  
- System: PostgreSQL  
- Server: `postgres`  
- Username: `laravel`  
- Password: `laravel`  
- Database: `laravel`

---

## Troubleshooting

- **PHP version mismatch**: The PHP image is pinned to `php:8.4-fpm-alpine`. Rebuild after changing Composer requirements.
- **Permission issues**: Containers run as user `laravel` (UID 1000). Ensure `storage/` and `bootstrap/cache/` remain writable.
- **Kafka unavailable**: Not required for Laravel to boot. Comment it out temporarily if you need faster startup.

---

## Helpful Development Flow

1. `docker compose up -d postgres redis mongo`
2. `docker compose up -d app nginx worker scheduler`
3. Run migrations/seeders.
4. Develop locally; IDE syncs files directly via bind mounts.
5. Use `docker compose exec app sh` for any PHP tasks.

Enjoy building the DevOps Freelance Portal! 🚀
