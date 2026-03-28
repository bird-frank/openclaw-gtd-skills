#!/bin/bash
# tests/skill-eval/modify/test-modify-priority.sh
# Test priority modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Priority Updates"

echo "Test 1: Priority transitions"
TASK=$(create_test_task "优先级测试" "active" "low")

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority medium > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "medium" "优先级应更新为medium"

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority high > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "high" "优先级应更新为high"

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority low > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "low" "优先级应更新为low"

echo "Test 2: Query after priority change"
HIGH_TASK=$(create_test_task "高优先级任务" "active" "high")
MEDIUM_TASK=$(create_test_task "中优先级任务" "active" "medium")

HIGH_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --priority high --format count 2>/dev/null)
assert_equals "1" "$HIGH_COUNT" "应查询到1个高优先级任务"

LOW_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --priority low --format count 2>/dev/null)
assert_equals "1" "$LOW_COUNT" "应查询到1个低优先级任务"

echo "Test 3: Priority cycle"
TASK2=$(create_test_task "循环测试" "active" "medium")
for p in high low medium high; do
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --priority "$p" > /dev/null
    CURRENT=$(get_task_field "$TASK2" "priority")
    assert_equals "$p" "$CURRENT" "优先级应正确更新为$p"
done

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
