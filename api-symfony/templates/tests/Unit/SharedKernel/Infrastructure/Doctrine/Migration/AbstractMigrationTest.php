<?php

declare(strict_types=1);

namespace App\Tests\Unit\SharedKernel\Infrastructure\Doctrine\Migration;

use App\SharedKernel\Infrastructure\Doctrine\Migration\AbstractMigration;
use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\ForbiddenSearchPathModification;
use App\SharedKernel\Infrastructure\Doctrine\Migration\Exception\SchemaQualifiedIdentifier;
use Doctrine\DBAL\Connection;
use Doctrine\DBAL\Platforms\AbstractPlatform;
use Doctrine\DBAL\Schema\AbstractSchemaManager;
use Doctrine\DBAL\Schema\Schema;
use PHPUnit\Framework\Attributes\Test;
use PHPUnit\Framework\TestCase;
use Psr\Log\LoggerInterface;

final class AbstractMigrationTest extends TestCase
{
    private Connection $connection;
    private LoggerInterface $logger;

    protected function setUp(): void
    {
        $this->connection = self::createMock(Connection::class);
        $this->connection->expects(self::once())->method('createSchemaManager')
            ->willReturn(self::createStub(AbstractSchemaManager::class));
        $this->connection->expects(self::once())->method('getDatabasePlatform')
            ->willReturn(self::createStub(AbstractPlatform::class));

        $this->logger = self::createStub(LoggerInterface::class);
    }

    private function makeMigration(string $schema = 'public'): AbstractMigration&GrantProxy
    {
        return new class($this->connection, $this->logger, $schema) extends AbstractMigration implements GrantProxy {
            public function up(Schema $schema): void
            {
            }

            public function callEnableRowLevelSecurity(string $table): void
            {
                $this->enableRowLevelSecurity($table);
            }

            public function callDisableRowLevelSecurity(string $table): void
            {
                $this->disableRowLevelSecurity($table);
            }
        };
    }

    // -------------------------------------------------------------------------
    // addSql — SET search_path
    // -------------------------------------------------------------------------

    #[Test]
    public function itThrowsOnSetSearchPathLowercase(): void
    {
        $migration = $this->makeMigration();

        $this->expectException(ForbiddenSearchPathModification::class);

        $migration->addSql('set search_path to public');
    }

    #[Test]
    public function itThrowsOnSetSearchPathUppercase(): void
    {
        $migration = $this->makeMigration();

        $this->expectException(ForbiddenSearchPathModification::class);

        $migration->addSql('SET SEARCH_PATH TO "preview_1"');
    }

    #[Test]
    public function itThrowsOnSetSearchPathMixedCase(): void
    {
        $migration = $this->makeMigration();

        $this->expectException(ForbiddenSearchPathModification::class);

        $migration->addSql('Set Search_Path TO public');
    }

    #[Test]
    public function itDoesNotThrowOnNormalSql(): void
    {
        $migration = $this->makeMigration();
        $migration->addSql('CREATE TABLE users (id INT PRIMARY KEY)');

        $statements = array_map(
            static fn ($q) => $q->getStatement(),
            $migration->getSql(),
        );

        self::assertSame(['CREATE TABLE users (id INT PRIMARY KEY)'], $statements);
    }

    // -------------------------------------------------------------------------
    // addSql — schema-qualified identifiers
    // -------------------------------------------------------------------------

    #[Test]
    public function itThrowsOnUnquotedSchemaQualifier(): void
    {
        $migration = $this->makeMigration();

        $this->expectException(SchemaQualifiedIdentifier::class);

        $migration->addSql('CREATE TABLE public.users (id INT)');
    }

    #[Test]
    public function itThrowsOnDoubleQuotedSchemaUnquotedTable(): void
    {
        $migration = $this->makeMigration();

        $this->expectException(SchemaQualifiedIdentifier::class);

        $migration->addSql('SELECT * FROM "public".users');
    }

    #[Test]
    public function itThrowsOnDoubleQuotedSchemaAndTable(): void
    {
        $migration = $this->makeMigration();

        $this->expectException(SchemaQualifiedIdentifier::class);

        $migration->addSql('SELECT * FROM "public"."users"');
    }

    #[Test]
    public function itThrowsOnNonDefaultSchemaQualifier(): void
    {
        $migration = $this->makeMigration('preview_1');

        $this->expectException(SchemaQualifiedIdentifier::class);

        $migration->addSql('SELECT * FROM preview_1.users');
    }

    #[Test]
    public function itThrowsOnSchemaWithSpecialCharacters(): void
    {
        $migration = $this->makeMigration('previ$w_1');

        $this->expectException(SchemaQualifiedIdentifier::class);

        $migration->addSql('SELECT * FROM previ$w_1.users');
    }

    #[Test]
    public function itDoesNotThrowWhenSchemaNameAppearsWithoutDot(): void
    {
        $migration = $this->makeMigration();
        $migration->addSql('SELECT public_id FROM users');

        $statements = array_map(
            static fn ($q) => $q->getStatement(),
            $migration->getSql(),
        );

        self::assertSame(['SELECT public_id FROM users'], $statements);
    }

    #[Test]
    public function itDoesNotThrowWhenDifferentSchemaIsUsed(): void
    {
        $migration = $this->makeMigration('preview_1');
        $migration->addSql('SELECT * FROM public.users');

        $statements = array_map(
            static fn ($q) => $q->getStatement(),
            $migration->getSql(),
        );

        self::assertSame(['SELECT * FROM public.users'], $statements);
    }

    #[Test]
    public function itDoesNotThrowWhenSchemaNameIsSubstringOfIdentifier(): void
    {
        $migration = $this->makeMigration();
        $migration->addSql('SELECT * FROM mypublic.users');

        $statements = array_map(
            static fn ($q) => $q->getStatement(),
            $migration->getSql(),
        );

        self::assertSame(['SELECT * FROM mypublic.users'], $statements);
    }

    // -------------------------------------------------------------------------
    // enableRowLevelSecurity / disableRowLevelSecurity
    // -------------------------------------------------------------------------

    #[Test]
    public function itEnablesRowLevelSecurity(): void
    {
        $migration = $this->makeMigration();
        $migration->callEnableRowLevelSecurity('users');

        $statements = array_map(
            static fn ($q) => $q->getStatement(),
            $migration->getSql(),
        );

        self::assertSame(['ALTER TABLE users ENABLE ROW LEVEL SECURITY'], $statements);
    }

    #[Test]
    public function itDisablesRowLevelSecurity(): void
    {
        $migration = $this->makeMigration();
        $migration->callDisableRowLevelSecurity('users');

        $statements = array_map(
            static fn ($q) => $q->getStatement(),
            $migration->getSql(),
        );

        self::assertSame(['ALTER TABLE users DISABLE ROW LEVEL SECURITY'], $statements);
    }
}
