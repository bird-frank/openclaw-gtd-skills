#!/bin/bash
# TC-005: 边界条件测试

# 测试：极简任务（只有必填字段）
test_minimal_task() {
    local id=$(date +%s%N)
    local now=$(date +%s)
    
    # 只包含必填字段
    local record=$(cat <<EOF
{
  "id": "$id",
  "content": "极简任务",
  "raw_input": "极简任务",
  "created_at": $now,
  "updated_at": $now,
  "status": "unprocessed"
}
EOF
)
    
    bash "$SKILLS_DIR/gtd-capture/scripts/append.sh" "$record"
    
    # 验证能正确读取
    local task=$(query_task_by_id "$id")
    
    assert_contains "$task" "极简任务" "极简任务应能正确保存"
    
    # 验证能通过 clarify 处理
    bash "$SKILLS_DIR/gtd-clarify/scripts/clarify-task.sh" \
        --id "$id" \
        --status "active" \
        >/dev/null 2>&1
    
    task=$(query_task_by_id "$id")
    assert_contains "$task" '"status": "active"' "极简任务应能正常流转"
}

# 测试：超长内容任务
test_long_content_task() {
    local id=$(date +%s%N)
    local now=$(date +%s)
    
    # 创建超长内容
    local long_content="这是一个非常长的任务描述，"
    for i in {1..10}; do
        long_content="${long_content}包含大量文字内容用于测试系统对长文本的处理能力。"
    done
    
    local record=$(cat <<EOF
{
  "id": "$id",
  "content": "$long_content",
  "raw_input": "$long_content",
  "created_at": $now,
  "updated_at": $now,
  "status": "unprocessed"
}
EOF
)
    
    bash "$SKILLS_DIR/gtd-capture/scripts/append.sh" "$record"
    
    # 验证能正确读取
    local task=$(query_task_by_id "$id")
    assert_contains "$task" "这是一个非常长的任务描述" "长内容任务应能正确保存"
}

# 测试：优先级边界值
test_priority_values() {
    # 测试高优先级
    local high_id=$(create_test_task "高优先级任务" "unprocessed" "high")
    local task=$(query_task_by_id "$high_id")
    assert_contains "$task" '"priority": "high"' "高优先级应正确保存"
    
    # 测试中优先级（默认值）
    local medium_id=$(create_test_task "中优先级任务" "unprocessed" "medium")
    task=$(query_task_by_id "$medium_id")
    assert_contains "$task" '"priority": "medium"' "中优先级应正确保存"
    
    # 测试低优先级
    local low_id=$(create_test_task "低优先级任务" "unprocessed" "low")
    task=$(query_task_by_id "$low_id")
    assert_contains "$task" '"priority": "low"' "低优先级应正确保存"
}

# 测试：空收件箱查询
test_empty_inbox() {
    # 确保没有未处理任务
    rm -f "$GTD_DATA_DIR/tasks.jsonl"
    touch "$GTD_DATA_DIR/tasks.jsonl"
    
    # 查询空收件箱
    local count=$(bash "$SKILLS_DIR/gtd-clarify/scripts/query-inbox.sh" --count 2>/dev/null)
    
    assert_equals "0" "$count" "空收件箱应返回0"
    
    # 查询空列表
    local list=$(bash "$SKILLS_DIR/gtd-clarify/scripts/query-inbox.sh" --format json 2>/dev/null)
    assert_equals "[]" "$list" "空收件箱应返回空数组"
}

# 测试：无效任务ID查询
test_invalid_task_id() {
    # 查询不存在的任务
    local result=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --id "9999999999999999999" 2>/dev/null)
    
    assert_equals "[]" "$result" "无效ID应返回空数组"
}

# 测试：任务删除
test_task_deletion() {
    # 创建任务
    local id=$(create_test_task "待删除任务" "active")
    
    # 验证任务存在
    local count=$(get_task_count)
    assert_equals "1" "$count" "任务应存在"
    
    # 删除任务
    bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" \
        --id "$id" \
        --force \
        >/dev/null 2>&1
    
    # 验证任务已删除
    count=$(get_task_count)
    assert_equals "0" "$count" "任务应被删除"
}

# 测试：项目删除
test_project_deletion() {
    # 创建项目
    local project_id="proj_test_deletion"
    local now=$(date +%s)
    local project_record=$(cat <<EOF
{
  "id": "$project_id",
  "name": "测试删除项目",
  "goal": "测试项目删除功能",
  "status": "active",
  "created_at": $now,
  "updated_at": $now
}
EOF
)
    echo "$project_record" | jq -c . >> "$GTD_DATA_DIR/projects.jsonl"
    
    # 验证项目存在
    local result=$(bash "$SKILLS_DIR/gtd-common/scripts/query-projects.sh" --id "$project_id" 2>/dev/null)
    assert_contains "$result" "$project_id" "项目应存在"
    
    # 删除项目
    bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" \
        --id "$project_id" \
        --force \
        >/dev/null 2>&1
    
    # 验证项目已删除
    result=$(bash "$SKILLS_DIR/gtd-common/scripts/query-projects.sh" --id "$project_id" 2>/dev/null)
    assert_equals "[]" "$result" "项目应被删除"
}
