#!/bin/bash
# test-interoperability-organize-gtdcommon.sh
# 验证 organize 脚本与 gtd-common 脚本的数据互操作性

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

ORGANIZE_DIR="$SKILLS_DIR/gtd-clarify/scripts"
COMMON_DIR="$SKILLS_DIR/gtd-common/scripts"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Integration - Organize & gtd-common Interoperability"

info "Test 1: organize-context 设置的情境可被 query-tasks --context 过滤"
TASK1=$(create_test_task "互操作情境测试" "active")
bash "$ORGANIZE_DIR/organize-context.sh" --task-id "$TASK1" --context "@office" > /dev/null 2>&1
RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --context "@office" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "1" "$COUNT" "query-tasks 应能过滤出 organize-context 设置的情境"
TASK_ID_RESULT=$(echo "$RESULT" | jq -r '.[0].id')
assert_equals "$TASK1" "$TASK_ID_RESULT" "返回的任务ID应一致"

info "Test 2: organize-priority 设置的优先级可被 query-tasks --priority 过滤"
TASK2=$(create_test_task "互操作优先级测试" "active")
bash "$ORGANIZE_DIR/organize-priority.sh" --task-id "$TASK2" --priority high > /dev/null 2>&1
RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --priority high 2>/dev/null)
COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "1" "$COUNT" "query-tasks 应能过滤出 organize-priority 设置的高优先级任务"

info "Test 3: organize-due-date 设置的截止日期可被 query-tasks --today/--due-before 过滤"
TASK3=$(create_test_task "互操作截止日期测试" "active")
TODAY=$(date +%Y-%m-%d)
bash "$ORGANIZE_DIR/organize-due-date.sh" --task-id "$TASK3" --date "$TODAY" > /dev/null 2>&1
RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --today 2>/dev/null)
COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "1" "$COUNT" "query-tasks --today 应能过滤出 organize-due-date 设置的今天截止任务"
FUTURE="9999-12-31"
RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --due-before "$FUTURE" 2>/dev/null)
assert_contains "$RESULT" "$TASK3" "query-tasks --due-before 应包含 organize-due-date 设置的任务"

info "Test 4: organize-project --create-project 创建的项目可被 query-projects 读取"
TASK4=$(create_test_task "互操作项目测试" "active")
CREATED=$(bash "$ORGANIZE_DIR/organize-project.sh" --task-id "$TASK4" --create-project "互操作项目" 2>/dev/null)
PROJECT_ID=$(echo "$CREATED" | jq -r '.task.project_id')
RESULT=$(bash "$COMMON_DIR/query-projects.sh" --id "$PROJECT_ID" 2>/dev/null)
PROJECT_NAME=$(echo "$RESULT" | jq -r '.[0].name')
assert_equals "互操作项目" "$PROJECT_NAME" "query-projects 应能读取 organize-project 创建的项目"

info "Test 5: organize-project 关联的项目可被 query-tasks --project 过滤"
RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --project "$PROJECT_ID" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "1" "$COUNT" "query-tasks --project 应能过滤出 organize-project 关联的项目任务"

info "Test 6: gtd-common/update-task.sh 修改的字段可被 organize-list.sh 读取"
TASK5=$(create_test_task "update-to-organize-list 测试" "active")
bash "$COMMON_DIR/update-task.sh" --id "$TASK5" --context "@coding" --priority high --project "$PROJECT_ID" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_DIR/organize-list.sh" --by-context "@coding" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "1" "$COUNT" "organize-list --by-context 应能读取 update-task 设置的 context"
RESULT=$(bash "$ORGANIZE_DIR/organize-list.sh" --by-priority high 2>/dev/null)
assert_contains "$RESULT" "$TASK5" "organize-list --by-priority 返回结果中应包含 update-task 设置的任务"
RESULT=$(bash "$ORGANIZE_DIR/organize-list.sh" --by-project "$PROJECT_ID" 2>/dev/null)
COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "2" "$COUNT" "organize-list --by-project 应能读取 update-task 设置的 project"

info "Test 7: organize-batch 批量设置的字段可被 query-tasks 复合查询"
TASK6=$(create_test_task "批量互操作1" "active")
TASK7=$(create_test_task "批量互操作2" "active")
TASK_IDS="$TASK6,$TASK7"
bash "$ORGANIZE_DIR/organize-batch.sh" --action set-context --context "@home" --task-ids "$TASK_IDS" > /dev/null 2>&1
bash "$ORGANIZE_DIR/organize-batch.sh" --action set-priority --priority low --task-ids "$TASK_IDS" > /dev/null 2>&1
RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --context "@home" --priority low 2>/dev/null)
COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "2" "$COUNT" "query-tasks 复合查询应能读取 organize-batch 批量设置的字段"

