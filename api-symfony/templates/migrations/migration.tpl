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
        // 3. Create one or more policies that restricts access to rows based on the app user's role.
        //$this->createPolicy('table', 'policy', RlsPolicyType::SELECT, RlsPolicyCommand::MATCH, 'user_id = current_user');
        // 4. Grant selected column-level privileges on a table to the app user.
        //$this->grantColumnLevelPrivilegesOnTable('table', ['column' => ['SELECT']]);
    }

    public function down(Schema $schema): void
    {
        <down>

        // 1. Revoke selected column-level privileges on a table from the app user.
        //$this->revokeColumnLevelPrivilegesOnTable('table', ['column' => ['SELECT']]);
        // 2. Revoke a policy that restricts access to rows based on the app user's role.
        //$this->dropPolicy('table', 'policy');
        // 3. Deactivate row level security https://www.postgresql.org/docs/current/ddl-rowsecurity.html
        //$this->disableRowLevelSecurity('table');
        // 4. Execute raw SQL to undo schema or data changes.
        //$this->addSql(<<<'SQL'
        //    SQL);
    }<override>
}
