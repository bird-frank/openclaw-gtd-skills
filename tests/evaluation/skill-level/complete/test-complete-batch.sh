#!/bin/bash
# tests/skill-eval/complete/test-complete-batch.sh
# Test batch completion functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Batch Operations"

TASK1=$(create_test_task "批量任务1" "active")
TASK2=$(create_test_task "批量任务2" "active")
TASK3=$(create_test_task "批量任务3" "active")

echo "Test 1: Batch complete tasks"
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-batch.sh" --ids "$TASK1,$TASK2,$TASK3" 2>/dev/null)
assert_contains "$RESULT" "success" "批量完成应返回成功"

echo "Test 2: Verify all tasks completed"
for TASK in "$TASK1" "$TASK2" "$TASK3"; do
    TASK_JSON=$(get_task_by_id "$TASK")
    STATUS=$(echo "$TASK_JSON" | jq -r '.status')
    if [ "$STATUS" = "completed" ]; then
        assert_equals "completed" "$STATUS" "任务 $TASK 应标记为completed"
    else
        assert_equals "completed" "$STATUS" "任务 $TASK 应标记为completed"
    fi
done

echo "Test 3: Batch archive"
TASK4=$(create_test_task "批量归档1" "active")
TASK5=$(create_test_task "批量归档2" "active")
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-batch.sh" --ids "$TASK4,$TASK5" --archive 2>/dev/null)
assert_contains "$RESULT" "success" "批量归档应返回成功"

echo "Test 4: Completion statistics"
STATS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-completion-stats.sh" --period today 2>/dev/null)
assert_contains "$STATS" "completed_count" "统计应包含completed_count"

echo "Test 5: Total completed count"
COMPLETED_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status completed --format count 2>/dev/null)
assert_equals "5" "$COMPLETED_COUNT" "应完成5个任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
