#!/bin/bash
# organize-tags.sh - Add or remove tags for a task

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

ORGANIZE_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-tags.sh"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Organize - Tags Management"

info "Test 1: Add single tag"
TASK1=$(create_test_task "带标签任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --add "重要" 2>/dev/null)
TAGS=$(echo "$RESULT" | jq -r '.task.tags | join(",")')
assert_equals "重要" "$TAGS" "应成功添加单个标签"

info "Test 2: Add multiple tags"
TASK2=$(create_test_task "多标签任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK2" --add "紧急,客户,需要研究" 2>/dev/null)
TAGS_COUNT=$(echo "$RESULT" | jq -r '.task.tags | length')
assert_equals "3" "$TAGS_COUNT" "应成功添加多个标签"

info "Test 3: Remove a tag"
TASK3=$(create_test_task "移除标签任务")
bash "$ORGANIZE_SCRIPT" --task-id "$TASK3" --add "标签1,标签2,标签3" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK3" --remove "标签2" 2>/dev/null)
TAGS=$(echo "$RESULT" | jq -r '.task.tags | join(",")')
assert_not_contains "$TAGS" "标签2" "应成功移除指定标签"
assert_contains "$TAGS" "标签1" "其他标签应保留"
assert_contains "$TAGS" "标签3" "其他标签应保留"

info "Test 4: Add and remove tags simultaneously"
TASK4=$(create_test_task "同时操作标签任务")
bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --add "旧标签" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --add "新标签" --remove "旧标签" 2>/dev/null)
TAGS=$(echo "$RESULT" | jq -r '.task.tags | join(",")')
assert_equals "新标签" "$TAGS" "应成功添加新标签并移除旧标签"

info "Test 5: Prevent duplicate tags"
TASK5=$(create_test_task "重复标签任务")
bash "$ORGANIZE_SCRIPT" --task-id "$TASK5" --add "标签A" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK5" --add "标签A" 2>/dev/null)
TAGS_COUNT=$(echo "$RESULT" | jq -r '.task.tags | length')
assert_equals "1" "$TAGS_COUNT" "不应添加重复标签"

info "Test 6: Error on missing task-id"
RESULT=$(bash "$ORGANIZE_SCRIPT" --add "标签" 2>&1)
assert_contains "$RESULT" "error" "缺少task-id时应返回错误"

info "Test 7: Error when neither add nor remove is specified"
TASK6=$(create_test_task "缺少操作任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK6" 2>&1)
assert_contains "$RESULT" "error" "缺少add和remove时应返回错误"

info "Test 8: Error on non-existent task"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "nonexistent" --add "标签" 2>&1)
assert_contains "$RESULT" "error" "任务不存在时应返回错误"

info "Test 9: Remove non-existent tag should succeed"
TASK7=$(create_test_task "移除不存在标签任务")
bash "$ORGANIZE_SCRIPT" --task-id "$TASK7" --add "标签A" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK7" --remove "不存在的标签" 2>/dev/null)
SUCCESS=$(echo "$RESULT" | jq -r '.success')
assert_equals "true" "$SUCCESS" "移除不存在的标签应成功"

info "Test 10: updated_at timestamp is updated"
TASK8=$(create_test_task "时间戳测试")
OLD_UPDATED=$(get_task_field "$TASK8" "updated_at")
sleep 1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK8" --add "标签" 2>/dev/null)
NEW_UPDATED=$(echo "$RESULT" | jq -r '.task.updated_at')
assert_not_equals "$OLD_UPDATED" "$NEW_UPDATED" "updated_at应在添加标签时更新"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi