#!/bin/bash
# tests/skill-eval/modify/test-modify-status.sh
# Test task status modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Status Updates"

declare -a STATUSES=("unprocessed" "active" "waiting" "someday")

for FROM_STATUS in "${STATUSES[@]}"; do
    for TO_STATUS in "${STATUSES[@]}"; do
        if [ "$FROM_STATUS" != "$TO_STATUS" ]; then
            echo "Test: $FROM_STATUS → $TO_STATUS"
            TASK=$(create_test_task "状态测试" "$FROM_STATUS")
            bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status "$TO_STATUS" > /dev/null
            assert_status_transition "$TASK" "$FROM_STATUS" "$TO_STATUS" "应支持$FROM_STATUS→$TO_STATUS"
        fi
    done
done

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
