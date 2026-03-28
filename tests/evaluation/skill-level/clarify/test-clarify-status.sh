#!/bin/bash
# tests/skill-eval/clarify/test-clarify-status.sh
# Test status transitions in clarify phase

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Clarify - Status Transitions"

echo "Test 1: unprocessed → active"
TASK=$(create_test_task "状态测试任务")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "unprocessed" "active" "应支持unprocessed→active流转"

echo "Test 2: active → waiting"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status waiting > /dev/null
assert_status_transition "$TASK" "active" "waiting" "应支持active→waiting流转"

echo "Test 3: waiting → active"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "waiting" "active" "应支持waiting→active流转"

echo "Test 4: active → someday"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status someday > /dev/null
assert_status_transition "$TASK" "active" "someday" "应支持active→someday流转"

echo "Test 5: someday → active"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "someday" "active" "应支持someday→active流转"

echo "Test 6: updated_at timestamp updates on status change"
TASK2=$(create_test_task "时间戳测试")
OLD_UPDATED=$(get_task_field "$TASK2" "updated_at")
sleep 1
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --status active > /dev/null
NEW_UPDATED=$(get_task_field "$TASK2" "updated_at")

if [ "$OLD_UPDATED" != "$NEW_UPDATED" ]; then
    assert_equals "updated" "updated" "updated_at应在状态变更时更新"
else
    assert_equals "updated" "not_updated" "updated_at应在状态变更时更新"
fi

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
