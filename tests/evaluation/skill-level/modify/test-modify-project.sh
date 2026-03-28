#!/bin/bash
# tests/skill-eval/modify/test-modify-project.sh
# Test project association modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Project Association"

PROJECT1=$(create_test_project "项目A")
PROJECT2=$(create_test_project "项目B")

echo "Test 1: Associate task with project"
TASK=$(create_test_task "项目任务")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project "$PROJECT1" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "$PROJECT1" "任务应关联到项目A"

echo "Test 2: Switch to another project"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project "$PROJECT2" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "$PROJECT2" "任务应切换到项目B"

echo "Test 3: Remove project association"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "null" "项目关联应被移除"

echo "Test 4: Multiple tasks project statistics"
TASK1=$(create_test_task "项目A任务1" "active" "medium" "null" "$PROJECT1")
TASK2=$(create_test_task "项目A任务2" "active" "medium" "null" "$PROJECT1")
TASK3=$(create_test_task "项目A任务3" "active" "medium" "null" "$PROJECT1")
PROJECT_A_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT1" --format count 2>/dev/null)
assert_equals "3" "$PROJECT_A_COUNT" "项目A应有3个任务"

echo "Test 5: Move task between projects"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK1" --project "$PROJECT2" > /dev/null
PROJECT_A_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT1" --format count 2>/dev/null)
PROJECT_B_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT2" --format count 2>/dev/null)
assert_equals "2" "$PROJECT_A_COUNT" "项目A应减少为2个任务"
assert_equals "1" "$PROJECT_B_COUNT" "项目B应有1个任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
