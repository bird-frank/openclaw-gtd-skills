#!/bin/bash
# tests/skill-eval/capture/test-capture-basic.sh
# Test basic task capture functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Basic Task Creation"

echo "Test 1: Create simple task"
TASK_ID=$(create_test_task "买牛奶" "unprocessed" "medium")
assert_not_empty "$TASK_ID" "应返回任务ID"
assert_file_exists "$GTD_DATA_DIR/tasks.jsonl" "tasks.jsonl应存在"

echo "Test 2: Verify task fields"
TASK_JSON=$(get_task_by_id "$TASK_ID")
assert_json_valid "$TASK_JSON" "任务JSON应有效"
assert_json_field "$TASK_JSON" ".content" "买牛奶" "任务内容应正确"
assert_json_field "$TASK_JSON" ".status" "unprocessed" "状态应为unprocessed"
assert_json_field "$TASK_JSON" ".priority" "medium" "优先级应为medium"

echo "Test 3: Create multiple tasks"
INITIAL_COUNT=$(get_task_count)
TASK_ID1=$(create_test_task "任务1")
TASK_ID2=$(create_test_task "任务2")
TASK_ID3=$(create_test_task "任务3")
COUNT=$(get_task_count)
EXPECTED_COUNT=$((INITIAL_COUNT + 3))
assert_equals "$EXPECTED_COUNT" "$COUNT" "应创建3个任务"

echo "Test 4: Task ID uniqueness"
if [ "$TASK_ID1" != "$TASK_ID2" ] && [ "$TASK_ID2" != "$TASK_ID3" ]; then
    assert_equals "unique" "unique" "任务ID应唯一"
else
    assert_equals "unique" "duplicate" "任务ID应唯一"
fi

echo "Test 5: Verify required fields exist"
TASK_JSON=$(get_task_by_id "$TASK_ID1")
assert_contains "$TASK_JSON" '"id"' "应包含id字段"
assert_contains "$TASK_JSON" '"content"' "应包含content字段"
assert_contains "$TASK_JSON" '"status"' "应包含status字段"
assert_contains "$TASK_JSON" '"created_at"' "应包含created_at字段"
assert_contains "$TASK_JSON" '"updated_at"' "应包含updated_at字段"
assert_contains "$TASK_JSON" '"raw_input"' "应包含raw_input字段"
assert_contains "$TASK_JSON" '"priority"' "应包含priority字段"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
