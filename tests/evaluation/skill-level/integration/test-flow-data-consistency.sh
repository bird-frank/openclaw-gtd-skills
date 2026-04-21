#!/bin/bash
# tests/skill-eval/integration/test-flow-data-consistency.sh
# Test data consistency across all operations

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Integration - Data Consistency"

echo "Test 1: Field integrity across operations"

PROJECT=$(create_test_project "一致性测试项目")
TASK=$(create_test_task "完整性测试" "unprocessed" "high" "2024-12-31T23:59:59" "$PROJECT")

TASK_JSON=$(get_task_by_id "$TASK")
REQUIRED_FIELDS=("id" "content" "raw_input" "created_at" "updated_at" "status" "priority")
for FIELD in "${REQUIRED_FIELDS[@]}"; do
    if echo "$TASK_JSON" | jq -e ".$FIELD" > /dev/null 2>&1; then
        assert_equals "exists-$FIELD" "exists-$FIELD" "字段 $FIELD 应存在"
    else
        assert_equals "exists-$FIELD" "missing-$FIELD" "字段 $FIELD 应存在"
    fi
done

echo "Test 2: Consistency after multiple modifications"

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority medium > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --content "更新后的内容" > /dev/null

TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".id" "$TASK" "ID应在修改后保持不变"

NEW_UPDATED=$(get_task_field "$TASK" "updated_at")
assert_not_empty "$NEW_UPDATED" "updated_at应存在"

echo "Test 3: Status transition data consistency"

STATUS_FLOW=("unprocessed" "clarifying" "active" "waiting" "active" "completed")
TASK2=$(create_test_task "状态流转测试")

for STATUS in "${STATUS_FLOW[@]}"; do
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --status "$STATUS" > /dev/null
    CURRENT_STATUS=$(get_task_field "$TASK2" "status")
    assert_equals "$STATUS" "$CURRENT_STATUS" "状态应正确流转到 $STATUS"
done

echo "Test 4: JSONL file integrity"

for i in {1..10}; do
    create_test_task "批量任务$i" > /dev/null
done

if [ -f "$GTD_DATA_DIR/tasks.jsonl" ]; then
    LINE_NUM=0
    VALID_LINES=0
    COMPACT_LINES=0
    while IFS= read -r line; do
        LINE_NUM=$((LINE_NUM + 1))
        if echo "$line" | jq empty 2>/dev/null; then
            VALID_LINES=$((VALID_LINES + 1))
        fi
        if [ -n "$line" ] && [ "$(echo "$line" | jq -c .)" = "$line" ]; then
            COMPACT_LINES=$((COMPACT_LINES + 1))
        fi
    done < "$GTD_DATA_DIR/tasks.jsonl"
    assert_equals "$LINE_NUM" "$VALID_LINES" "JSONL所有行应是有效JSON"
    assert_equals "$LINE_NUM" "$COMPACT_LINES" "JSONL所有行应是紧凑单行JSON"
fi

echo "Test 5: Rapid operation sequence"
TASK3=$(create_test_task "快速操作测试")

for i in {1..5}; do
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --priority high > /dev/null
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --priority medium > /dev/null
done

FINAL_PRIORITY=$(get_task_field "$TASK3" "priority")
assert_equals "medium" "$FINAL_PRIORITY" "最终优先级应正确"

echo "Test 6: Cross-skill data persistence"
TASK4=$(create_test_task "跨技能持久化")
ORIGINAL_ID="$TASK4"

bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK4" --status active > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK4" --priority high > /dev/null
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK4" > /dev/null

FINAL_TASK=$(get_task_by_id "$ORIGINAL_ID")
assert_json_field "$FINAL_TASK" ".id" "$ORIGINAL_ID" "ID应跨技能保持一致"
assert_json_field "$FINAL_TASK" ".status" "completed" "状态应为completed"
assert_json_field "$FINAL_TASK" ".priority" "high" "优先级应为high"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
