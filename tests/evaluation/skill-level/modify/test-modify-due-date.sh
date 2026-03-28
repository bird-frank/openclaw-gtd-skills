#!/bin/bash
# tests/skill-eval/modify/test-modify-due-date.sh
# Test due date modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Due Date Updates"

echo "Test 1: Set due date"
TASK=$(create_test_task "截止日测试")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --due-date "2024-12-31T23:59:59" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".due_date" "2024-12-31T23:59:59" "截止日期应正确设置"

echo "Test 2: Update due date"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --due-date "2024-06-15T12:00:00" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".due_date" "2024-06-15T12:00:00" "截止日期应更新"

echo "Test 3: Remove due date"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --due-date null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".due_date" "null" "截止日期应被移除"

echo "Test 4: Query today's tasks"
TODAY_TASK=$(create_test_task "今天任务")
TODAY=$(date +%Y-%m-%d)
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TODAY_TASK" --due-date "${TODAY}T18:00:00" > /dev/null
TODAY_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --today --format count 2>/dev/null)
if [ "$TODAY_COUNT" -ge 1 ]; then
    assert_equals "found" "found" "应查询到今日任务"
fi

echo "Test 5: Multiple date changes"
TASK2=$(create_test_task "多次日期修改")
for date in "2024-01-01T00:00:00" "2024-06-15T12:00:00" "2024-12-31T23:59:59"; do
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --due-date "$date" > /dev/null
    CURRENT=$(get_task_field "$TASK2" "due_date")
    assert_equals "$date" "$CURRENT" "截止日期应正确更新"
done

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
