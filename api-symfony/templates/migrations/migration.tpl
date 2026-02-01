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

        // Execute raw SQL for schema or data changes that Doctrine does not generate.
        //$this->addSql(<<<'SQL'
        //    SQL);
    }

    public function down(Schema $schema): void
    {
        <down>

        // Execute raw SQL to undo schema or data changes.
        //$this->addSql(<<<'SQL'
        //    SQL);
    }<override>
}
