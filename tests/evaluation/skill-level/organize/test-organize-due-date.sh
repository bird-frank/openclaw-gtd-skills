#!/bin/bash
# organize-due-date.sh - Set or remove due date for a task

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

ORGANIZE_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-due-date.sh"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Organize - Due Date Setting"

info "Test 1: Set specific date"
TASK1=$(create_test_task "有截止日期任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --date "2024-12-25" 2>/dev/null)
DUE_DATE=$(echo "$RESULT" | jq -r '.task.due_date')
assert_equals "2024-12-25T00:00:00" "$DUE_DATE" "应成功设置具体日期"

info "Test 2: Set relative date - tomorrow"
TASK2=$(create_test_task "明天截止任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK2" --relative tomorrow 2>/dev/null)
DUE_DATE=$(echo "$RESULT" | jq -r '.task.due_date')
assert_not_equals "null" "$DUE_DATE" "应成功设置明天为截止日期"
assert_not_empty "$DUE_DATE" "截止日期不应为空"

info "Test 3: Remove due date"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --remove 2>/dev/null)
DUE_DATE=$(echo "$RESULT" | jq -r '.task.due_date')
assert_equals "null" "$DUE_DATE" "应成功移除截止日期"

info "Test 4: Change due date"
TASK3=$(create_test_task "更改截止日期任务")
bash "$ORGANIZE_SCRIPT" --task-id "$TASK3" --date "2024-01-01" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK3" --date "2024-12-31" 2>/dev/null)
DUE_DATE=$(echo "$RESULT" | jq -r '.task.due_date')
assert_equals "2024-12-31T00:00:00" "$DUE_DATE" "应成功更改截止日期"

info "Test 5: Set today as due date"
TASK4=$(create_test_task "今天截止任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --relative today 2>/dev/null)
DUE_DATE=$(echo "$RESULT" | jq -r '.task.due_date')
TODAY=$(date +%Y-%m-%dT00:00:00)
assert_equals "$TODAY" "$DUE_DATE" "应成功设置今天为截止日期"

info "Test 6: Error on invalid date format"
TASK5=$(create_test_task "无效日期任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK5" --date "invalid-date" 2>&1)
assert_contains "$RESULT" "error" "无效日期格式应返回错误"

info "Test 7: Error on missing task-id"
RESULT=$(bash "$ORGANIZE_SCRIPT" --date "2024-01-01" 2>&1)
assert_contains "$RESULT" "error" "缺少task-id时应返回错误"

info "Test 8: Error when multiple date options specified"
TASK6=$(create_test_task "多个日期选项任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK6" --date "2024-01-01" --relative tomorrow 2>&1)
assert_contains "$RESULT" "error" "同时指定多个日期选项时应返回错误"

info "Test 9: Error on invalid relative date"
TASK7=$(create_test_task "无效相对日期任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK7" --relative next-month 2>&1)
assert_contains "$RESULT" "error" "无效相对日期应返回错误"

info "Test 10: updated_at timestamp is updated"
TASK8=$(create_test_task "时间戳测试")
OLD_UPDATED=$(get_task_field "$TASK8" "updated_at")
sleep 1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK8" --date "2024-06-15" 2>/dev/null)
NEW_UPDATED=$(echo "$RESULT" | jq -r '.task.updated_at')
assert_not_equals "$OLD_UPDATED" "$NEW_UPDATED" "updated_at应在设置截止日期时更新"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi