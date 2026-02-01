<?php

declare(strict_types=1);

namespace App\SharedKernel\Infrastructure\Doctrine\Migration;

use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\ForbiddenSearchPathModification;
use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\SchemaQualifiedIdentifier;
use Doctrine\DBAL\Connection;
use Doctrine\Migrations\AbstractMigration as DoctrineMigration;
use Psr\Log\LoggerInterface;

abstract class AbstractMigration extends DoctrineMigration
{
    public function __construct(
        Connection $connection,
        LoggerInterface $logger,
        private readonly string $schema,
    ) {
        parent::__construct($connection, $logger);
    }

    /**
     * @param array<mixed> $params
     * @param array<mixed> $types
     */
    public function addSql(string $sql, array $params = [], array $types = []): void
    {
        if (1 === preg_match('/\bSET\s+search_path\b/i', $sql)) {
            throw ForbiddenSearchPathModification::forSql($sql);
        }

        // Matches: public.users, "public".users and "public"."users"
        // \b prevents false positives on identifiers like mypublic.something
        $schemaPattern = preg_quote($this->schema, '/');
        if (1 === preg_match('/(?:"'.$schemaPattern.'"|\b'.$schemaPattern.')\./', $sql)) {
            throw SchemaQualifiedIdentifier::forSql($sql, $this->schema);
        }

        parent::addSql($sql, $params, $types);
    }

    protected function enableRowLevelSecurity(string $table): void
    {
        $this->addSql(\sprintf('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', $table));
    }

    protected function disableRowLevelSecurity(string $table): void
    {
        $this->addSql(\sprintf('ALTER TABLE %s DISABLE ROW LEVEL SECURITY', $table));
    }
}
