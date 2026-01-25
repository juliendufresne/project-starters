.config //= {}
| .config."sort-packages" //= true
| .extra //= {}
| .extra.symfony //= {}
| .extra.symfony."allow-contrib" //= true
| .extra.symfony.docker //= false
| .extra.symfony |= (to_entries | sort_by(.key) | from_entries)
| .extra |= (to_entries | sort_by(.key) | from_entries)
| .scripts = (.scripts // {})
| .scripts."fix-php" //= "@php-cs-fixer fix"
| .scripts."lint-php" //= "@php-cs-fixer check --diff --verbose"
| .scripts."php-cs-fixer" //= "php-cs-fixer --config=./dev-tools/.php-cs-fixer.dist.php"
| .scripts |= (to_entries | sort_by(.key) | from_entries)
