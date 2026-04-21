#!/bin/bash
# tests/skill-eval/capture/test-capture-validation.sh
# Test data validation in capture

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Data Validation"

echo "Test 1: Valid task validation"
VALID_TASK='{"id":"1234567890123456789","content":"Valid task","raw_input":"test","created_at":1711077000,"updated_at":1711077000,"status":"unprocessed"}'
VALIDATION_RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/validate.sh" task "$VALID_TASK" 2>&1)
if [ $? -eq 0 ]; then
    assert_equals "valid" "valid" "有效任务应通过验证"
else
    assert_equals "valid" "invalid" "有效任务应通过验证"
fi

echo "Test 2: JSONL file format validation"
TASK1=$(create_test_task "验证任务1")
TASK2=$(create_test_task "验证任务2")

if [ -f "$GTD_DATA_DIR/tasks.jsonl" ]; then
    LINE_NUM=0
    VALID_LINES=0
    COMPACT_LINES=0
    while IFS= read -r line; do
        LINE_NUM=$((LINE_NUM + 1))
        if echo "$line" | jq empty 2>/dev/null; then
            VALID_LINES=$((VALID_LINES + 1))
        fi
        if [ -n "$line" ] && [ "$(echo "$line" | jq -c .)" = "$line" ]; then
            COMPACT_LINES=$((COMPACT_LINES + 1))
        fi
    done < "$GTD_DATA_DIR/tasks.jsonl"
    assert_equals "$LINE_NUM" "$VALID_LINES" "JSONL所有行应是有效JSON"
    assert_equals "$LINE_NUM" "$COMPACT_LINES" "JSONL所有行应是紧凑单行JSON"
fi

echo "Test 3: Task ID is valid timestamp"
TASK=$(create_test_task "ID验证")
TASK_JSON=$(get_task_by_id "$TASK")
TASK_ID=$(echo "$TASK_JSON" | jq -r '.id')
if echo "$TASK_ID" | grep -qE '^[0-9]+$'; then
    assert_equals "numeric" "numeric" "任务ID应是数字"
else
    assert_equals "numeric" "non-numeric" "任务ID应是数字"
fi

echo "Test 4: All tasks have unique IDs"
IDS=()
for i in {1..5}; do
    ID=$(create_test_task "任务$i")
    IDS+=("$ID")
done

DUPLICATES=false
for i in "${!IDS[@]}"; do
    for j in "${!IDS[@]}"; do
        if [ $i -ne $j ] && [ "${IDS[$i]}" = "${IDS[$j]}" ]; then
            DUPLICATES=true
            break 2
        fi
    done
done

if [ "$DUPLICATES" = false ]; then
    assert_equals "unique" "unique" "所有任务ID应唯一"
else
    assert_equals "unique" "duplicate" "所有任务ID应唯一"
fi

echo "Test 5: Null fields properly stored"
TASK=$(create_test_task "空字段测试")
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "null" "project_id应为null"
assert_json_field "$TASK_JSON" ".context" "null" "context应为null"
assert_json_field "$TASK_JSON" ".completed_at" "null" "completed_at应为null"
assert_json_field "$TASK_JSON" ".completion_note" "null" "completion_note应为null"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
