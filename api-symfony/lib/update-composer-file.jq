.config //= {}
| .config."sort-packages" //= true
| .extra //= {}
| .extra.symfony //= {}
| .extra.symfony."allow-contrib" //= true
| .extra.symfony.docker //= false
| .extra.symfony |= (to_entries | sort_by(.key) | from_entries)
| .extra |= (to_entries | sort_by(.key) | from_entries)
