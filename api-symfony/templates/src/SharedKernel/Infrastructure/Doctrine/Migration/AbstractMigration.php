<?php

declare(strict_types=1);

namespace App\SharedKernel\Infrastructure\Doctrine\Migration;

use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\ForbiddenSearchPathModification;
use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\InvalidColumnPrivilege;
use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\PolicyNameTooLong;
use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\SchemaQualifiedIdentifier;
use Doctrine\DBAL\Connection;
use Doctrine\Migrations\AbstractMigration as DoctrineMigration;
use Psr\Log\LoggerInterface;

abstract class AbstractMigration extends DoctrineMigration
{
    public function __construct(
        Connection $connection,
        LoggerInterface $logger,
        private readonly string $appUser,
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

    protected function createPolicy(
        string $table,
        string $policy,
        RlsPolicyType $type,
        RlsPolicyCommand $command,
        ?string $usingExpression = null,
        ?string $checkExpression = null,
    ): void {
        if (str_contains($table, '.')) {
            throw SchemaQualifiedIdentifier::forTable($table);
        }

        $policyName = 'app_user_'.$policy;

        if (\strlen($policyName) > 63) {
            throw PolicyNameTooLong::forPolicy($policyName);
        }

        $sql = \sprintf(
            'CREATE POLICY %s ON %s.%s AS %s FOR %s TO %s',
            $policyName,
            $this->schema,
            $table,
            $type->name,
            $command->name,
            $this->appUser,
        );

        if (null !== $usingExpression) {
            $sql .= \sprintf(' USING (%s)', $usingExpression);
        }

        if (null !== $checkExpression) {
            $sql .= \sprintf(' WITH CHECK (%s)', $checkExpression);
        }

        parent::addSql($sql);
    }

    protected function dropPolicy(string $table, string $policy): void
    {
        if (str_contains($table, '.')) {
            throw SchemaQualifiedIdentifier::forTable($table);
        }

        $policyName = 'app_user_'.$policy;

        if (\strlen($policyName) > 63) {
            throw PolicyNameTooLong::forPolicy($policyName);
        }

        parent::addSql(\sprintf('DROP POLICY IF EXISTS %s ON %s.%s', $policyName, $this->schema, $table));
    }

    /**
     * Grant column-level privileges on a table.
     *
     * Emits a single GRANT statement of the form:
     *   GRANT SELECT (id, name), UPDATE (name) ON <table> TO <appUser>
     *
     * Only SELECT, INSERT, and UPDATE are valid column-level privileges in PostgreSQL.
     *
     * @param array<string, list<ColumnPrivilege>> $columnPrivileges e.g. ['id' => [ColumnPrivilege::SELECT], 'name' => [ColumnPrivilege::SELECT, ColumnPrivilege::UPDATE]]
     */
    protected function grantColumnLevelPrivilegesOnTable(string $table, array $columnPrivileges): void
    {
        $clauses = $this->buildColumnLevelPrivilegesOnTable($columnPrivileges, $table);

        implode(', ', $clauses)
            |> (fn ($x) => \sprintf('GRANT %s ON %s TO %s', $x, $table, $this->appUser))
            |> $this->addSql(...);
    }

    /**
     * Revoke column-level privileges from the app user.
     *
     * Mirrors grantColumnLevelPrivilegesOnTable — same input shape, same validation.
     *
     * @param array<string, list<ColumnPrivilege>> $columnPrivileges e.g. ['id' => [ColumnPrivilege::SELECT], 'name' => [ColumnPrivilege::SELECT, ColumnPrivilege::UPDATE]]
     */
    protected function revokeColumnLevelPrivilegesOnTable(string $table, array $columnPrivileges): void
    {
        $clauses = $this->buildColumnLevelPrivilegesOnTable($columnPrivileges, $table);

        implode(', ', $clauses)
            |> (fn ($x) => \sprintf('REVOKE %s ON %s FROM %s', $x, $table, $this->appUser))
            |> $this->addSql(...);
    }

    /**
     * @param array<string, list<ColumnPrivilege>> $columnPrivileges e.g. ['id' => [ColumnPrivilege::SELECT], 'name' => [ColumnPrivilege::SELECT, ColumnPrivilege::UPDATE]]
     *
     * @return list<string>
     */
    private function buildColumnLevelPrivilegesOnTable(array $columnPrivileges, string $table): array
    {
        $byPrivilege = [];
        foreach ($columnPrivileges as $column => $privileges) {
            foreach ($privileges as $privilege) {
                if (!$privilege instanceof ColumnPrivilege) {
                    throw InvalidColumnPrivilege::forPrivilege($table, $column, $privilege);
                }
                $byPrivilege[$privilege->name][] = $column;
            }
        }

        $clauses = [];
        foreach ($byPrivilege as $privilege => $columns) {
            $clauses[] = \sprintf('%s (%s)', $privilege, implode(', ', $columns));
        }

        return $clauses;
    }
}
