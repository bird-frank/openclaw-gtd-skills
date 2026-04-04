#!/bin/bash
# organize-priority.sh - Set priority for a task

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

ORGANIZE_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-priority.sh"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Organize - Priority Setting"

info "Test 1: Set high priority"
TASK1=$(create_test_task "高优先级任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --priority high 2>/dev/null)
PRIORITY=$(echo "$RESULT" | jq -r '.task.priority')
assert_equals "high" "$PRIORITY" "应成功设置高优先级"

info "Test 2: Set medium priority"
TASK2=$(create_test_task "中优先级任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK2" --priority medium 2>/dev/null)
PRIORITY=$(echo "$RESULT" | jq -r '.task.priority')
assert_equals "medium" "$PRIORITY" "应成功设置中优先级"

info "Test 3: Set low priority"
TASK3=$(create_test_task "低优先级任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK3" --priority low 2>/dev/null)
PRIORITY=$(echo "$RESULT" | jq -r '.task.priority')
assert_equals "low" "$PRIORITY" "应成功设置低优先级"

info "Test 4: Change priority"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --priority low 2>/dev/null)
PRIORITY=$(echo "$RESULT" | jq -r '.task.priority')
assert_equals "low" "$PRIORITY" "应成功更改优先级"

info "Test 5: Error on invalid priority"
TASK4=$(create_test_task "无效优先级任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --priority urgent 2>&1)
assert_contains "$RESULT" "error" "无效优先级应返回错误"

info "Test 6: Error on missing task-id"
RESULT=$(bash "$ORGANIZE_SCRIPT" --priority high 2>&1)
assert_contains "$RESULT" "error" "缺少task-id时应返回错误"

info "Test 7: Error on missing priority"
TASK5=$(create_test_task "缺少优先级任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK5" 2>&1)
assert_contains "$RESULT" "error" "缺少priority时应返回错误"

info "Test 8: Error on non-existent task"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "nonexistent" --priority high 2>&1)
assert_contains "$RESULT" "error" "任务不存在时应返回错误"

info "Test 9: updated_at timestamp is updated"
TASK6=$(create_test_task "时间戳测试")
OLD_UPDATED=$(get_task_field "$TASK6" "updated_at")
sleep 1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK6" --priority high 2>/dev/null)
NEW_UPDATED=$(echo "$RESULT" | jq -r '.task.updated_at')
assert_not_equals "$OLD_UPDATED" "$NEW_UPDATED" "updated_at应在设置优先级时更新"

info "Test 10: Success response format"
TASK7=$(create_test_task "格式测试")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK7" --priority high 2>/dev/null)
SUCCESS=$(echo "$RESULT" | jq -r '.success')
ACTION=$(echo "$RESULT" | jq -r '.action')
assert_equals "true" "$SUCCESS" "响应应包含success=true"
assert_equals "set_priority" "$ACTION" "响应应包含action=set_priority"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi