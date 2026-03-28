#!/bin/bash
# tests/skill-eval/delete/test-delete-cascade.sh
# Test cascade deletion scenarios

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Delete - Cascade Scenarios"

echo "Test 1: Delete project with multiple tasks"
PROJECT=$(create_test_project "多任务项目")
for i in {1..5}; do
    create_test_task "项目任务$i" "active" "medium" "null" "$PROJECT" > /dev/null
done
PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT" --format count 2>/dev/null)
assert_equals "5" "$PROJECT_TASKS" "项目应有5个任务"

bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null

ALL_TASKS=$(get_task_count)
assert_equals "5" "$ALL_TASKS" "项目删除后5个任务应仍然存在"

echo "Test 2: Orphan task data integrity"
PROJECT=$(create_test_project "完整性测试项目")
TASK=$(create_test_task "完整性测试任务" "active" "high" "2024-12-31T23:59:59" "$PROJECT")
ORIGINAL_JSON=$(get_task_by_id "$TASK")
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")

assert_json_field "$TASK_JSON" ".id" "$(echo "$ORIGINAL_JSON" | jq -r '.id')" "ID应保持不变"
assert_json_field "$TASK_JSON" ".content" "$(echo "$ORIGINAL_JSON" | jq -r '.content')" "内容应保持不变"
assert_json_field "$TASK_JSON" ".status" "$(echo "$ORIGINAL_JSON" | jq -r '.status')" "状态应保持不变"
assert_json_field "$TASK_JSON" ".priority" "$(echo "$ORIGINAL_JSON" | jq -r '.priority')" "优先级应保持不变"

echo "Test 3: Task deletion doesn't affect other tasks"
TASK1=$(create_test_task "保留任务1")
TASK2=$(create_test_task "保留任务2")
TASK3=$(create_test_task "删除任务")
INITIAL_COUNT=$(get_task_count)

bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK3" --force > /dev/null

TASK1_JSON=$(get_task_by_id "$TASK1")
TASK2_JSON=$(get_task_by_id "$TASK2")
assert_not_empty "$TASK1_JSON" "其他任务不应受影响"
assert_not_empty "$TASK2_JSON" "其他任务不应受影响"

echo "Test 4: Mixed operations"
PROJECT=$(create_test_project "混合测试项目")
for i in {1..3}; do
    create_test_task "混合任务$i" "active" "medium" "null" "$PROJECT" > /dev/null
done

DELETE_TASK=$(create_test_task "待删除" "active" "medium" "null" "$PROJECT")
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$DELETE_TASK" --force > /dev/null

PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT" --format count 2>/dev/null)
assert_equals "3" "$PROJECT_TASKS" "删除后项目应有3个任务"

bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null
REMAINING=$(get_task_count)
assert_equals "5" "$REMAINING" "最终应有5个任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
