#!/bin/bash
# tests/skill-eval/integration/test-flow-capture-to-complete.sh
# Test complete flow from capture to completion

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Integration - Capture to Complete Flow"

echo "Test 1: Complete task lifecycle"

TASK=$(create_test_task "全流程测试任务")
assert_status_transition "$TASK" "" "unprocessed" "1. Capture: 任务应处于unprocessed状态"

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "unprocessed" "active" "2. Clarify: 状态应流转到active"

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority high > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "high" "3. Modify: 优先级应更新为high"

RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK" --note "全流程完成" 2>/dev/null)
assert_contains "$RESULT" "success" "4. Complete: 应返回成功"
assert_status_transition "$TASK" "active" "completed" "4. Complete: 状态应为completed"

COMPLETED_AT=$(get_task_field "$TASK" "completed_at")
assert_not_empty "$COMPLETED_AT" "5. Verify: 应有completed_at时间戳"
COMPLETION_NOTE=$(get_task_field "$TASK" "completion_note")
assert_equals "全流程完成" "$COMPLETION_NOTE" "5. Verify: 完成备注应正确"

echo "Test 2: Project-based task lifecycle"

PROJECT=$(create_test_project "销售跟进")
TASK=$(create_test_task "给客户发邮件" "unprocessed" "high" "null" "$PROJECT")

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK" > /dev/null

PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
assert_contains "$PROGRESS" "completed_tasks" "项目进度应包含completed_tasks"

echo "Test 3: Multi-task project workflow"
PROJECT2=$(create_test_project "网站开发")

for i in {1..3}; do
    T=$(create_test_task "开发任务$i" "unprocessed" "medium" "null" "$PROJECT2")
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$T" --status active > /dev/null
    
    if [ $i -le 2 ]; then
        bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$T" > /dev/null
    fi
done

PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT2" 2>/dev/null)
assert_contains "$PROGRESS" '"total_tasks": 3' "项目应包含3个任务" || true
assert_contains "$PROGRESS" '"completed_tasks": 2' "项目应有2个已完成任务" || true

echo "Test 4: Status flow verification"
FLOW_TASK=$(create_test_task "流程验证")
FLOW=("unprocessed" "clarifying" "active" "waiting" "active" "completed")

for ((i=0; i<${#FLOW[@]}-1; i++)); do
    FROM="${FLOW[$i]}"
    TO="${FLOW[$((i+1))]}"
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$FLOW_TASK" --status "$TO" > /dev/null
    assert_status_transition "$FLOW_TASK" "$FROM" "$TO" "应支持 $FROM → $TO"
done

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
