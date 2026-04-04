#!/bin/bash
# organize-list.sh - List tasks organized by different dimensions

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

LIST_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-list.sh"
CONTEXT_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-context.sh"
PROJECT_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-project.sh"
PRIORITY_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-priority.sh"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Organize - List Management"

info "Test 1: List tasks by context"
TASK1=$(create_test_task "@coding任务1" "active")
TASK2=$(create_test_task "@coding任务2" "active")
TASK3=$(create_test_task "@office任务" "active")
bash "$CONTEXT_SCRIPT" --task-id "$TASK1" --context "@coding" > /dev/null 2>&1
bash "$CONTEXT_SCRIPT" --task-id "$TASK2" --context "@coding" > /dev/null 2>&1
bash "$CONTEXT_SCRIPT" --task-id "$TASK3" --context "@office" > /dev/null 2>&1
RESULT=$(bash "$LIST_SCRIPT" --by-context "@coding" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq -r 'length')
assert_equals "2" "$COUNT" "应返回2个@coding情境的任务"

info "Test 2: List tasks by project"
TASK4=$(create_test_task "项目任务1" "active")
CREATED_RESULT=$(bash "$PROJECT_SCRIPT" --task-id "$TASK4" --create-project "列表测试项目" 2>/dev/null)
PROJECT1=$(echo "$CREATED_RESULT" | jq -r '.task.project_id')
TASK5=$(create_test_task "项目任务2" "active")
bash "$PROJECT_SCRIPT" --task-id "$TASK4" --project-id "$PROJECT1" > /dev/null 2>&1
bash "$PROJECT_SCRIPT" --task-id "$TASK5" --project-id "$PROJECT1" > /dev/null 2>&1
RESULT=$(bash "$LIST_SCRIPT" --by-project "$PROJECT1" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq -r 'length')
assert_equals "2" "$COUNT" "应返回2个指定项目的任务"

info "Test 3: List tasks by priority"
TASK6=$(create_test_task "高优先级任务1" "active")
TASK7=$(create_test_task "高优先级任务2" "active")
bash "$PRIORITY_SCRIPT" --task-id "$TASK6" --priority high > /dev/null 2>&1
bash "$PRIORITY_SCRIPT" --task-id "$TASK7" --priority high > /dev/null 2>&1
RESULT=$(bash "$LIST_SCRIPT" --by-priority high 2>/dev/null)
COUNT=$(echo "$RESULT" | jq -r 'length')
assert_equals "2" "$COUNT" "应返回2个高优先级任务"

info "Test 4: List all contexts"
RESULT=$(bash "$LIST_SCRIPT" --list-contexts 2>/dev/null)
LENGTH=$(echo "$RESULT" | jq -r 'length')
assert_not_equals "0" "$LENGTH" "应返回至少一个情境"
assert_contains "$RESULT" "@coding" "应包含@coding情境"
assert_contains "$RESULT" "@office" "应包含@office情境"

info "Test 5: List all projects"
RESULT=$(bash "$LIST_SCRIPT" --list-projects 2>/dev/null)
LENGTH=$(echo "$RESULT" | jq -r 'length')
assert_not_equals "0" "$LENGTH" "应返回至少一个项目"
assert_contains "$RESULT" "$PROJECT1" "应包含测试项目"

info "Test 6: List by context with status filter"
TASK8=$(create_test_task "waiting状态任务")
bash "$CONTEXT_SCRIPT" --task-id "$TASK8" --context "@test" > /dev/null 2>&1
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK8" --status waiting > /dev/null 2>&1
RESULT=$(bash "$LIST_SCRIPT" --by-context "@test" --status waiting 2>/dev/null)
COUNT=$(echo "$RESULT" | jq -r 'length')
assert_equals "1" "$COUNT" "应返回1个waiting状态的任务"

info "Test 7: Empty result for non-existent context"
RESULT=$(bash "$LIST_SCRIPT" --by-context "@nonexistent" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq -r 'length')
assert_equals "0" "$COUNT" "不存在的情境应返回空数组"

info "Test 8: Empty result for non-existent project"
RESULT=$(bash "$LIST_SCRIPT" --by-project "proj_nonexistent" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq -r 'length')
assert_equals "0" "$COUNT" "不存在的项目应返回空数组"

info "Test 9: Error on no list option specified"
RESULT=$(bash "$LIST_SCRIPT" 2>&1)
assert_contains "$RESULT" "error" "未指定列表选项时应返回错误"

info "Test 10: Valid JSON output"
RESULT=$(bash "$LIST_SCRIPT" --by-context "@coding" 2>/dev/null)
assert_json_valid "$RESULT" "输出应为有效的JSON"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi