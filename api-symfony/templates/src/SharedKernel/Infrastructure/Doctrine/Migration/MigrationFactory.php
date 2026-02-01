<?php

declare(strict_types=1);

namespace App\SharedKernel\Infrastructure\Doctrine\Migration;

use Doctrine\DBAL\Connection;
use Doctrine\Migrations\AbstractMigration as DoctrineMigration;
use Doctrine\Migrations\Version\MigrationFactory as MigrationFactoryInterface;
use Psr\Log\LoggerInterface;

/**
 * Custom migration factory wired into Doctrine Migrations.
 *
 * Doctrine Migrations resolves the factory via its own DI container, which the
 * DoctrineMigrationsBundle bridges to Symfony's container. The bundle is told to
 * use this service in config/packages/doctrine_migrations.yaml:
 *
 * ```
 *   doctrine_migrations:
 *     services:
 *       Doctrine\Migrations\Version\MigrationFactory: App\SharedKernel\Infrastructure\Migration\MigrationFactory
 * ```
 */
final readonly class MigrationFactory implements MigrationFactoryInterface
{
    public function __construct(
        private Connection $connection,
        private LoggerInterface $logger,
    ) {
    }

    public function createVersion(string $migrationClassName): DoctrineMigration
    {
        $migration = new $migrationClassName(
            $this->connection,
            $this->logger,
        );

        \assert($migration instanceof DoctrineMigration);

        return $migration;
    }
}
