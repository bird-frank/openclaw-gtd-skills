#!/bin/bash
# TC-001: 基本任务捕获与完成流程测试

# 测试：使用 append.sh 创建任务
test_capture_creates_task() {
    local initial_count=$(get_task_count)
    
    local id=$(create_test_task "测试任务1" "unprocessed" "high")
    
    local final_count=$(get_task_count)
    
    assert_equals "1" "$((final_count - initial_count))" "任务数量应增加1"
}

# 测试：gtd-clarify 可以读取 capture 创建的任务
test_clarify_reads_captured_task() {
    # 创建任务
    local id=$(create_test_task "需要澄清的任务" "unprocessed" "medium")
    
    # 使用 clarify 的 query-inbox 查询
    local result=$(bash "$SKILLS_DIR/gtd-clarify/scripts/query-inbox.sh" --format json 2>/dev/null)
    
    # 验证能查到任务
    assert_contains "$result" "$id" "query-inbox 应能查到捕获的任务"
    assert_contains "$result" "需要澄清的任务" "任务内容应匹配"
}

# 测试：任务状态流转 (unprocessed -> clarifying -> active)
test_task_status_transition() {
    # 创建任务
    local id=$(create_test_task "状态流转测试任务" "unprocessed" "high")
    
    # 验证初始状态
    local task=$(query_task_by_id "$id")
    assert_contains "$task" '"status": "unprocessed"' "初始状态应为 unprocessed"
    
    # 使用 clarify-task.sh 更新状态为 clarifying
    bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
        --id "$id" \
        --status "clarifying" \
        >/dev/null 2>&1
    
    # 验证状态更新
    task=$(query_task_by_id "$id")
    assert_contains "$task" '"status": "clarifying"' "状态应更新为 clarifying"
    
    # 更新状态为 active
    bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
        --id "$id" \
        --status "active" \
        >/dev/null 2>&1
    
    # 验证最终状态
    task=$(query_task_by_id "$id")
    assert_contains "$task" '"status": "active"' "状态应更新为 active"
}

# 测试：complete 技能可以读取并完成 capture 创建的任务
test_complete_reads_and_finishes_captured_task() {
    # 创建并激活任务
    local id=$(create_test_task "待完成任务" "active" "high")
    
    # 使用 find-task 查询
    local result=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" \
        --query "待完成" \
        --status active \
        2>/dev/null)
    
    assert_contains "$result" "$id" "find-task 应能查到任务"
    
    # 完成任务
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" \
        --id "$id" \
        --archive \
        >/dev/null 2>&1
    
    # 验证任务已从活动列表移除
    local active_count=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" \
        --status active \
        --format count 2>/dev/null)
    
    assert_equals "0" "$active_count" "完成任务后活动任务数应为0"
}

# 测试：完整流程集成
test_full_workflow_integration() {
    # Step 1: Capture - 创建任务
    local id=$(create_test_task "全流程测试任务" "unprocessed" "high" "\"2024-12-31T23:59:59\"")
    
    # Step 2: Clarify - 澄清任务
    bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
        --id "$id" \
        --content "已澄清的全流程测试任务" \
        --status "active" \
        >/dev/null 2>&1
    
    # 验证澄清后的任务
    local task=$(query_task_by_id "$id")
    assert_contains "$task" "已澄清的全流程测试任务" "任务内容应更新"
    assert_contains "$task" '"status": "active"' "状态应为 active"
    assert_contains "$task" '"priority": "high"' "优先级应保持"
    
    # Step 3: Complete - 完成任务
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" \
        --id "$id" \
        --archive \
        --note "测试完成" \
        >/dev/null 2>&1
    
    # 验证归档
    assert_file_exists "$GTD_DATA_DIR/archive/completed.jsonl" "归档文件应存在"
}
