# PostgreSQL

Concise practices for working with PostgreSQL, plus a Docker workflow for running and exploring a local instance.

## Best Practices

- **Prefer migrations over ad-hoc DDL** — version schema changes (Flyway, Liquibase, Alembic, etc.) so environments stay reproducible.
- **Use roles and least privilege** — app users get only the grants they need; never connect apps as a superuser.
- **Always use parameterized queries** — avoid string-built SQL; prevents injection and helps plan caching.
- **Wrap related writes in transactions** — commit only when the full unit of work succeeds; keep transactions short.
- **Index for real query patterns** — index foreign keys and frequent filters/joins; drop unused indexes; avoid over-indexing writes.
- **Choose sensible types** — `timestamptz` for timestamps, `numeric` for money, `text`/`citext` over `varchar(n)` unless length is a real constraint.
- **Name constraints explicitly** — named PKs, FKs, and checks make migrations and error messages clearer.
- **Normalize by default; denormalize deliberately** — store facts once; denormalize only when measured performance requires it.
- **Back up and test restores** — `pg_dump`/`pg_basebackup` are incomplete until a restore has been verified.
- **Monitor and tune from evidence** — use `EXPLAIN (ANALYZE, BUFFERS)`, `pg_stat_statements`, and slow-query logs before changing knobs.
- **Set connection limits thoughtfully** — use a pooler (PgBouncer) for apps; avoid opening one connection per request without pooling.
- **Pin a major version** — treat upgrades as planned work; test extensions and apps against the target major before cutting over.

## Docker: Create a PostgreSQL Container

```bash
# Pull and run Postgres 16 with a named volume for data persistence
docker run -d \
  --name pg-dev \
  -e POSTGRES_USER=app \
  -e POSTGRES_PASSWORD=secret \
  -e POSTGRES_DB=appdb \
  -p 5432:5432 \
  -v pg-dev-data:/var/lib/postgresql/data \
  postgres:16
```

Useful lifecycle commands:

```bash
docker ps                     # confirm it is running
docker logs pg-dev            # startup / auth errors
docker stop pg-dev            # stop
docker start pg-dev           # start again
docker rm -f pg-dev           # remove container (volume keeps data)
docker volume rm pg-dev-data  # wipe data permanently
```

Connect from the host:

```bash
# Interactive SQL shell inside the container
docker exec -it pg-dev psql -U app -d appdb

# Or from a host client (if psql is installed locally)
psql "postgresql://app:secret@localhost:5432/appdb"
```

## Docker Compose Example

Save as `docker-compose.yml` (same credentials/volume idea as the `docker run` above):

```yaml
services:
  db:
    image: postgres:16
    container_name: pg-dev
    environment:
      POSTGRES_USER: app
      POSTGRES_PASSWORD: secret
      POSTGRES_DB: appdb
    ports:
      - "5432:5432"
    volumes:
      - pg-dev-data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U app -d appdb"]
      interval: 5s
      timeout: 5s
      retries: 5

volumes:
  pg-dev-data:
```

```bash
docker compose up -d          # start in background
docker compose ps             # status
docker compose logs -f db     # follow logs
docker compose exec db psql -U app -d appdb
docker compose stop           # stop
docker compose down           # stop + remove container (keeps named volume)
docker compose down -v        # also delete the volume (wipes data)
```

## Query from Inside the Container (Docker Desktop)

In Docker Desktop, open the Compose stack, select the `db` / `pg-dev` container, and click **Open in Terminal**. You land in a Linux shell *inside* the container — no `docker exec` needed.

Connect with `psql` (client is already on the image):

```bash
# Interactive session (user/db from POSTGRES_* above)
psql -U app -d appdb

# If auth prompts for a password, use the compose value (secret)
# or skip the prompt when peer/trust applies for local socket:
psql -U app -d appdb -h localhost
```

Once at the `appdb=#` prompt:

```sql
\conninfo
\dt
\d ping
SELECT * FROM ping LIMIT 20;
\q                    -- leave psql (stays in the container shell)
```

One-shot queries without entering the interactive prompt:

```bash
psql -U app -d appdb -c 'SELECT version();'
psql -U app -d appdb -c 'SELECT * FROM ping LIMIT 20;'
psql -U app -d appdb -c '\d ping'
```

Quick readiness check from the same shell:

```bash
pg_isready -U app -d appdb
```

## Explore the Container with Linux Commands

```bash
# Shell into the container
docker exec -it pg-dev bash

# Who / where / processes
whoami
pwd
ps aux | head
cat /etc/os-release

# Postgres data directory and config
ls -la /var/lib/postgresql/data
ls -la /var/lib/postgresql/data/pg_wal
grep -E '^(listen_addresses|port|max_connections|shared_buffers)' \
  /var/lib/postgresql/data/postgresql.conf

# Network and listening port
ss -lntp | grep 5432
# or: netstat -lntp | grep 5432

# Disk usage of the data dir
du -sh /var/lib/postgresql/data
du -sh /var/lib/postgresql/data/base/*

# Follow server log from inside (also available via docker logs)
tail -f /var/lib/postgresql/data/log/*.log 2>/dev/null || docker logs -f pg-dev
```

Quick checks from `psql` (inside `docker exec -it pg-dev psql -U app -d appdb`):

```sql
\conninfo
\l                 -- databases
\dt                -- tables in current schema
\du                -- roles
SELECT version();
SELECT current_user, current_database();
```

### Check one specific table

```sql
\dt ping                      -- confirm the table exists
\d ping                       -- columns, types, defaults, indexes, FKs
\d+ ping                      -- same, plus size and description
\dt+ ping                     -- table size only

SELECT * FROM ping LIMIT 20;  -- sample rows
SELECT COUNT(*) FROM ping;    -- row count

-- From outside psql (one-shot)
-- docker exec -it pg-dev psql -U app -d appdb -c '\d ping'
-- docker exec -it pg-dev psql -U app -d appdb -c 'SELECT * FROM ping LIMIT 20;'
```

Minimal smoke test:

```bash
docker exec -it pg-dev psql -U app -d appdb -c \
  "CREATE TABLE IF NOT EXISTS ping (id serial PRIMARY KEY, note text);
   INSERT INTO ping (note) VALUES ('ok');
   SELECT * FROM ping;"
```
