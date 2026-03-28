#!/bin/bash
# TC-003: 跨技能数据一致性测试

# 测试：完整字段数据在流转中保持一致
test_full_field_data_consistency() {
    # Capture 阶段：创建带完整字段的任务
    local now=$(date +%s)
    local id=$(date +%s%N)
    local due_date="2024-12-31T23:59:59"
    
    local record=$(cat <<EOF
{
  "id": "$id",
  "content": "完整字段测试任务",
  "raw_input": "明天下午3点前完成完整字段测试任务，高优先级，项目Alpha",
  "created_at": $now,
  "updated_at": $now,
  "status": "unprocessed",
  "project_id": "proj_alpha",
  "context": "@office",
  "priority": "high",
  "due_date": "$due_date",
  "completed_at": null,
  "completion_note": null
}
EOF
)
    
    bash "$SKILLS_DIR/gtd-capture/scripts/append.sh" "$record"
    
    # Clarify 阶段：读取并验证所有字段
    local task=$(query_task_by_id "$id")
    
    assert_contains "$task" '"id": "'$id'"' "ID应保持一致"
    assert_contains "$task" '"content": "完整字段测试任务"' "内容应保持一致"
    assert_contains "$task" '"raw_input":' "原始输入应保留"
    assert_contains "$task" '"status": "unprocessed"' "初始状态应正确"
    assert_contains "$task" '"project_id": "proj_alpha"' "项目ID应保持一致"
    assert_contains "$task" '"context": "@office"' "上下文应保持一致"
    assert_contains "$task" '"priority": "high"' "优先级应保持一致"
    assert_contains "$task" '"due_date": "2024-12-31T23:59:59"' "截止日期应保持一致"
    
    # 更新部分字段
    bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
        --id "$id" \
        --status "active" \
        --content "已澄清的完整字段测试任务" \
        >/dev/null 2>&1
    
    # Complete 阶段：读取并验证
    task=$(query_task_by_id "$id")
    
    assert_contains "$task" '"content": "已澄清的完整字段测试任务"' "更新后的内容应正确"
    assert_contains "$task" '"status": "active"' "更新后的状态应正确"
    assert_contains "$task" '"priority": "high"' "未修改的字段应保持"
    assert_contains "$task" '"context": "@office"' "未修改的上下文应保持"
    
    # 完成任务
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" \
        --id "$id" \
        --note "数据一致性验证通过" \
        >/dev/null 2>&1
    
    # 验证完成后的字段
    task=$(query_task_by_id "$id")
    
    assert_contains "$task" '"status": "completed"' "最终状态应为 completed"
    assert_contains "$task" '"completion_note": "数据一致性验证通过"' "完成备注应正确"
}

# 测试：空值字段处理
test_null_field_handling() {
    # 创建带有大量 null 字段的任务
    local id=$(create_test_task "极简任务")
    
    local task=$(query_task_by_id "$id")
    
    # 验证 null 字段正确存储
    assert_contains "$task" '"project_id": null' "project_id 应为 null"
    assert_contains "$task" '"context": null' "context 应为 null"
    assert_contains "$task" '"due_date": null' "due_date 应为 null"
    assert_contains "$task" '"completed_at": null' "completed_at 应为 null"
    assert_contains "$task" '"completion_note": null' "completion_note 应为 null"
}

# 测试：时间戳字段更新
test_timestamp_update() {
    local id=$(create_test_task "时间戳测试任务" "unprocessed")
    
    local task=$(query_task_by_id "$id")
    local created_at=$(echo "$task" | jq -r '.created_at')
    local updated_at=$(echo "$task" | jq -r '.updated_at')
    
    # 验证创建时两个时间戳相等
    assert_equals "$created_at" "$updated_at" "创建时 created_at 和 updated_at 应相等"
    
    # 等待一下再更新
    sleep 1
    
    # 更新任务
    bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
        --id "$id" \
        --status "active" \
        >/dev/null 2>&1
    
    task=$(query_task_by_id "$id")
    local new_updated_at=$(echo "$task" | jq -r '.updated_at')
    
    # 验证 updated_at 已更新
    if [ "$new_updated_at" -gt "$updated_at" ]; then
        return 0
    else
        echo "updated_at 未正确更新"
        return 1
    fi
}

# 测试：特殊字符内容处理
test_special_characters() {
    # 创建包含特殊字符的任务
    local id=$(date +%s%N)
    local now=$(date +%s)
    
    local record=$(cat <<EOF
{
  "id": "$id",
  "content": "测试特殊字符: \"引号\", '单引号', <标签>",
  "raw_input": "原始输入包含 中文、English、123!@#",
  "created_at": $now,
  "updated_at": $now,
  "status": "unprocessed",
  "project_id": null,
  "context": null,
  "priority": "medium",
  "due_date": null,
  "completed_at": null,
  "completion_note": null
}
EOF
)
    
    bash "$SKILLS_DIR/gtd-capture/scripts/append.sh" "$record"
    
    # 验证能正确读取
    local task=$(query_task_by_id "$id")
    
    assert_contains "$task" "测试特殊字符" "特殊字符应正确保存"
    assert_contains "$task" "中文、English" "混合语言应正确保存"
}

# 测试：数据隔离（不同测试间数据不干扰）
test_data_isolation() {
    # 创建任务1
    local id1=$(create_test_task "隔离测试任务1" "unprocessed")
    
    # 创建任务2
    local id2=$(create_test_task "隔离测试任务2" "unprocessed")
    
    # 只更新任务1
    bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
        --id "$id1" \
        --status "active" \
        >/dev/null 2>&1
    
    # 验证任务1已更新
    local task1=$(query_task_by_id "$id1")
    assert_contains "$task1" '"status": "active"' "任务1状态应更新"
    
    # 验证任务2未受影响
    local task2=$(query_task_by_id "$id2")
    assert_contains "$task2" '"status": "unprocessed"' "任务2状态应保持不变"
}
