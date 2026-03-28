#!/bin/bash
# tests/skill-eval/framework/test-helpers.sh
# GTD Skill Evaluation Helpers

# 生成测试任务并返回ID
create_test_task() {
    local content="$1"
    local status="${2:-unprocessed}"
    local priority="${3:-medium}"
    local due_date="${4:-null}"
    local project_id="${5:-null}"
    
    local id=$(bash "$SKILLS_DIR/gtd-capture/scripts/generate-id.sh")
    local now=$(date +%s)
    
    local record
    if [ "$due_date" = "null" ]; then
        record=$(cat <<EOF
{
  "id": "$id",
  "content": "$content",
  "raw_input": "$content",
  "created_at": $now,
  "updated_at": $now,
  "status": "$status",
  "project_id": $project_id,
  "context": null,
  "priority": "$priority",
  "due_date": null,
  "completed_at": null,
  "completion_note": null
}
EOF
)
    else
        record=$(cat <<EOF
{
  "id": "$id",
  "content": "$content",
  "raw_input": "$content",
  "created_at": $now,
  "updated_at": $now,
  "status": "$status",
  "project_id": $project_id,
  "context": null,
  "priority": "$priority",
  "due_date": "$due_date",
  "completed_at": null,
  "completion_note": null
}
EOF
)
    fi
    
    echo "$record" | bash "$SKILLS_DIR/gtd-capture/scripts/append.sh" > /dev/null
    echo "$id"
}

# 创建测试项目并返回ID
create_test_project() {
    local name="$1"
    local goal="${2:-}"
    
    local id="proj_$(echo "$name" | tr '[:upper:]' '[:lower:]' | tr ' ' '_')"
    local now=$(date +%s)
    
    local record=$(cat <<EOF
{"id": "$id", "name": "$name", "goal": "$goal", "status": "active", "created_at": $now, "updated_at": $now}
EOF
)
    
    # 检查是否有create-project.sh脚本
    if [ -f "$SKILLS_DIR/gtd-common/scripts/create-project.sh" ]; then
        bash "$SKILLS_DIR/gtd-common/scripts/create-project.sh" --name "$name" --goal "$goal" > /dev/null 2>&1
    elif [ -f "$SKILLS_DIR/gtd-capture/scripts/create-project.sh" ]; then
        bash "$SKILLS_DIR/gtd-capture/scripts/create-project.sh" --name "$name" --goal "$goal" > /dev/null 2>&1
    else
        # 直接追加到projects.jsonl
        echo "$record" >> "$GTD_DATA_DIR/projects.jsonl"
    fi
    
    echo "$id"
}

# 获取任务数量
get_task_count() {
    local status="${1:-}"
    
    if [ -f "$GTD_DATA_DIR/tasks.jsonl" ]; then
        if [ -n "$status" ]; then
            grep "\"status\": \"$status\"" "$GTD_DATA_DIR/tasks.jsonl" | wc -l | tr -d ' '
        else
            wc -l < "$GTD_DATA_DIR/tasks.jsonl" | tr -d ' '
        fi
    else
        echo "0"
    fi
}

# 获取任务JSON
get_task_by_id() {
    local task_id="$1"
    local result=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --id "$task_id" 2>/dev/null)
    if echo "$result" | jq -e 'type == "array"' > /dev/null 2>&1; then
        echo "$result" | jq '.[0]'
    else
        echo "$result"
    fi
}

# 获取任务字段值
get_task_field() {
    local task_id="$1"
    local field="$2"
    
    local task=$(get_task_by_id "$task_id")
    echo "$task" | jq -r ".$field" 2>/dev/null
}

# 清理测试数据
cleanup_test_data() {
    rm -rf "$GTD_DATA_DIR"
    mkdir -p "$GTD_DATA_DIR/archive"
}

# 打印测试信息
info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# 打印警告
warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# 打印错误
error() {
    echo -e "${RED}✗${NC} $1"
}

# 打印成功
success() {
    echo -e "${GREEN}✓${NC} $1"
}
