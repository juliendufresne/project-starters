# shellcheck shell=bash
Describe 'bin/find-docker-tag'
    TEST_FLAG=true
    Include bin/find-docker-tag

    # ==========================================================================
    # find_docker_tag::main
    # ==========================================================================
    Describe 'find_docker_tag::main'

        It 'calls docker::tag::finder::main'
            docker::tag::finder::main() { printf 'docker::tag::finder::main called\n'; }

            When call find_docker_tag::main
            The status should be success
            The stdout should equal 'docker::tag::finder::main called'
            The stderr should be blank
        End
    End
End
