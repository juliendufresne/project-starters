Describe 'lib/40-reconcile.sh'
    TEST_FLAG=true
    Include lib/40-reconcile.sh

    # ==========================================================================
    # reconcile::cleanup_scaffold
    # ==========================================================================
    Describe 'reconcile::cleanup_scaffold'

        create_directories() { :; }

        wrapper::reconcile::cleanup_scaffold() {
            local dir
            local exit_status=0

            dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"
            create_directories "${dir}"

            reconcile::cleanup_scaffold "${dir}" || exit_status=$?
            if [[ -d "${dir}/scaffold" ]]
            then
                find "${dir}/scaffold" -type d | sort || true
            fi

            /usr/bin/rm -rf "${dir}"

            return "${exit_status}"
        }

        It 'succeeds when unused scaffold subdirectories are removed'
            create_directories() {
                mkdir -p "${1}/scaffold/migrations" \
                         "${1}/scaffold/src/Controller" \
                         "${1}/scaffold/src/DataFixtures" \
                         "${1}/scaffold/src/Entity" \
                         "${1}/scaffold/src/Repository" \
                         "${1}/scaffold/templates" \
                         "${1}/scaffold/var"
            }

            When call wrapper::reconcile::cleanup_scaffold
            The status should be success
            The stdout should not include 'Controller'
            The stdout should not include 'Entity'
            The stdout should not include 'Repository'
            The stdout should not include 'templates'
            The stdout should not include 'var'
            The stdout should include 'removed unused scaffold directories'
            The stderr should be blank
        End

        It 'fails if rm is unable to remove a directory'
            When call wrapper::reconcile::cleanup_scaffold
            The status should equal "${E_RECONCILE_CLEANUP}"
            The stdout should include 'unable to cleanup scaffold directories'
            The stdout should include 'check the output below'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::dotenv_file
    # ==========================================================================
    Describe 'reconcile::dotenv_file'

        docker() { :; }
        create_dotenv_files() { touch "${1}/.env" "${1}/scaffold/.env"; }

        wrapper::reconcile::dotenv_file() {
            local dir
            local -i exit_status

            dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"
            mkdir -p "${dir}/scaffold"

            create_dotenv_files "${dir}"

            reconcile::dotenv_file "${dir}"
            exit_status=$?

            rm -r "${dir}"

            return "${exit_status}"
        }

        It 'shows a successful message when reconciliation worked'
            When call wrapper::reconcile::dotenv_file
            The status should be success
            The stdout should include '.env file customized'
            The stderr should be blank
        End

        It 'shows an error when .env file is missing'
            create_dotenv_files() { touch "${1}/scaffold/.env"; }

            When call wrapper::reconcile::dotenv_file
            The status should equal "${E_RECONCILE_DOTENV}"
            The stdout should include '.env: file does not exist'
            The stdout should not include 'scaffold/.env: file does not exist'
            The stderr should be blank
        End

        It 'shows an error when scaffold/.env file is missing'
            create_dotenv_files() { touch "${1}/.env"; }

            When call wrapper::reconcile::dotenv_file
            The status should equal "${E_RECONCILE_DOTENV}"
            The stdout should include 'scaffold/.env: file does not exist'
            The stderr should be blank
        End

        It 'shows an error when the merge fails'
            docker() { return 99; }

            When call wrapper::reconcile::dotenv_file
            The status should equal "${E_RECONCILE_DOTENV}"
            The stdout should include 'python3 lib/merge_dotenv.py'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::gitignore_file::remove_marked_block
    # ==========================================================================
    Describe 'reconcile::gitignore_file::remove_marked_block'

        wrapper::reconcile::gitignore_file::remove_marked_block() {
            local dir
            local exit_status=0

            dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"

            cat > "${dir}/.gitignore" <<- 'GITIGNORE_EOF'
				###> app ###
				/coverage/
				###< app ###

				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###

				/var/
			GITIGNORE_EOF

            reconcile::gitignore_file::remove_marked_block "${dir}/.gitignore" 'friendsofphp/php-cs-fixer' || exit_status=$?

            cat "${dir}/.gitignore"

            rm -rf "${dir}"

            return "${exit_status}"
        }

        It 'removes the requested marked block from a file'
            When call wrapper::reconcile::gitignore_file::remove_marked_block
            The status should be success
            The stdout should include '###> app ###'
            The stdout should include '/coverage/'
            The stdout should include '###< app ###'
            The stdout should include '/var/'
            The stdout should not include '###> friendsofphp/php-cs-fixer ###'
            The stdout should not include '.php-cs-fixer.cache'
            The stdout should not include '###< friendsofphp/php-cs-fixer ###'
            The stderr should be blank
        End

        It 'leaves the file unchanged when the marked block is absent'
            wrapper::reconcile::gitignore_file::remove_marked_block() {
                local dir
                local exit_status=0

                dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"

                cat > "${dir}/.gitignore" <<- 'GITIGNORE_EOF'
					###> app ###
					/coverage/
					###< app ###

					/var/
				GITIGNORE_EOF

                reconcile::gitignore_file::remove_marked_block "${dir}/.gitignore" 'friendsofphp/php-cs-fixer' || exit_status=$?

                cat "${dir}/.gitignore"

                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::reconcile::gitignore_file::remove_marked_block
            The status should be success
            The stdout should include '###> app ###'
            The stdout should include '/coverage/'
            The stdout should include '###< app ###'
            The stdout should include '/var/'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::gitignore_file::remove_blocks
    # ==========================================================================
    Describe 'reconcile::gitignore_file::remove_blocks'

        wrapper::reconcile::gitignore_file::remove_blocks() {
            local dir
            local exit_status=0

            dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"

            cat > "${dir}/.gitignore" <<- 'GITIGNORE_EOF'
				###> app ###
				/coverage/
				###< app ###

				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###

				###> phpstan/phpstan ###
				phpstan.neon
				###< phpstan/phpstan ###

				###> phpunit/phpunit ###
				.phpunit.cache/
				###< phpunit/phpunit ###

				/var/
			GITIGNORE_EOF

            reconcile::gitignore_file::remove_blocks "${dir}/.gitignore" || exit_status=$?

            cat "${dir}/.gitignore"

            rm -rf "${dir}"

            return "${exit_status}"
        }

        It 'removes all known scaffold-only marked blocks from a file'
            When call wrapper::reconcile::gitignore_file::remove_blocks
            The status should be success
            The stdout should include '###> app ###'
            The stdout should include '/coverage/'
            The stdout should include '###< app ###'
            The stdout should include '/var/'
            The stdout should not include '###> friendsofphp/php-cs-fixer ###'
            The stdout should not include '.php-cs-fixer.cache'
            The stdout should not include '###< friendsofphp/php-cs-fixer ###'
            The stdout should not include '###> phpstan/phpstan ###'
            The stdout should not include 'phpstan.neon'
            The stdout should not include '###< phpstan/phpstan ###'
            The stdout should not include '###> phpunit/phpunit ###'
            The stdout should not include '.phpunit.cache/'
            The stdout should not include '###< phpunit/phpunit ###'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::gitignore_file
    # ==========================================================================
    Describe 'reconcile::gitignore_file'

        prepare_install_dir() { :; }
        post_reconcile() { :; }

        wrapper::reconcile::gitignore_file() {
            local -i exit_status
            local dir

            dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"
            prepare_install_dir "${dir}"

            reconcile::gitignore_file "${dir}"
            exit_status=$?

            post_reconcile "${dir}"

            rm -r "${dir}"

            return "${exit_status}"
        }

        It 'fails when .gitignore is missing from templates'
            When call wrapper::reconcile::gitignore_file
            The status should equal "${E_RECONCILE_GITIGNORE}"
            The stdout should include 'reconcile .gitignore file'
            The stdout should include '.gitignore: file does not exist'
            The stdout should not include 'scaffold/.gitignore: file does not exist'
            The stderr should be blank
        End

        It 'fails when .gitignore is missing from generated scaffold'
            prepare_install_dir() {
                local install_dir

                install_dir="$1"
                touch "${install_dir}/.gitignore"
            }

            When call wrapper::reconcile::gitignore_file
            The status should equal "${E_RECONCILE_GITIGNORE}"
            The stdout should include 'reconcile .gitignore file'
            The stdout should include 'scaffold/.gitignore: file does not exist'
            The stderr should be blank
        End

        It 'adds .gitignore content into the scaffold one and removes it'
            prepare_install_dir() {
                local install_dir

                install_dir="$1"
                mkdir -p "${install_dir}/scaffold"
                cat > "${install_dir}/.gitignore" <<- 'GITIGNORE_EOF'
					###> app ###
					/coverage/
					###< app ###
				GITIGNORE_EOF

                cat > "${install_dir}/scaffold/.gitignore" <<- 'GITIGNORE_SCAFFOLD_EOF'
					###> symfony/framework-bundle ###
					/.env.local
					/.env.local.php
					/.env.*.local
					/config/secrets/prod/prod.decrypt.private.php
					/public/bundles/
					/var/
					/vendor/
					###< symfony/framework-bundle ###

					###> friendsofphp/php-cs-fixer ###
					.php-cs-fixer.cache
					###< friendsofphp/php-cs-fixer ###

					###> phpstan/phpstan ###
					phpstan.neon
					###< phpstan/phpstan ###

					###> phpunit/phpunit ###
					.phpunit.cache/
					###< phpunit/phpunit ###
				GITIGNORE_SCAFFOLD_EOF

                cat > "${install_dir}/scaffold/.gitignore.expected" <<- 'GITIGNORE_EXPECTED_EOF'
					###> app ###
					/coverage/
					###< app ###
					###> symfony/framework-bundle ###
					/.env.local
					/.env.local.php
					/.env.*.local
					/config/secrets/prod/prod.decrypt.private.php
					/public/bundles/
					/var/
					/vendor/
					###< symfony/framework-bundle ###
				GITIGNORE_EXPECTED_EOF
            }

            post_reconcile() {
                local install_dir

                install_dir="$1"

                if [[ -f "${install_dir}/.gitignore" ]]
                then
                    printf 'root .gitignore file exist\n'
                else
                    printf 'root .gitignore file is removed\n'
                fi

                if diff -q "${install_dir}/scaffold/.gitignore.expected" "${install_dir}/scaffold/.gitignore"
                then
                    printf 'scaffold .gitignore matches expected\n'
                else
                    printf 'scaffold .gitignore does not match expected\n'
                    diff "${install_dir}/scaffold/.gitignore.expected" "${install_dir}/scaffold/.gitignore"
                fi
            }

            When call wrapper::reconcile::gitignore_file
            The status should be success
            The stdout should include 'applied .gitignore'
            The stdout should include 'root .gitignore file is removed'
            The stdout should include 'scaffold .gitignore matches expected'
            The stdout should not include 'phpstan.neon'
            The stdout should not include '.php-cs-fixer.cache'
            The stdout should not include '.phpunit.cache/'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::expected_files::remove_one
    # ==========================================================================
    Describe 'reconcile::expected_files::remove_one'

        wrapper::reconcile::expected_files::remove_one() {
            local -i exit_status
            local scenario_filename
            local expected_dir
            local install_dir
            local tested_file

            tested_file="$1"
            expected_dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"
            install_dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"
            mkdir -p "${install_dir}/scaffold"

            scenario_filename='match-expected-version'
            printf 'scaffold match expected version\n' > "${expected_dir}/${scenario_filename}"
            printf 'scaffold match expected version\n' > "${install_dir}/scaffold/${scenario_filename}"

            scenario_filename='missing-in-scaffold'
            printf 'file that should have matched\n' > "${expected_dir}/${scenario_filename}"

            scenario_filename='differs-from-expected'
            printf 'file that should have matched\n' > "${expected_dir}/${scenario_filename}"
            printf 'file that is generated\n'        > "${install_dir}/scaffold/${scenario_filename}"

            reconcile::expected_files::remove_one "${install_dir}" "${expected_dir}" "${tested_file}"
            exit_status=$?

            if [[ "${exit_status}" -eq 0 && ! -f "${install_dir}/scaffold/${tested_file}" ]]
            then
                printf 'file has been removed\n'
            fi

            rm -rf "${expected_dir}" "${install_dir}"

            return "${exit_status}"
        }

        It 'removes the file when generated file match expected version'
            When call wrapper::reconcile::expected_files::remove_one 'match-expected-version'
            The status should be success
            The stdout should equal 'file has been removed'
            The stderr should be blank
        End

        It 'shows an helpful error message when the generated file is missing'
            When call wrapper::reconcile::expected_files::remove_one 'missing-in-scaffold'
            The status should equal "${E_RECONCILE_MISSING_FILE}"
            The stdout should include "The package responsible of generating file 'missing-in-scaffold' no longer generates it."
            The stdout should include 'Following is the known version of the previously generated file:'
            The stdout should include 'file that should have matched'
            The stdout should include 'This file was planned to be removed and probably created somewhere else.'
            The stdout should include 'You need to make sure that this removal is harmless:'
            The stdout should include '1. if we relocate the file, make sure we still need/want to use it'
            The stdout should include '2. remove the expected generated file:'
            The stdout should include 'Note: most tools configuration files are moved to (templates/)dev-tools. It is most likely one of those'
            The stderr should be blank
        End

        It 'shows an helpful error message when the generated file does not match the version we know'
            When call wrapper::reconcile::expected_files::remove_one 'differs-from-expected'
            The status should equal "${E_RECONCILE_FILE_DIFFER}"
            The stdout should include "The package responsible of generating file 'differs-from-expected' has changed its content."
            The stdout should include "Following is the difference between the known version and the newly generated file:"
            The stdout should include '--- expected-generated-version'
            The stdout should include '+++ generated-version-found'
            The stdout should include '-file that should have matched'
            The stdout should include '+file that is generated'
            The stdout should include 'This file was planned to be removed and probably created somewhere else.'
            The stdout should include 'You need to make sure that this removal is harmless:'
            The stdout should include '1. if we relocate the file, make sure we use the right configuration'
            The stdout should include '2. edit the expected generated file: '
            The stdout should include 'Note: most tools configuration files are moved to (templates/)dev-tools. It is most likely one of those'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::expected_files::find
    # ==========================================================================
    Describe 'reconcile::expected_files::find'

        It 'shows all the files in the directory'
            wrapper::reconcile::expected_files::find() {
                local dir
                local -i exit_status

                dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"

                mkdir -p "${dir}/dir-one" \
                         "${dir}/dir-two/dir-three" \
                         "${dir}/dir-two/dir-four"
                touch "${dir}/file.one" \
                      "${dir}/dir-two/file.two" \
                      "${dir}/dir-two/dir-four/file.three"

                reconcile::expected_files::find "${dir}"
                exit_status=$?

                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::reconcile::expected_files::find
            The status should be success
            The line 1 of stdout should equal 'dir-two/dir-four/file.three'
            The line 2 of stdout should equal 'dir-two/file.two'
            The line 3 of stdout should equal 'file.one'
            The stdout should not include 'dir-two/dir-three'
            The stdout should not include 'dir-one'
            The stderr should be blank
        End

        It 'does not fail if the directory is not accessible'
            When call reconcile::expected_files::find /root/not-accessible
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::expected_files::replace_one
    # ==========================================================================
    Describe 'reconcile::expected_files::replace_one'

        wrapper::reconcile::expected_files::replace_one() {
            local -i exit_status
            local scenario_filename
            local expected_dir
            local install_dir
            local tested_file

            tested_file="$1"
            expected_dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"
            install_dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"
            mkdir -p "${install_dir}/scaffold"

            scenario_filename='match-version'
            printf 'scaffold match our version\n' > "${install_dir}/${scenario_filename}"
            printf 'scaffold match our version\n' > "${install_dir}/scaffold/${scenario_filename}"

            scenario_filename='match-expected-version'
            printf 'this is the new version\n'         > "${install_dir}/${scenario_filename}"
            printf 'scaffold match expected version\n' > "${install_dir}/scaffold/${scenario_filename}"
            printf 'scaffold match expected version\n' > "${expected_dir}/${scenario_filename}"

            scenario_filename='missing-in-scaffold'
            printf 'file that would have replaced it\n' > "${install_dir}/${scenario_filename}"
            printf 'file that should have matched\n'    > "${expected_dir}/${scenario_filename}"

            scenario_filename='differs-from-expected'
            printf 'file that would have replaced it\n' > "${install_dir}/${scenario_filename}"
            printf 'file that should have matched\n'    > "${expected_dir}/${scenario_filename}"
            printf 'file that is generated\n'           > "${install_dir}/scaffold/${scenario_filename}"

            reconcile::expected_files::replace_one "${install_dir}" "${expected_dir}" "${tested_file}"
            exit_status=$?

            if [[ "${exit_status}" -eq 0 && -f "${install_dir}/scaffold/${tested_file}" ]]
            then
                printf 'content of scaffold file\n'
                cat "${install_dir}/scaffold/${tested_file}"
            fi

            rm -rf "${expected_dir}" "${install_dir}"

            return "${exit_status}"
        }

        It 'does nothing when file match our version'
            When call wrapper::reconcile::expected_files::replace_one 'match-version'
            The status should be success
            The stdout should include 'content of scaffold file'
            The stdout should include 'scaffold match our version'
            The stderr should be blank
        End

        It 'overrides scaffold file with ours when file match expected'
            When call wrapper::reconcile::expected_files::replace_one 'match-expected-version'
            The status should be success
            The stdout should include 'content of scaffold file'
            The stdout should include 'this is the new version'
            The stderr should be blank
        End

        It 'shows an helpful error message when the generated file is missing'
            When call wrapper::reconcile::expected_files::replace_one 'missing-in-scaffold'
            The status should equal "${E_RECONCILE_MISSING_FILE}"
            The stdout should include "The package responsible of generating file 'missing-in-scaffold' no longer generates it and we planned to customize it."
            The stdout should include 'Following is the known version of the previously generated file:'
            The stdout should include 'file that should have matched'
            The stdout should include 'And the changes we wanted to apply'
            The stdout should include '--- expected-generated-version'
            The stdout should include '+++ our-version'
            The stdout should include '-file that should have matched'
            The stdout should include '+file that would have replaced it'
            The stdout should include 'You need to find the new way to achieve what we normally do and:'
            The stdout should include '1. remove the expected generated file: '
            The stdout should include '2. remove the our own version of the file:'
            The stderr should be blank
        End

        It 'shows an helpful error message when the generated file does not match the version we know'
            When call wrapper::reconcile::expected_files::replace_one 'differs-from-expected'
            The status should equal "${E_RECONCILE_FILE_DIFFER}"
            The stdout should include "The package responsible of generating file 'differs-from-expected' has changed its content."
            The stdout should include "Following is the difference between the known version and the newly generated file:"
            The stdout should include '--- expected-generated-version'
            The stdout should include '+++ generated-version-found'
            The stdout should include 'file that should have matched'
            The stdout should include 'file that is generated'
            The stdout should include 'And the changes we wanted to apply:'
            The stdout should include '+++ our-version'
            The stdout should include '+file that would have replaced it'
            The stdout should include 'You need to find the new way to achieve what we normally do and:'
            The stdout should include '1. update the expected generated file to the new version: '
            The stdout should include '2. edit our own version of the file: '
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::expected_files
    # ==========================================================================
    Describe 'reconcile::expected_files'

        reconcile::expected_files::find() { printf 'random file\n'; }
        reconcile::expected_files::remove_one() { :; }
        reconcile::expected_files::replace_one() { :; }

        It 'shows a success message'
            When call reconcile::expected_files /not-used
            The status should be success
            The stdout should include 'generated files customized'
            The stderr should be blank
        End

        It 'returns exit status from reconcile::expected_files::remove_one when it fails'
            reconcile::expected_files::remove_one() { return 99; }

            When call reconcile::expected_files /not-used
            The status should equal 99
            The stdout should include 'customizing generated files'
            The stderr should be blank
        End

        It 'returns exit status from reconcile::expected_files::replace_one when it fails'
            reconcile::expected_files::replace_one() { return 99; }

            When call reconcile::expected_files /not-used
            The status should equal 99
            The stdout should include 'customizing generated files'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::compare_remaining_files
    # ==========================================================================
    Describe 'reconcile::compare_remaining_files'

        wrapper::reconcile::compare_remaining_files() {
            local dir
            local exit_status
            local picked_scenario
            local current_scenario_name

            picked_scenario="${1}"

            dir="$(mktemp -d -t shellcheck-reconcile.XXXXXXXXXX)"

            current_scenario_name="no-files"
            mkdir -p "${dir}/${current_scenario_name}/scaffold"

            current_scenario_name="no-file-changes"
            mkdir -p "${dir}/${current_scenario_name}/scaffold"
            printf 'file with the same content\n' > "${dir}/${current_scenario_name}/file.txt"
            printf 'file with the same content\n' > "${dir}/${current_scenario_name}/scaffold/file.txt"

            current_scenario_name="no-matching-file-in-root"
            mkdir -p "${dir}/${current_scenario_name}/scaffold"
            printf 'file with no matching counterpart in root\n' > "${dir}/${current_scenario_name}/scaffold/file.txt"

            current_scenario_name="with-file-changes"
            mkdir -p "${dir}/${current_scenario_name}/scaffold"
            printf 'file with different content in root\n' > "${dir}/${current_scenario_name}/file.txt"
            printf 'file with different content in scaffold\n' > "${dir}/${current_scenario_name}/scaffold/file.txt"

            reconcile::compare_remaining_files "${dir}/${picked_scenario}"
            exit_status=$?

            rm -rf "${dir}"

            return "${exit_status}"
        }

        It 'returns success when there are no files to check'
            When call wrapper::reconcile::compare_remaining_files 'no-files'
            The status should be success
            The stdout should include 'no conflict detected between symfony generated files and ours'
            The stderr should be blank
        End

        It 'returns success when all files matches expected version'
            When call wrapper::reconcile::compare_remaining_files 'no-file-changes'
            The status should be success
            The stdout should include 'no conflict detected between symfony generated files and ours'
            The stderr should be blank
        End

        It 'returns success when generated file is not in root folder (templates/ equivalent)'
            When call wrapper::reconcile::compare_remaining_files 'no-matching-file-in-root'
            The status should be success
            The stdout should include 'no conflict detected between symfony generated files and ours'
            The stderr should be blank
        End

        It 'returns E_RECONCILE_CONFLICT and show a helpful message when there are conflicts'
            When call wrapper::reconcile::compare_remaining_files 'with-file-changes'
            The status should equal "${E_RECONCILE_CONFLICT}"
            The stdout should include 'resolve conflicts'
            The stdout should include 'The generated symfony project would overwrite these existing templates files:'
            The stdout should include '- file.txt'
            The stdout should include '--- expected-generated-version'
            The stdout should include '+++ generated-version-found'
            The stdout should include '-file with different content in root'
            The stdout should include '+file with different content in scaffold'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # reconcile::main
    # ==========================================================================
    Describe 'reconcile::main'

        # stub this function so output can be blank and fail if something is output
        output::print_stage() { :; }
        reconcile::cleanup_scaffold() { :; }
        reconcile::dotenv_file() { :; }
        reconcile::gitignore_file() { :; }
        reconcile::expected_files() { :; }
        reconcile::compare_remaining_files() { :; }
        cp() { printf 'scaffold files and directories copied to root\n'; }
        rm() { printf 'scaffold folder removed\n'; }

        It 'succeeds when every call passes'
            When call reconcile::main /tmp/not-used
            The status should be success
            The stdout should include 'symfony project installed to directory'
            The stdout should include 'scaffold files and directories copied to root'
            The stdout should include 'scaffold folder removed'
            The stderr should be blank
        End

        It 'returns reconcile::cleanup_scaffold exit status when it fails'
            reconcile::cleanup_scaffold() { return 99; }

            When call reconcile::main /tmp/not-used
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'returns reconcile::dotenv_file exit status when it fails'
            reconcile::dotenv_file() { return 99; }

            When call reconcile::main /tmp/not-used
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'returns reconcile::gitignore_file exit status when it fails'
            reconcile::gitignore_file() { return 99; }

            When call reconcile::main /tmp/not-used
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'returns reconcile::expected_files exit status when it fails'
            reconcile::expected_files() { return 99; }

            When call reconcile::main /tmp/not-used
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'returns reconcile::compare_remaining_files exit status when it fails'
            reconcile::compare_remaining_files() { return 99; }

            When call reconcile::main /tmp/not-used
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

    End

End
