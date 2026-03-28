#!/bin/bash
# tests/skill-eval/clarify/test-clarify-project.sh
# Test project decomposition in clarify phase

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Clarify - Project Decomposition"

echo "Test 1: Create project"
PROJECT_ID=$(create_test_project "测试项目" "项目目标描述")
assert_contains "$PROJECT_ID" "proj_" "项目ID应有proj_前缀"

echo "Test 2: Associate task with project"
TASK=$(create_test_task "项目任务")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project "$PROJECT_ID" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "$PROJECT_ID" "任务应正确关联到项目"

echo "Test 3: Query tasks by project"
PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT_ID" --format count 2>/dev/null)
assert_equals "1" "$PROJECT_TASKS" "应查询到1个项目任务"

echo "Test 4: Multiple tasks in same project"
TASK2=$(create_test_task "项目任务2")
TASK3=$(create_test_task "项目任务3")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --project "$PROJECT_ID" > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --project "$PROJECT_ID" > /dev/null
PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT_ID" --format count 2>/dev/null)
assert_equals "3" "$PROJECT_TASKS" "项目应包含3个任务"

echo "Test 5: Remove project association"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "null" "项目关联应被取消"

echo "Test 6: Project task count after removal"
PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT_ID" --format count 2>/dev/null)
assert_equals "2" "$PROJECT_TASKS" "移除后项目应包含2个任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
