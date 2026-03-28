#!/bin/bash
# tests/skill-eval/modify/test-modify-content.sh
# Test task content modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Content Updates"

echo "Test 1: Modify task content"
TASK=$(create_test_task "原始内容")
RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --content "更新后的内容" 2>/dev/null)
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".content" "更新后的内容" "任务内容应更新"

echo "Test 2: raw_input preservation"
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".raw_input" "原始内容" "raw_input应保持不变"

echo "Test 3: updated_at updates on content change"
OLD_UPDATED=$(get_task_field "$TASK" "updated_at")
sleep 1
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --content "再次更新" > /dev/null
NEW_UPDATED=$(get_task_field "$TASK" "updated_at")
if [ "$OLD_UPDATED" != "$NEW_UPDATED" ]; then
    assert_equals "updated" "updated" "updated_at应在内容修改时更新"
else
    assert_equals "updated" "not_updated" "updated_at应在内容修改时更新"
fi

echo "Test 4: Multiple content updates"
TASK2=$(create_test_task "多次修改测试")
for i in {1..3}; do
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --content "版本$i" > /dev/null
done
FINAL_CONTENT=$(get_task_field "$TASK2" "content")
assert_equals "版本3" "$FINAL_CONTENT" "最终内容应为最后一次修改"

echo "Test 5: Content with special characters"
TASK3=$(create_test_task "特殊字符测试")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --content "任务：测试 123 & more!" > /dev/null
CONTENT=$(get_task_field "$TASK3" "content")
assert_equals "任务：测试 123 & more!" "$CONTENT" "特殊字符内容应正确存储"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
