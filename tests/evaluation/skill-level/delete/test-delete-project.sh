#!/bin/bash
# tests/skill-eval/delete/test-delete-project.sh
# Test project deletion operations

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Delete - Project Deletion"

echo "Test 1: Create and delete project"
PROJECT=$(create_test_project "待删除项目")
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null

echo "Test 2: Project deletion preserves tasks"
PROJECT=$(create_test_project "保留任务项目")
TASK=$(create_test_task "项目关联任务" "active" "medium" "null" "$PROJECT")
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
if [ -n "$TASK_JSON" ] && [ "$TASK_JSON" != "null" ]; then
    assert_equals "preserved" "preserved" "项目删除后任务应保留"
else
    assert_equals "preserved" "deleted" "项目删除后任务应保留"
fi

echo "Test 3: Orphan task after project deletion"
PROJECT=$(create_test_project "临时项目")
TASK=$(create_test_task "孤儿任务" "active" "medium" "null" "$PROJECT")
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
PROJECT_ID=$(echo "$TASK_JSON" | jq -r '.project_id')
assert_equals "$PROJECT" "$PROJECT_ID" "孤儿任务应保持原project_id引用"

echo "Test 4: Clean up orphan tasks"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "null" "孤儿任务应被重新分配"

echo "Test 5: Multiple projects deletion"
for i in {1..3}; do
    PROJ=$(create_test_project "项目$i")
    bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJ" --force > /dev/null
done

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
