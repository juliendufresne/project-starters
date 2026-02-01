<?php

declare(strict_types=1);

namespace <namespace>;

use App\SharedKernel\Infrastructure\Doctrine\Migration\AbstractMigration;
use Doctrine\DBAL\Schema\Schema;

/**
* Auto-generated Migration: Please modify to your needs!
*/
final class <className> extends AbstractMigration
{
    public function getDescription(): string
    {
        return '';
    }

    public function up(Schema $schema): void
    {
        <up>

        // 1. Execute raw SQL for schema or data changes that Doctrine does not generate.
        //$this->addSql(<<<'SQL'
        //    SQL);
        // 2. Activate row level security https://www.postgresql.org/docs/current/ddl-rowsecurity.html
        //$this->enableRowLevelSecurity('table');
    }

    public function down(Schema $schema): void
    {
        <down>

        // 1. Deactivate row level security https://www.postgresql.org/docs/current/ddl-rowsecurity.html
        //$this->disableRowLevelSecurity('table');
        // 2. Execute raw SQL to undo schema or data changes.
        //$this->addSql(<<<'SQL'
        //    SQL);
    }<override>
}
