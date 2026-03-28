#!/bin/bash
# tests/model-eval/framework/model-caller.sh
# Model invocation interface for evaluation

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/../config/eval-config.json"
PROMPT_DIR="$SCRIPT_DIR/../prompts"

# 加载配置
load_config() {
    if [ -f "$CONFIG_FILE" ]; then
        cat "$CONFIG_FILE"
    else
        echo '{"error": "Config file not found"}' >&2
        exit 1
    fi
}

# 调用模型（Anthropic格式）
call_model_anthropic() {
    local system_prompt="$1"
    local user_input="$2"
    local model_name="${3:-claude-sonnet-4-20250514}"
    local max_tokens="${4:-4096}"
    
    # 构造请求JSON
    local request_body=$(jq -n \
        --arg model "$model_name" \
        --arg system "$system_prompt" \
        --arg input "$user_input" \
        --argjson max_tokens "$max_tokens" \
        '{
            model: $model,
            max_tokens: $max_tokens,
            system: $system,
            messages: [
                {
                    role: "user",
                    content: $input
                }
            ]
        }')
    
    # 检查环境变量
    if [ -z "$ANTHROPIC_API_KEY" ]; then
        echo '{"error": "ANTHROPIC_API_KEY not set"}' >&2
        
        # 开发模式：返回模拟响应
        if [ "${MOCK_MODEL:-false}" = "true" ]; then
            generate_mock_response "$user_input"
        else
            exit 1
        fi
    else
        # 实际调用API
        curl -s -X POST "https://api.anthropic.com/v1/messages" \
            -H "Content-Type: application/json" \
            -H "x-api-key: $ANTHROPIC_API_KEY" \
            -H "anthropic-version: 2023-06-01" \
            -d "$request_body"
    fi
}

# 调用模型（OpenAI格式）
call_model_openai() {
    local system_prompt="$1"
    local user_input="$2"
    local model_name="${3:-gpt-4}"
    local max_tokens="${4:-4096}"
    
    local request_body=$(jq -n \
        --arg model "$model_name" \
        --arg system "$system_prompt" \
        --arg input "$user_input" \
        --argjson max_tokens "$max_tokens" \
        '{
            model: $model,
            max_tokens: $max_tokens,
            messages: [
                {
                    role: "system",
                    content: $system
                },
                {
                    role: "user",
                    content: $input
                }
            ]
        }')
    
    if [ -z "$OPENAI_API_KEY" ]; then
        echo '{"error": "OPENAI_API_KEY not set"}' >&2
        if [ "${MOCK_MODEL:-false}" = "true" ]; then
            generate_mock_response "$user_input"
        else
            exit 1
        fi
    else
        curl -s -X POST "https://api.openai.com/v1/chat/completions" \
            -H "Content-Type: application/json" \
            -H "Authorization: Bearer $OPENAI_API_KEY" \
            -d "$request_body"
    fi
}

# 生成模拟响应（用于开发测试）
generate_mock_response() {
    local user_input="$1"
    
    # 简单的规则匹配来模拟模型响应
    if echo "$user_input" | grep -qE "(明天|后天|下周|下午|上午|点)"; then
        # 时间相关 - capture skill
        jq -n \
            --arg content "$(echo "$user_input" | sed 's/.*[明后]天//g' | sed 's/下午.*点.*//g' | xargs)" \
            --arg time "$(echo "$user_input" | grep -oE "[明后]天(下午|上午)?[0-9]+点" || echo "明天")" \
            '{
                skill: "gtd-capture",
                intent: "capture_task",
                entities: {
                    content: $content,
                    due_date: $time,
                    priority: "medium"
                },
                tool_calls: [{
                    script: "append.sh",
                    arguments: {
                        content: $content,
                        due_date: $time,
                        priority: "medium"
                    }
                }],
                response: ("已捕获任务: " + $content)
            }'
    elif echo "$user_input" | grep -qE "(完成|搞定|做完了)"; then
        # 完成相关 - complete skill
        jq -n \
            --arg content "$(echo "$user_input" | sed 's/完成//g; s/搞定//g; s/做完了//g' | xargs)" \
            '{
                skill: "gtd-complete",
                intent: "complete_task",
                entities: {
                    content: $content
                },
                tool_calls: [{
                    script: "complete-task.sh",
                    arguments: {
                        query: $content
                    }
                }],
                response: ("正在查找并完成任务: " + $content)
            }'
    elif echo "$user_input" | grep -qE "(理清|清理收件箱|inbox)"; then
        # 理清相关 - clarify skill
        jq -n '{
            skill: "gtd-clarify",
            intent: "process_inbox",
            entities: {},
            tool_calls: [{
                script: "query-inbox.sh",
                arguments: {
                    status: "unprocessed"
                }
            }],
            response: "开始处理收件箱..."
        }'
    else
        # 默认 - capture
        jq -n \
            --arg content "$user_input" \
            '{
                skill: "gtd-capture",
                intent: "capture_task",
                entities: {
                    content: $content,
                    priority: "medium"
                },
                tool_calls: [{
                    script: "append.sh",
                    arguments: {
                        content: $content,
                        priority: "medium"
                    }
                }],
                response: ("已捕获任务: " + $content)
            }'
fi
}

# 主调用函数
call_model() {
    local system_prompt="$1"
    local user_input="$2"
    
    local config=$(load_config)
    local provider=$(echo "$config" | jq -r '.model.provider // "anthropic"')
    local model_name=$(echo "$config" | jq -r '.model.model_name // "claude-sonnet-4-20250514"')
    local max_tokens=$(echo "$config" | jq -r '.model.max_tokens // 4096')
    
    case "$provider" in
        anthropic)
            call_model_anthropic "$system_prompt" "$user_input" "$model_name" "$max_tokens"
            ;;
        openai)
            call_model_openai "$system_prompt" "$user_input" "$model_name" "$max_tokens"
            ;;
        *)
            echo '{"error": "Unknown provider: '"$provider"'"}' >&2
            exit 1
            ;;
    esac
}

# 如果直接运行此脚本
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    if [ $# -lt 2 ]; then
        echo "Usage: $0 <system_prompt> <user_input>"
        exit 1
    fi
    call_model "$1" "$2"
fi
