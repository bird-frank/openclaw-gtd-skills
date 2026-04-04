#!/bin/bash
# organize-project.sh - Associate task with project or create new project

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

ORGANIZE_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-project.sh"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Organize - Project Association"

info "Test 1: Associate task with existing project"
TASK1=$(create_test_task "项目任务")
CREATED_RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK1" --create-project "测试项目" 2>/dev/null)
PROJECT1=$(echo "$CREATED_RESULT" | jq -r '.task.project_id')
TASK2=$(create_test_task "另一个项目任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK2" --project-id "$PROJECT1" 2>/dev/null)
PROJECT_ID=$(echo "$RESULT" | jq -r '.task.project_id')
assert_equals "$PROJECT1" "$PROJECT_ID" "应成功关联到现有项目"

info "Test 2: Create new project and associate"
TASK2=$(create_test_task "新项目任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK2" --create-project "新项目" 2>/dev/null)
PROJECT_ID=$(echo "$RESULT" | jq -r '.task.project_id')
assert_equals "proj_新项目" "$PROJECT_ID" "应创建新项目并关联"

info "Test 3: Remove project association"
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK2" --remove 2>/dev/null)
PROJECT_ID=$(echo "$RESULT" | jq -r '.task.project_id')
assert_equals "null" "$PROJECT_ID" "应成功移除项目关联"

info "Test 4: Change project association"
TASK3=$(create_test_task "切换项目任务")
CREATED_RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK3" --create-project "另一个项目" 2>/dev/null)
PROJECT2=$(echo "$CREATED_RESULT" | jq -r '.task.project_id')
TASK4=$(create_test_task "再一个项目任务")
bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --project-id "$PROJECT1" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --project-id "$PROJECT2" 2>/dev/null)
PROJECT_ID=$(echo "$RESULT" | jq -r '.task.project_id')
assert_equals "$PROJECT2" "$PROJECT_ID" "应成功更改项目关联"

info "Test 5: Error on non-existent project"
TASK4=$(create_test_task "错误测试任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK4" --project-id "proj_nonexistent" 2>&1)
assert_contains "$RESULT" "error" "项目不存在时应返回错误"

info "Test 6: Error on missing task-id"
RESULT=$(bash "$ORGANIZE_SCRIPT" --project-id "$PROJECT1" 2>&1)
assert_contains "$RESULT" "error" "缺少task-id时应返回错误"

info "Test 7: Error when multiple actions specified"
TASK5=$(create_test_task "错误测试")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK5" --project-id "$PROJECT1" --create-project "新" 2>&1)
assert_contains "$RESULT" "error" "同时指定多个操作时应返回错误"

info "Test 8: Project ID normalization"
TASK6=$(create_test_task "大写项目任务")
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK6" --create-project "My New Project" 2>/dev/null)
PROJECT_ID=$(echo "$RESULT" | jq -r '.task.project_id')
assert_equals "proj_my_new_project" "$PROJECT_ID" "项目ID应被规范化"

info "Test 9: updated_at timestamp is updated"
TASK7=$(create_test_task "时间戳测试")
OLD_UPDATED=$(get_task_field "$TASK7" "updated_at")
sleep 1
RESULT=$(bash "$ORGANIZE_SCRIPT" --task-id "$TASK7" --project-id "$PROJECT1" 2>/dev/null)
NEW_UPDATED=$(echo "$RESULT" | jq -r '.task.updated_at')
assert_not_equals "$OLD_UPDATED" "$NEW_UPDATED" "updated_at应在关联项目时更新"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi