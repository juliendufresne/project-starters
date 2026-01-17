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
                mkdir -p "${1}/scaffold/src/Controller" \
                         "${1}/scaffold/var"
            }

            When call wrapper::reconcile::cleanup_scaffold
            The status should be success
            The stdout should not include 'Controller'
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

        It 'succeeds when every call passes'
            When call reconcile::main /tmp/not-used
            The status should be success
            The stdout should be blank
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

    End

End
