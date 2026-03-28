#!/bin/bash
# tests/model-eval/framework/response-parser.sh
# Parse model response to extract skill calls and entities

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 解析模型响应
parse_response() {
    local response="$1"
    
    # 尝试从JSON响应中提取内容
    local content=""
    
    # Anthropic格式
    if echo "$response" | jq -e '.content' > /dev/null 2>&1; then
        content=$(echo "$response" | jq -r '.content[0].text // .content')
    fi
    
    # OpenAI格式
    if [ -z "$content" ] && echo "$response" | jq -e '.choices' > /dev/null 2>&1; then
        content=$(echo "$response" | jq -r '.choices[0].message.content')
    fi
    
    # 如果模型直接返回结构化数据
    if echo "$content" | jq -e '.skill' > /dev/null 2>&1; then
        echo "$content" | jq '{
            skill: .skill,
            intent: .intent,
            entities: (.entities // {}),
            tool_calls: (.tool_calls // []),
            response_text: (.response // .response_text // ""),
            clarification_needed: (.clarification_needed // false),
            clarification_question: (.clarification_question // "")
        }'
    else
        # 从文本响应中解析
        parse_text_response "$content"
    fi
}

# 从文本响应中解析（启发式）
parse_text_response() {
    local text="$1"
    
    local skill=""
    local intent=""
    local entities="{}"
    local tool_calls="[]"
    local clarification_needed="false"
    local clarification_question=""
    
    # 检测skill
    if echo "$text" | grep -qiE "(capture|捕获|收集|收件箱)"; then
        skill="gtd-capture"
        intent="capture_task"
    elif echo "$text" | grep -qiE "(clarify|理清|处理|澄清)"; then
        skill="gtd-clarify"
        intent="process_task"
    elif echo "$text" | grep -qiE "(complete|完成|搞定|做完了)"; then
        skill="gtd-complete"
        intent="complete_task"
    else
        skill="unknown"
        intent="unknown"
    fi
    
    # 检测澄清需求
    if echo "$text" | grep -qE "(请问|请澄清|请确认|更具体|模糊)"; then
        clarification_needed="true"
        clarification_question=$(echo "$text" | grep -oE "[^。]*[?？][^。]*" | head -1)
    fi
    
    # 构造输出
    jq -n \
        --arg skill "$skill" \
        --arg intent "$intent" \
        --argjson entities "$entities" \
        --argjson tool_calls "$tool_calls" \
        --arg response_text "$text" \
        --argjson clarification_needed "$clarification_needed" \
        --arg clarification_question "$clarification_question" \
        '{
            skill: $skill,
            intent: $intent,
            entities: $entities,
            tool_calls: $tool_calls,
            response_text: $response_text,
            clarification_needed: $clarification_needed,
            clarification_question: $clarification_question
        }'
}

# 提取实体
extract_entities() {
    local text="$1"
    local skill="$2"
    
    case "$skill" in
        "gtd-capture")
            extract_capture_entities "$text"
            ;;
        "gtd-complete")
            extract_complete_entities "$text"
            ;;
        "gtd-clarify")
            extract_clarify_entities "$text"
            ;;
        *)
            echo '{}'
            ;;
    esac
}

# 提取capture相关实体
extract_capture_entities() {
    local text="$1"
    
    local content=""
    local due_date=""
    local priority="medium"
    local project=""
    
    # 提取任务内容（移除时间、优先级标记）
    content=$(echo "$text" | sed -E 's/[明后下]周?[一二三四五六日天]?[早中下晚]?[0-9]*点?//g' | sed -E 's/[高低]优先级?//g' | xargs)
    
    # 提取时间
    if echo "$text" | grep -qE "[明后]天"; then
        due_date="tomorrow"
    elif echo "$text" | grep -qE "下周"; then
        due_date="next_week"
    elif echo "$text" | grep -qE "[0-9]+月[0-9]+[日号]"; then
        due_date=$(echo "$text" | grep -oE "[0-9]+月[0-9]+[日号]")
    fi
    
    # 提取优先级
    if echo "$text" | grep -qE "高优先级?|urgent|重要|紧急"; then
        priority="high"
    elif echo "$text" | grep -qE "低优先级?|low|不急|有空"; then
        priority="low"
    fi
    
    # 提取项目
    if echo "$text" | grep -qE "项目[：:]?[[:space:]]*[^[:space:]]+"; then
        project=$(echo "$text" | grep -oE "项目[：:]?[[:space:]]*[^[:space:]]+" | sed 's/项目[：:]\?//g' | xargs)
    fi
    
    jq -n \
        --arg content "$content" \
        --arg due_date "$due_date" \
        --arg priority "$priority" \
        --arg project "$project" \
        '{
            content: $content,
            due_date: (if $due_date == "" then null else $due_date end),
            priority: $priority,
            project_id: (if $project == "" then null else $project end)
        }'
}

# 提取complete相关实体
extract_complete_entities() {
    local text="$1"
    
    # 提取任务描述（移除完成标记）
    local content=$(echo "$text" | sed -E 's/(完成|搞定|做完了|标记|任务)//g' | xargs)
    
    jq -n \
        --arg content "$content" \
        '{
            query: $content
        }'
}

# 提取clarify相关实体
extract_clarify_entities() {
    local text="$1"
    
    local new_status=""
    
    # 检测状态转换
    if echo "$text" | grep -qE "(active|执行|下一步)"; then
        new_status="active"
    elif echo "$text" | grep -qE "(waiting|等待)"; then
        new_status="waiting"
    elif echo "$text" | grep -qE "(someday|未来|以后)"; then
        new_status="someday"
    fi
    
    jq -n \
        --arg new_status "$new_status" \
        '{
            new_status: (if $new_status == "" then null else $new_status end)
        }'
}

# 如果直接运行
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    if [ -p /dev/stdin ]; then
        read -r response
        parse_response "$response"
    elif [ $# -ge 1 ]; then
        parse_response "$1"
    else
        echo "Usage: $0 '<model_response_json>'"
        echo "       echo '<response>' | $0"
        exit 1
    fi
fi
