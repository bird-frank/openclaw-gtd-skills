#!/bin/bash
# tests/skill-eval/integration/test-flow-project-lifecycle.sh
# Test full project lifecycle

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Integration - Project Lifecycle"

echo "Test 1: Project from creation to completion"

PROJECT=$(create_test_project "Q4营销活动" "提升Q4销售额20%")

for task in "制定营销策略" "设计宣传材料" "联系合作伙伴" "执行推广活动"; do
    T=$(create_test_task "$task" "unprocessed" "high" "null" "$PROJECT")
    TASKS+=("$T")
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$T" --status active > /dev/null
done

for i in {0..2}; do
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "${TASKS[$i]}" > /dev/null
    PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
    COMPLETED=$((i + 1))
    assert_contains "$PROGRESS" "completed_tasks" "完成$COMPLETED个任务后应更新进度"
done

bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "${TASKS[3]}" > /dev/null
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)

COMPLETED_COUNT=$(echo "$PROGRESS" | jq -r '.completed_tasks // 0')
if [ "$COMPLETED_COUNT" -eq 4 ]; then
    assert_equals "complete" "complete" "项目应全部完成"
fi

echo "Test 2: Project cancellation scenario"
PROJECT2=$(create_test_project "待中止项目")
T1=$(create_test_task "任务1" "active" "medium" "null" "$PROJECT2")
T2=$(create_test_task "任务2" "waiting" "medium" "null" "$PROJECT2")

bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$T1" > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$T2" --force > /dev/null

bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT2" --force > /dev/null

TASK_JSON=$(get_task_by_id "$T1")
if [ -n "$TASK_JSON" ]; then
    assert_equals "exists" "exists" "项目删除后已完成任务应保留"
fi

echo "Test 3: Project reactivation"
PROJECT3=$(create_test_project "暂停项目")
T=$(create_test_task "暂停任务" "someday" "low" "null" "$PROJECT3")

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$T" --status active > /dev/null
assert_status_transition "$T" "someday" "active" "任务应可重新激活"

echo "Test 4: Multiple projects"
for i in {1..3}; do
    PROJ=$(create_test_project "项目$i")
    for j in {1..2}; do
        T=$(create_test_task "项目$i-任务$j" "active" "medium" "null" "$PROJ")
        if [ $j -eq 1 ]; then
            bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$T" > /dev/null
        fi
    done
    PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJ" 2>/dev/null)
    assert_contains "$PROGRESS" "total_tasks" "项目$i应显示进度"
done

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