info "Test 8: query-tasks --with-tasks 可读取 organize-project 创建项目中的任务"
RESULT=$(bash "$COMMON_DIR/query-projects.sh" --id "$PROJECT_ID" --with-tasks 2>/dev/null)
TASK_COUNT=$(echo "$RESULT" | jq -r '.[0].task_count')
assert_equals "2" "$TASK_COUNT" "query-projects --with-tasks 应正确统计 organize-project 关联的任务数"

info "Test 9: gtd-common/delete-task.sh 删除后 organize-list.sh 不再返回"
TASK8=$(create_test_task "删除互操作测试" "active")
bash "$ORGANIZE_DIR/organize-context.sh" --task-id "$TASK8" --context "@deleted" > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_DIR/organize-list.sh" --by-context "@deleted" 2>/dev/null)
BEFORE_COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "1" "$BEFORE_COUNT" "删除前 organize-list 应返回该任务"
bash "$COMMON_DIR/delete-task.sh" --id "$TASK8" --force > /dev/null 2>&1
RESULT=$(bash "$ORGANIZE_DIR/organize-list.sh" --by-context "@deleted" 2>/dev/null)
AFTER_COUNT=$(echo "$RESULT" | jq 'length')
assert_equals "0" "$AFTER_COUNT" "delete-task 删除后 organize-list 不应再返回该任务"

info "Test 10: 交替修改同一任务，最终数据一致"
TASK9=$(create_test_task "交替修改测试" "active")
bash "$ORGANIZE_DIR/organize-context.sh" --task-id "$TASK9" --context "@coding" > /dev/null 2>&1
bash "$COMMON_DIR/update-task.sh" --id "$TASK9" --priority high > /dev/null 2>&1
bash "$ORGANIZE_DIR/organize-due-date.sh" --task-id "$TASK9" --relative tomorrow > /dev/null 2>&1
bash "$COMMON_DIR/update-task.sh" --id "$TASK9" --status waiting > /dev/null 2>&1
bash "$ORGANIZE_DIR/organize-tags.sh" --task-id "$TASK9" --add "互操作标签" > /dev/null 2>&1

RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --id "$TASK9" 2>/dev/null)
FINAL_CONTEXT=$(echo "$RESULT" | jq -r '.[0].context')
FINAL_PRIORITY=$(echo "$RESULT" | jq -r '.[0].priority')
FINAL_STATUS=$(echo "$RESULT" | jq -r '.[0].status')
FINAL_TAGS=$(echo "$RESULT" | jq -r '.[0].tags | join(",")')
assert_equals "@coding" "$FINAL_CONTEXT" "交替修改后 context 应保持正确"
assert_equals "high" "$FINAL_PRIORITY" "交替修改后 priority 应保持正确"
assert_equals "waiting" "$FINAL_STATUS" "交替修改后 status 应保持正确"
assert_equals "互操作标签" "$FINAL_TAGS" "交替修改后 tags 应保持正确"
assert_not_empty "$(echo "$RESULT" | jq -r '.[0].due_date')" "交替修改后 due_date 应存在"

info "Test 11: organize-list --list-projects 与 query-projects --count 结果一致"
RESULT1=$(bash "$ORGANIZE_DIR/organize-list.sh" --list-projects 2>/dev/null)
COUNT1=$(echo "$RESULT1" | jq 'length')
RESULT2=$(bash "$COMMON_DIR/query-projects.sh" --format count 2>/dev/null)
COUNT2=$(echo "$RESULT2")
assert_equals "$COUNT1" "$COUNT2" "organize-list 与 query-projects 的项目数量应一致"

info "Test 12: organize-tags 添加的标签可被 query-tasks --id 读取"
TASK10=$(create_test_task "标签读取测试任务" "active")
bash "$ORGANIZE_DIR/organize-tags.sh" --task-id "$TASK10" --add "gtd-common-互操作" > /dev/null 2>&1
RESULT=$(bash "$COMMON_DIR/query-tasks.sh" --id "$TASK10" 2>/dev/null)
FINAL_TAGS=$(echo "$RESULT" | jq -r '.[0].tags | join(",")')
assert_equals "gtd-common-互操作" "$FINAL_TAGS" "query-tasks --id 应能读取 organize-tags 添加的标签"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi