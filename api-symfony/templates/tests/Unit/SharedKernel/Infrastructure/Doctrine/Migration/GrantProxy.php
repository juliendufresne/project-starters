<?php

declare(strict_types=1);

namespace App\Tests\Unit\SharedKernel\Infrastructure\Doctrine\Migration;

interface GrantProxy
{
    public function callEnableRowLevelSecurity(string $table): void;

    public function callDisableRowLevelSecurity(string $table): void;
}
