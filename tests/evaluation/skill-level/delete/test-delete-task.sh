#!/bin/bash
# tests/skill-eval/delete/test-delete-task.sh
# Test task deletion operations

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Delete - Task Deletion"

echo "Test 1: Delete single task"
TASK=$(create_test_task "待删除任务")
COUNT_BEFORE=$(get_task_count)
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK" --force > /dev/null
COUNT_AFTER=$(get_task_count)
EXPECTED_COUNT=$((COUNT_BEFORE - 1))
assert_equals "$EXPECTED_COUNT" "$COUNT_AFTER" "删除后任务数应减少"

echo "Test 2: Verify task deleted"
TASK_JSON=$(get_task_by_id "$TASK")
if [ -z "$TASK_JSON" ] || [ "$TASK_JSON" = "null" ]; then
    assert_equals "deleted" "deleted" "任务应被删除"
else
    assert_equals "deleted" "exists" "任务应被删除"
fi

echo "Test 3: Multiple deletions"
TASK1=$(create_test_task "删除测试1")
TASK2=$(create_test_task "删除测试2")
TASK3=$(create_test_task "删除测试3")
INITIAL_COUNT=$(get_task_count)

bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK1" --force > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK2" --force > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK3" --force > /dev/null

FINAL_COUNT=$(get_task_count)
EXPECTED=$((INITIAL_COUNT - 3))
assert_equals "$EXPECTED" "$FINAL_COUNT" "批量删除后任务数应正确"

echo "Test 4: Delete from different statuses"
for status in unprocessed active waiting someday; do
    TASK=$(create_test_task "删除测试-$status" "$status")
    bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK" --force > /dev/null
    RESULT=$(get_task_by_id "$TASK")
    if [ -z "$RESULT" ] || [ "$RESULT" = "null" ]; then
        assert_equals "deleted-$status" "deleted-$status" "应能从$status状态删除"
    else
        assert_equals "deleted-$status" "exists" "应能从$status状态删除"
    fi
done

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
