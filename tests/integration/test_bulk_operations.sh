#!/bin/bash
# TC-004: 批量处理流程测试

# 测试：批量捕获任务
test_bulk_capture() {
    local initial_count=$(get_task_count)
    
    # 批量创建5个任务
    for i in {1..5}; do
        create_test_task "批量任务$i" "unprocessed" "medium"
    done
    
    local final_count=$(get_task_count)
    local added=$((final_count - initial_count))
    
    assert_equals "5" "$added" "应成功创建5个任务"
}

# 测试：批量澄清任务
test_bulk_clarify() {
    # 创建5个未处理任务
    local ids=()
    for i in {1..5}; do
        local id=$(create_test_task "待澄清任务$i" "unprocessed")
        ids+=("$id")
    done
    
    # 批量澄清为 active
    for id in "${ids[@]}"; do
        bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
            --id "$id" \
            --status "active" \
            >/dev/null 2>&1
    done
    
    # 验证所有任务都已澄清
    local active_count=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" \
        --status active \
        --format count 2>/dev/null)
    
    assert_equals "5" "$active_count" "应有5个 active 任务"
    
    local unprocessed_count=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" \
        --status unprocessed \
        --format count 2>/dev/null)
    
    assert_equals "0" "$unprocessed_count" "应没有 unprocessed 任务"
}

# 测试：批量完成任务
test_bulk_complete() {
    # 创建5个活跃任务
    local ids=()
    for i in {1..5}; do
        local id=$(create_test_task "待完成任务$i" "active")
        ids+=("$id")
    done
    
    # 批量完成前3个
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-batch.sh" \
        --ids "${ids[0]},${ids[1]},${ids[2]}" \
        >/dev/null 2>&1
    
    # 验证剩余任务数
    local active_count=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" \
        --status active \
        --format count 2>/dev/null)
    
    assert_equals "2" "$active_count" "应剩余2个 active 任务"
    
    # 验证完成的任务状态
    local completed_count=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" \
        --status completed \
        --format count 2>/dev/null)
    
    assert_equals "3" "$completed_count" "应有3个 completed 任务"
}

# 测试：收件箱数量查询
test_inbox_count_query() {
    # 清空现有数据
    rm -f "$GTD_DATA_DIR/tasks.jsonl"
    
    # 创建3个未处理任务
    for i in {1..3}; do
        create_test_task "收件箱任务$i" "unprocessed"
    done
    
    # 使用 query-inbox 查询数量
    local count=$(bash "$SKILLS_DIR/gtd-clarify/scripts/query-inbox.sh" --count 2>/dev/null)
    
    assert_equals "3" "$count" "收件箱应显示3个任务"
}

# 测试：任务列表查询
test_task_list_query() {
    # 创建不同状态的任务
    create_test_task "未处理任务" "unprocessed"
    create_test_task "活跃任务" "active"
    create_test_task "等待任务" "waiting"
    create_test_task "未来任务" "someday"
    
    # 查询各状态任务数
    local unprocessed=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status unprocessed --format count 2>/dev/null)
    local active=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status active --format count 2>/dev/null)
    local waiting=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status waiting --format count 2>/dev/null)
    local someday=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status someday --format count 2>/dev/null)
    
    assert_equals "1" "$unprocessed" "unprocessed 任务数应为1"
    assert_equals "1" "$active" "active 任务数应为1"
    assert_equals "1" "$waiting" "waiting 任务数应为1"
    assert_equals "1" "$someday" "someday 任务数应为1"
}
