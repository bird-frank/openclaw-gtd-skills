#!/bin/bash
# organize-batch.sh - Batch organize multiple tasks

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

BATCH_SCRIPT="$SKILLS_DIR/gtd-clarify/scripts/organize-batch.sh"

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

setup_eval_env
start_suite "Organize - Batch Operations"

info "Test 1: Batch set context"
TASK1=$(create_test_task "批量任务1")
TASK2=$(create_test_task "批量任务2")
TASK3=$(create_test_task "批量任务3")
TASK_IDS="$TASK1,$TASK2,$TASK3"
RESULT=$(bash "$BATCH_SCRIPT" --action set-context --context "@office" --task-ids "$TASK_IDS" 2>/dev/null)
SUCCESS=$(echo "$RESULT" | jq -r '.success')
SUCCEEDED=$(echo "$RESULT" | jq -r '.succeeded')
TOTAL=$(echo "$RESULT" | jq -r '.total')
assert_equals "true" "$SUCCESS" "批量设置情境应成功"
assert_equals "3" "$SUCCEEDED" "应成功处理3个任务"
assert_equals "3" "$TOTAL" "总计任务数应为3"

info "Test 2: Batch set project"
TASK4=$(create_test_task "批量项目任务1")
TASK5=$(create_test_task "批量项目任务2")
CREATED_RESULT=$(bash "$SKILLS_DIR/gtd-clarify/scripts/organize-project.sh" --task-id "$TASK4" --create-project "批量测试项目" 2>/dev/null)
PROJECT1=$(echo "$CREATED_RESULT" | jq -r '.task.project_id')
TASK_IDS="$TASK4,$TASK5"
RESULT=$(bash "$BATCH_SCRIPT" --action set-project --project-id "$PROJECT1" --task-ids "$TASK_IDS" 2>/dev/null)
SUCCEEDED=$(echo "$RESULT" | jq -r '.succeeded')
assert_equals "2" "$SUCCEEDED" "应成功关联2个任务到项目"

info "Test 3: Batch set priority"
TASK6=$(create_test_task "批量优先级任务1")
TASK7=$(create_test_task "批量优先级任务2")
TASK8=$(create_test_task "批量优先级任务3")
TASK_IDS="$TASK6,$TASK7,$TASK8"
RESULT=$(bash "$BATCH_SCRIPT" --action set-priority --priority high --task-ids "$TASK_IDS" 2>/dev/null)
SUCCEEDED=$(echo "$RESULT" | jq -r '.succeeded')
FAILED_IDS=$(echo "$RESULT" | jq -r '.failed_ids')
assert_equals "3" "$SUCCEEDED" "应成功设置3个任务的优先级"
assert_equals "" "$FAILED_IDS" "不应有失败的任务"

info "Test 4: Handle non-existent task in batch"
TASK9=$(create_test_task "存在的批量任务")
TASK_IDS="$TASK9,nonexistent123"
RESULT=$(bash "$BATCH_SCRIPT" --action set-context --context "@home" --task-ids "$TASK_IDS" 2>/dev/null)
SUCCEEDED=$(echo "$RESULT" | jq -r '.succeeded')
FAILED_IDS=$(echo "$RESULT" | jq -r '.failed_ids')
assert_equals "1" "$SUCCEEDED" "应成功处理1个任务"
assert_contains "$FAILED_IDS" "nonexistent123" "失败的任务ID应被记录"

info "Test 5: Error on missing action"
TASK10=$(create_test_task "无操作任务")
RESULT=$(bash "$BATCH_SCRIPT" --task-ids "$TASK10" 2>&1)
assert_contains "$RESULT" "error" "缺少action时应返回错误"

info "Test 6: Error on missing task-ids"
RESULT=$(bash "$BATCH_SCRIPT" --action set-context --context "@home" 2>&1)
assert_contains "$RESULT" "error" "缺少task-ids时应返回错误"

info "Test 7: Error on invalid action"
TASK11=$(create_test_task "无效操作任务")
RESULT=$(bash "$BATCH_SCRIPT" --action invalid-action --task-ids "$TASK11" 2>&1)
assert_contains "$RESULT" "error" "无效action应返回错误"

info "Test 8: Error on missing context for set-context"
TASK12=$(create_test_task "缺少情境任务")
RESULT=$(bash "$BATCH_SCRIPT" --action set-context --task-ids "$TASK12" 2>&1)
assert_contains "$RESULT" "error" "set-context缺少context时应返回错误"

info "Test 9: Error on missing project-id for set-project"
TASK13=$(create_test_task "缺少项目任务")
RESULT=$(bash "$BATCH_SCRIPT" --action set-project --task-ids "$TASK13" 2>&1)
assert_contains "$RESULT" "error" "set-project缺少project-id时应返回错误"

info "Test 10: Error on missing priority for set-priority"
TASK14=$(create_test_task "缺少优先级任务")
RESULT=$(bash "$BATCH_SCRIPT" --action set-priority --task-ids "$TASK14" 2>&1)
assert_contains "$RESULT" "error" "set-priority缺少priority时应返回错误"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi