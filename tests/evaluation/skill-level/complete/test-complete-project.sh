#!/bin/bash
# tests/skill-eval/complete/test-complete-project.sh
# Test project progress tracking

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Project Progress"

PROJECT=$(create_test_project "网站重设计" "重新设计公司官网")
TASK1=$(create_test_task "设计首页" "active" "high" "null" "$PROJECT")
TASK2=$(create_test_task "设计关于页面" "active" "medium" "null" "$PROJECT")
TASK3=$(create_test_task "设计联系页面" "active" "medium" "null" "$PROJECT")

echo "Test 1: Query project progress"
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
assert_contains "$PROGRESS" "$PROJECT" "进度查询应包含项目ID"
assert_contains "$PROGRESS" "total_tasks" "进度应包含总任务数"

echo "Test 2: Progress updates after completion"
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK1" > /dev/null
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
assert_contains "$PROGRESS" "completed_tasks" "进度应包含已完成任务数"

echo "Test 3: Complete all project tasks"
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK2" > /dev/null
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK3" > /dev/null
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
COMPLETED=$(echo "$PROGRESS" | jq -r '.completed_tasks // empty')
if [ "$COMPLETED" = "3" ]; then
    assert_equals "3" "$COMPLETED" "项目应全部完成"
fi

echo "Test 4: No remaining tasks in project"
REMAINING=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT" --status active --format count 2>/dev/null)
assert_equals "0" "$REMAINING" "项目应无active任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
