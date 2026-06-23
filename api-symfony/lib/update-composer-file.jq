.config //= {}
| .config."sort-packages" //= true
| .config."allow-plugins" = (.config."allow-plugins" // {})
| .config."allow-plugins"."infection/extension-installer" //= true
| .config."allow-plugins"."phpstan/extension-installer" //= true
| .config."allow-plugins" |= (to_entries | sort_by(.key) | from_entries)
| .extra //= {}
| .extra.symfony //= {}
| .extra.symfony."allow-contrib" //= true
| .extra.symfony.docker //= false
| .extra.symfony |= (to_entries | sort_by(.key) | from_entries)
| .extra |= (to_entries | sort_by(.key) | from_entries)
| .scripts = (.scripts // {})
| .scripts."coverage" //= "@test-unit --coverage-text --show-uncovered-for-coverage-text --coverage-cobertura=var/coverage/php/cobertura.xml --coverage-html=var/coverage/php/html"
| .scripts."deptrac" //= "deptrac --cache-file=var/cache/.deptrac.cache --config-file=dev-tools/deptrac.yaml"
| .scripts."fix-php" //= "@php-cs-fixer fix"
| .scripts."infection" //= "@php -d disable_functions= vendor/bin/infection --configuration=dev-tools/infection.json5"
| .scripts."lint-php" //= "@php-cs-fixer check --diff --verbose"
| .scripts."php-cs-fixer" //= "php-cs-fixer --config=./dev-tools/.php-cs-fixer.dist.php"
| .scripts."phpstan" //= "phpstan --configuration=./dev-tools/phpstan.dist.neon --memory-limit=512M"
| .scripts."phpunit" //= "phpunit --configuration=dev-tools/phpunit.dist.xml"
| .scripts."test-functional" //= "@phpunit --testsuite Functional"
| .scripts."test-integration" //= "@phpunit --testsuite Integration"
| .scripts."test-unit" //= "@phpunit --testsuite Unit"
| .scripts |= (to_entries | sort_by(.key) | from_entries)
