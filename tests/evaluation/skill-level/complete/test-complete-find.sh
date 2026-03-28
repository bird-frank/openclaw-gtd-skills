#!/bin/bash
# tests/skill-eval/complete/test-complete-find.sh
# Test task finding/matching functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Task Finding"

TASK1=$(create_test_task "给客户发提案" "active" "high")
TASK2=$(create_test_task "准备客户会议" "active" "medium")
TASK3=$(create_test_task "买牛奶" "active" "low")

echo "Test 1: Find task by keyword"
FOUND=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "客户" --status active --limit 5 2>/dev/null)
assert_contains "$FOUND" "$TASK1" "应找到包含'客户'的任务"
assert_contains "$FOUND" "$TASK2" "应找到包含'客户'的任务"
assert_not_contains "$FOUND" "$TASK3" "不应找到'买牛奶'任务"

echo "Test 2: Exact match query"
FOUND=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "给客户发提案" --status active --limit 1 2>/dev/null)
assert_contains "$FOUND" "$TASK1" "应精确匹配任务"

echo "Test 3: Query all active tasks"
ALL_ACTIVE=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "" --status active --limit 10 2>/dev/null)
assert_contains "$ALL_ACTIVE" "$TASK1" "应返回所有active任务"
assert_contains "$ALL_ACTIVE" "$TASK2" "应返回所有active任务"
assert_contains "$ALL_ACTIVE" "$TASK3" "应返回所有active任务"

echo "Test 4: Empty result for non-matching query"
NOT_FOUND=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "不存在的关键词" --status active --limit 5 2>/dev/null)
# 应该返回空数组或没有匹配结果

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
