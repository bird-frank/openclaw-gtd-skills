#!/bin/bash
# tests/skill-eval/capture/test-capture-priority.sh
# Test priority handling in capture

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Priority Levels"

echo "Test 1: High priority task"
TASK_HIGH=$(create_test_task "高优先级任务" "unprocessed" "high")
TASK_JSON=$(get_task_by_id "$TASK_HIGH")
assert_json_field "$TASK_JSON" ".priority" "high" "高优先级应正确存储"

echo "Test 2: Medium priority task"
TASK_MEDIUM=$(create_test_task "中优先级任务" "unprocessed" "medium")
TASK_JSON=$(get_task_by_id "$TASK_MEDIUM")
assert_json_field "$TASK_JSON" ".priority" "medium" "中优先级应正确存储"

echo "Test 3: Low priority task"
TASK_LOW=$(create_test_task "低优先级任务" "unprocessed" "low")
TASK_JSON=$(get_task_by_id "$TASK_LOW")
assert_json_field "$TASK_JSON" ".priority" "low" "低优先级应正确存储"

echo "Test 4: Query by priority"
HIGH_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --priority high --format count 2>/dev/null)
assert_equals "1" "$HIGH_COUNT" "应查询到1个高优先级任务"

MEDIUM_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --priority medium --format count 2>/dev/null)
assert_equals "1" "$MEDIUM_COUNT" "应查询到1个中优先级任务"

LOW_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --priority low --format count 2>/dev/null)
assert_equals "1" "$LOW_COUNT" "应查询到1个低优先级任务"

echo "Test 5: All priorities in storage"
TOTAL=$(get_task_count)
assert_equals "3" "$TOTAL" "总共应创建3个任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
