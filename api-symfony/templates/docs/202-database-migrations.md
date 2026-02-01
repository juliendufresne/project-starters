# 105 — Database Migrations

This guide covers everything a developer needs to write and run database
migrations. The project uses Doctrine Migrations with a custom base class that
guards migration files against environment-specific SQL so a single migration
runs unchanged in every environment.

## How migrations fit in the architecture

Migrations live in `migrations/` at the project root. They belong to the
`DoctrineMigrations` namespace (Doctrine convention) but extend
`App\SharedKernel\Infrastructure\Doctrine\Migration\AbstractMigration`, not
Doctrine's own base class.

The infrastructure layer in
`src/SharedKernel/Infrastructure/Doctrine/Migration/` provides:

| Class               | Role                                                            |
| ------------------- | --------------------------------------------------------------- |
| `AbstractMigration` | Base class — guards `addSql()` against environment-specific SQL |
| `MigrationFactory`  | Doctrine extension point — wires constructor injections         |

You never instantiate these classes directly. Doctrine calls `MigrationFactory`
when it runs a migration, which injects the configured schema name into every
migration instance.

## Creating a migration

```bash
php bin/console doctrine:migrations:generate
```

This creates a timestamped file in `migrations/` with an empty `up()` and
`down()` method. Open the file and extend the project base class:

```php
<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use App\SharedKernel\Infrastructure\Doctrine\Migration\AbstractMigration;
use Doctrine\DBAL\Schema\Schema;

final class Version20240115120000 extends AbstractMigration
{
    public function up(Schema $schema): void
    {
        $this->addSql('CREATE TABLE article (id UUID PRIMARY KEY, title VARCHAR(255) NOT NULL)');
    }

    public function down(Schema $schema): void
    {
        $this->addSql('DROP TABLE article');
    }
}
```

The generated file will extend Doctrine's own base class. **Change the `extends`
line** to `AbstractMigration` from the project.

## Forbidden commands

**Never run `doctrine:schema:update --force` in any environment.**

This command reads the current Doctrine mapping and issues DDL to make the
database match. It has no concept of a migration history — it can silently drop
columns, rename tables, or delete data that Doctrine can no longer see in the
mapping.

| Command                             | Status                       | Reason                                           |
| ----------------------------------- | ---------------------------- | ------------------------------------------------ |
| `doctrine:schema:update --force`    | ❌ Forbidden everywhere      | Destructive; bypasses migration history          |
| `doctrine:schema:update --dump-sql` | ⚠️ Local debug only          | Safe to read, never safe to execute manually     |
| `doctrine:schema:drop --force`      | ❌ Forbidden in staging/prod | Destroys the entire schema; local dev reset only |
| `doctrine:schema:create`            | ❌ Forbidden in staging/prod | Creates tables outside migration tracking        |
| `doctrine:migrations:migrate`       | ✅ Only safe migration path  | Always use this                                  |

The app user (`app_<env>`) has no DDL privileges (`CREATE`, `ALTER`, `DROP`) in
staging and production, which means `doctrine:schema:update --force` would fail
at the database level anyway. Do not rely on this as a safety net — the command
must not run locally either, since it would corrupt your local migration
history.

If you need to inspect what Doctrine _would_ generate, use
`doctrine:schema:update --dump-sql` to read the output without applying it.

---

## Rules for migration files

**Never hardcode environment-specific values.** The same migration runs in
development, preview, staging, and production. Schema name and role name differ
across environments and are injected at runtime.

| Do not write               | Write instead                                       |
| -------------------------- | --------------------------------------------------- |
| `SET search_path = public` | (never needed — search_path is set by DATABASE_URL) |

**Use unqualified table names in SQL.** The `search_path` is already set in
`DATABASE_URL` to the correct schema for the current environment.
`CREATE TABLE article` creates in the right schema automatically.

## Running migrations locally

Migrations in the local Docker environment target the local PostgreSQL
container.

```bash
php bin/console doctrine:migrations:migrate --no-interaction
```

To see the migration status (which versions are pending):

```bash
php bin/console doctrine:migrations:status
```

To run a single migration version:

```bash
php bin/console doctrine:migrations:execute --up 'DoctrineMigrations\Version20240115120000'
```

To roll back a single version:

```bash
php bin/console doctrine:migrations:execute --down 'DoctrineMigrations\Version20240115120000'
```

## Testing migrations

Every migration should be tested up and down before merging:

```bash
# Apply
php bin/console doctrine:migrations:execute --up 'DoctrineMigrations\Version...'

# Verify the schema looks correct
php bin/console doctrine:query:sql "SELECT column_name FROM information_schema.columns WHERE table_name = 'article'"

# Roll back
php bin/console doctrine:migrations:execute --down 'DoctrineMigrations\Version...'

# Verify the table is gone
php bin/console doctrine:query:sql "SELECT to_regclass('article')"
```

If `down()` is not safe (e.g., it drops a column that would destroy data), leave
it empty and add a comment explaining why.

## Cross-references

- `src/SharedKernel/Infrastructure/Doctrine/Migration/AbstractMigration.php` — base class
  source
