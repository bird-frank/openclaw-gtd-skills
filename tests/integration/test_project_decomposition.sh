#!/bin/bash
# TC-002: 项目分解流程测试

# 测试：创建项目
test_create_project() {
    local project_name="测试项目"
    local project_id="proj_test_project"
    local now=$(date +%s)
    
    # 使用 capture 的 create-project 创建项目
    local project_record=$(cat <<EOF
{
  "id": "$project_id",
  "name": "$project_name",
  "goal": "测试目标",
  "status": "active",
  "created_at": $now,
  "updated_at": $now
}
EOF
)
    
    # 直接写入 projects.jsonl 用于测试
    echo "$project_record" | jq -c . >> "$GTD_DATA_DIR/projects.jsonl"
    
    # 验证项目创建
    assert_file_exists "$GTD_DATA_DIR/projects.jsonl" "项目文件应存在"
    
    local result=$(bash "$SKILLS_DIR/gtd-common/scripts/query-projects.sh" --id "$project_id" 2>/dev/null)
    assert_contains "$result" "$project_id" "应能查询到项目"
}

# 测试：分解项目为子任务
test_decompose_project() {
    # 先创建父任务
    local parent_id=$(create_test_task "准备季度报告" "clarifying" "high")
    
    # 使用 decompose-project 分解（脚本会自动创建项目）
    local result=$(bash "$SKILLS_DIR/gtd-clarify/scripts/decompose-project.sh" \
        --task-id "$parent_id" \
        --project-name "季度报告准备" \
        --steps "收集数据,整理大纲,撰写初稿" \
        2>/dev/null)
    
    # 从输出中提取实际创建的项目ID
    local project_id=$(echo "$result" | jq -r '.project.id')
    
    # 验证子任务创建
    local child_count=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" \
        --project "$project_id" \
        --format count 2>/dev/null)
    
    assert_equals "3" "$child_count" "应创建3个子任务"
}

# 测试：项目进度更新
test_project_progress_update() {
    # 创建项目
    local project_id="proj_sales_followup"
    local now=$(date +%s)
    local project_record=$(cat <<EOF
{
  "id": "$project_id",
  "name": "销售跟进",
  "goal": "跟进重要客户",
  "status": "active",
  "created_at": $now,
  "updated_at": $now
}
EOF
)
    echo "$project_record" | jq -c . >> "$GTD_DATA_DIR/projects.jsonl"
    
    # 创建项目下的多个任务
    local task1=$(create_test_task "联系客户A" "active" "high" "null" "\"$project_id\"")
    local task2=$(create_test_task "发送报价单" "active" "medium" "null" "\"$project_id\"")
    local task3=$(create_test_task "跟进反馈" "active" "medium" "null" "\"$project_id\"")
    
    # 完成一个任务
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" \
        --id "$task1" \
        >/dev/null 2>&1
    
    # 查询项目进度
    local progress=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" \
        --project-id "$project_id" 2>/dev/null)
    
    assert_contains "$progress" '"completed_tasks": 1' "应显示1个已完成任务"
    assert_contains "$progress" '"total_tasks": 3' "应显示总共3个任务"
}

# 测试：子任务完成后的项目状态
test_project_completion() {
    # 创建项目
    local project_id="proj_small_project"
    local now=$(date +%s)
    local project_record=$(cat <<EOF
{
  "id": "$project_id",
  "name": "小项目",
  "goal": "测试项目完成",
  "status": "active",
  "created_at": $now,
  "updated_at": $now
}
EOF
)
    echo "$project_record" | jq -c . >> "$GTD_DATA_DIR/projects.jsonl"
    
    # 创建两个任务
    local task1=$(create_test_task "小项目任务1" "active" "high" "null" "\"$project_id\"")
    local task2=$(create_test_task "小项目任务2" "active" "medium" "null" "\"$project_id\"")
    
    # 批量完成所有任务
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-batch.sh" \
        --ids "$task1,$task2" \
        >/dev/null 2>&1
    
    # 验证项目进度为100%
    local progress=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" \
        --project-id "$project_id" 2>/dev/null)
    
    assert_contains "$progress" '"remaining_tasks": 0' "剩余任务数应为0"
    assert_contains "$progress" '"progress_percentage": 100' "进度应为100%"
}
