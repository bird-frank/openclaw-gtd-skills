#!/bin/bash
# test-organize-context.sh - Unit tests for organize-context.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

ORGANIZE_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-context.sh"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Organize - Context Assignment"

info "Test 1: Set context for a task"
TASK1=$(create_test_task "写代码任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --context "@coding" 2>/dev/null)
CONTEXT=$(echo "$RESULT" | jq -r '.task.context')
assert_equals "@coding" "$CONTEXT" "应成功设置情境为@coding"

info "Test 2: Change context for a task"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --context "@office" 2>/dev/null)
CONTEXT=$(echo "$RESULT" | jq -r '.task.context')
assert_equals "@office" "$CONTEXT" "应成功更改情境为@office"

info "Test 3: Remove context from a task"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --remove 2>/dev/null)
CONTEXT=$(echo "$RESULT" | jq -r '.task.context')
assert_equals "null" "$CONTEXT" "应成功移除情境"

info "Test 4: Set context with special characters"
TASK2=$(create_test_task "特殊任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK2" --context "@computer/research" 2>/dev/null)
CONTEXT=$(echo "$RESULT" | jq -r '.task.context')
assert_equals "@computer/research" "$CONTEXT" "应支持带特殊字符的情境"

info "Test 5: Error on missing task-id"
RESULT=$(bash "$ORGANIZE_SCRIPT" --context "@coding" 2>&1)
assert_contains "$RESULT" "error" "缺少task-id时应返回错误"

info "Test 6: Error on non-existent task"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "nonexistent123" --context "@coding" 2>&1)
assert_contains "$RESULT" "error" "任务不存在时应返回错误"

info "Test 7: Error when neither context nor remove is provided"
TASK3=$(create_test_task "另一个任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK3" 2>&1)
assert_contains "$RESULT" "error" "缺少context和remove时应返回错误"

info "Test 8: updated_at timestamp is updated"
TASK4=$(create_test_task "时间戳测试")
OLD_UPDATED=$(get_task_field "$TASK4" "updated_at")
sleep 1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --context "@home" 2>/dev/null)
NEW_UPDATED=$(echo "$RESULT" | jq -r '.task.updated_at')
assert_not_equals "$OLD_UPDATED" "$NEW_UPDATED" "updated_at应在设置情境时更新"

info "Test 9: Success response format"
TASK5=$(create_test_task "格式测试")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK5" --context "@weekend" 2>/dev/null)
SUCCESS=$(echo "$RESULT" | jq -r '.success')
ACTION=$(echo "$RESULT" | jq -r '.action')
assert_equals "true" "$SUCCESS" "响应应包含success=true"
assert_equals "set" "$ACTION" "响应应包含action=set"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi