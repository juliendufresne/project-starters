Describe 'lib/remove-flex-block.awk'

    run_remove_flex_block() {
        local dir
        local exit_status=0

        dir="$(mktemp -d -t remove-flex-block.XXXXXXXXXX)"

        input_content > "${dir}/input"
        expected_result_content > "${dir}/expected"

        awk -v block_name='friendsofphp/php-cs-fixer' \
            -f 'lib/remove-flex-block.awk' \
            "${dir}/input" > "${dir}/output" || exit_status=$?

        if [[ "${exit_status}" -eq 0 ]]
        then
            diff -u "${dir}/expected" "${dir}/output" || exit_status=$?
        fi

        rm -rf "${dir}"

        return "${exit_status}"
    }

    It 'removes the block when it is the only content and has no surrounding blank lines'
        input_content() {
            cat <<- 'EOF'
				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###
			EOF
        }

        expected_result_content() {
            :
        }

        When call run_remove_flex_block
        The status should be success
        The stdout should be blank
        The stderr should be blank
    End

    It 'removes the block when it has no surrounding blank lines and the file has other content'
        input_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###
				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###
				/var/
			EOF
        }

        expected_result_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###
				/var/
			EOF
        }

        When call run_remove_flex_block
        The status should be success
        The stdout should be blank
        The stderr should be blank
    End

    It 'removes two blank lines before the block when there is no blank line after it'
        input_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###


				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###
				/var/
			EOF
        }

        expected_result_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###
				/var/
			EOF
        }

        When call run_remove_flex_block
        The status should be success
        The stdout should be blank
        The stderr should be blank
    End

    It 'removes one blank line before the block and keeps three blank lines after it'
        input_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###

				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###



				/var/
			EOF
        }

        expected_result_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###



				/var/
			EOF
        }

        When call run_remove_flex_block
        The status should be success
        The stdout should be blank
        The stderr should be blank
    End

    It 'removes blank lines after the block when there are no blank lines before it and no content before it'
        input_content() {
            cat <<- 'EOF'
				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###


				/var/
			EOF
        }

        expected_result_content() {
            cat <<- 'EOF'
				/var/
			EOF
        }

        When call run_remove_flex_block
        The status should be success
        The stdout should be blank
        The stderr should be blank
    End

    It 'removes blank lines after the block when there are no blank lines before it and there is content before it'
        input_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###
				###> friendsofphp/php-cs-fixer ###
				.php-cs-fixer.cache
				###< friendsofphp/php-cs-fixer ###


				/var/
			EOF
        }

        expected_result_content() {
            cat <<- 'EOF'
				###> app ###
				/coverage/
				###< app ###
				/var/
			EOF
        }

        When call run_remove_flex_block
        The status should be success
        The stdout should be blank
        The stderr should be blank
    End

End
