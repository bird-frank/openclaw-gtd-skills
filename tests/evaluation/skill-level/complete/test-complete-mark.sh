#!/bin/bash
# tests/skill-eval/complete/test-complete-mark.sh
# Test marking tasks as complete

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Mark Tasks Complete"

echo "Test 1: Mark single task complete"
TASK=$(create_test_task "完成的任务" "active")
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK" --note "测试完成" 2>/dev/null)
assert_contains "$RESULT" "success" "完成操作应返回成功"

echo "Test 2: Verify status becomes completed"
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".status" "completed" "任务状态应为completed"

echo "Test 3: Completion timestamp"
COMPLETED_AT=$(get_task_field "$TASK" "completed_at")
assert_not_empty "$COMPLETED_AT" "应有completed_at时间戳"

echo "Test 4: Completion note"
COMPLETION_NOTE=$(get_task_field "$TASK" "completion_note")
assert_equals "测试完成" "$COMPLETION_NOTE" "完成备注应正确存储"

echo "Test 5: Archive completed task"
TASK2=$(create_test_task "归档任务" "active")
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK2" --archive --note "归档测试" 2>/dev/null)
assert_contains "$RESULT" "success" "归档操作应返回成功"
assert_file_exists "$GTD_DATA_DIR/archive/completed.jsonl" "归档文件应存在"

echo "Test 6: Completed task removed from active"
ACTIVE_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status active --format count 2>/dev/null)
assert_equals "0" "$ACTIVE_COUNT" "active任务应为空"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
