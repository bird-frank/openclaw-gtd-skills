#!/bin/bash
# tests/skill-eval/clarify/test-clarify-inbox.sh
# Test inbox processing functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Clarify - Inbox Processing"

TASK1=$(create_test_task "待理清任务1")
TASK2=$(create_test_task "待理清任务2")
TASK3=$(create_test_task "待理清任务3")

echo "Test 1: Query inbox (unprocessed tasks)"
INBOX_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status unprocessed --format count 2>/dev/null)
assert_equals "3" "$INBOX_COUNT" "收件箱应包含3个任务"

echo "Test 2: Inbox query returns valid JSON"
INBOX_JSON=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status unprocessed --format json 2>/dev/null)
assert_json_valid "$INBOX_JSON" "收件箱查询应返回有效JSON"

echo "Test 3: Process task to active status"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK1" --status active > /dev/null
assert_status_transition "$TASK1" "unprocessed" "active" "任务状态应流转到active"

echo "Test 4: Process task to waiting status"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --status waiting > /dev/null
assert_status_transition "$TASK2" "unprocessed" "waiting" "任务状态应流转到waiting"

echo "Test 5: Process task to someday status"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --status someday > /dev/null
assert_status_transition "$TASK3" "unprocessed" "someday" "任务状态应流转到someday"

echo "Test 6: Inbox count decreases after processing"
INBOX_COUNT_AFTER=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status unprocessed --format count 2>/dev/null)
assert_equals "0" "$INBOX_COUNT_AFTER" "收件箱应为空"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
