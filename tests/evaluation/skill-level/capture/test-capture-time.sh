#!/bin/bash
# tests/skill-eval/capture/test-capture-time.sh
# Test time expression parsing in capture

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Time Expression Handling"

echo "Test 1: Task with due date"
TASK_ID=$(create_test_task "完成任务" "unprocessed" "high" "2024-12-31T23:59:59")
TASK_JSON=$(get_task_by_id "$TASK_ID")
assert_json_field "$TASK_JSON" ".due_date" "2024-12-31T23:59:59" "截止日期应正确存储"

echo "Test 2: Task without due date"
TASK_ID2=$(create_test_task "无日期任务")
TASK_JSON2=$(get_task_by_id "$TASK_ID2")
assert_json_field "$TASK_JSON2" ".due_date" "null" "无截止日期应为null"

echo "Test 3: Timestamp format validation"
CREATED_AT=$(get_task_field "$TASK_ID" "created_at")
if echo "$CREATED_AT" | grep -qE '^[0-9]+$'; then
    assert_equals "valid" "valid" "created_at应是有效时间戳"
else
    assert_equals "valid" "invalid" "created_at应是有效时间戳"
fi

echo "Test 4: created_at and updated_at initial values"
TASK=$(create_test_task "时间戳测试")
CREATED=$(get_task_field "$TASK" "created_at")
UPDATED=$(get_task_field "$TASK" "updated_at")
assert_equals "$CREATED" "$UPDATED" "新任务的created_at和updated_at应相等"

echo "Test 5: Timestamps are positive numbers"
if [ "$CREATED" -gt 0 ] 2>/dev/null; then
    assert_equals "positive" "positive" "时间戳应为正数"
else
    assert_equals "positive" "invalid" "时间戳应为正数"
fi

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
