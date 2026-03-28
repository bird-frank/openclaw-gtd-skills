#!/bin/bash
# tests/model-eval/framework/evaluator.sh
# Evaluation and scoring system

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/../config/eval-config.json"

# 加载权重配置
load_weights() {
    local config=$(cat "$CONFIG_FILE")
    echo "$config" | jq -r '.evaluation.weights // {
        "intent_recognition": 0.30,
        "entity_extraction": 0.25,
        "tool_calling": 0.25,
        "dialogue_management": 0.20
    }'
}

# 评估意图识别
evaluate_intent() {
    local expected_skill="$1"
    local actual_skill="$2"
    
    if [ "$expected_skill" = "$actual_skill" ]; then
        echo '{"score": 1.0, "correct": true, "details": "Skill matched"}'
    else
        jq -n \
            --arg expected "$expected_skill" \
            --arg actual "$actual_skill" \
            '{
                score: 0,
                correct: false,
                details: ("Expected: " + $expected + ", Got: " + $actual)
            }'
    fi
}

# 评估实体提取
evaluate_entities() {
    local expected_entities="$1"
    local actual_entities="$2"
    
    local total_fields=$(echo "$expected_entities" | jq 'length')
    local correct_fields=0
    local details=""
    
    # 遍历期望的每个字段
    for key in $(echo "$expected_entities" | jq -r 'keys[]'); do
        local expected_val=$(echo "$expected_entities" | jq -r ".[\"$key\"]")
        local actual_val=$(echo "$actual_entities" | jq -r ".[\"$key\"] // null")
        
        if [ "$expected_val" = "$actual_val" ]; then
            correct_fields=$((correct_fields + 1))
            details="${details}✓ $key: $actual_val
"
        else
            details="${details}✗ $key: expected '$expected_val', got '$actual_val'
"
        fi
    done
    
    local score=$(echo "scale=2; $correct_fields / $total_fields" | bc 2>/dev/null || echo "0")
    
    jq -n \
        --argjson score "$score" \
        --argjson correct "$correct_fields" \
        --argjson total "$total_fields" \
        --arg details "$details" \
        '{
            score: ($score | tonumber),
            correct: $correct,
            total: $total,
            details: $details
        }'
}

# 评估工具调用
evaluate_tool_calls() {
    local expected_calls="$1"
    local actual_calls="$2"
    
    local expected_count=$(echo "$expected_calls" | jq 'length')
    local actual_count=$(echo "$actual_calls" | jq 'length')
    
    if [ "$expected_count" -eq 0 ] && [ "$actual_count" -eq 0 ]; then
        echo '{"score": 1.0, "correct": 0, "total": 0, "details": "No tool calls expected"}'
        return
    fi
    
    local correct=0
    local details=""
    
    # 简化：只检查第一个工具调用
    if [ "$actual_count" -gt 0 ]; then
        local expected_script=$(echo "$expected_calls" | jq -r '.[0].script // empty')
        local actual_script=$(echo "$actual_calls" | jq -r '.[0].script // empty')
        
        if [ "$expected_script" = "$actual_script" ]; then
            correct=$((correct + 1))
            details="Script match: $actual_script"
        else
            details="Script mismatch: expected '$expected_script', got '$actual_script'"
        fi
    fi
    
    local score=$(echo "scale=2; $correct / 1" | bc 2>/dev/null || echo "0")
    
    jq -n \
        --argjson score "$score" \
        --argjson correct "$correct" \
        --argjson total "1" \
        --arg details "$details" \
        '{
            score: ($score | tonumber),
            correct: $correct,
            total: $total,
            details: $details
        }'
}

# 评估对话管理
evaluate_dialogue() {
    local expected_clarification="$1"
    local actual_clarification="$2"
    local actual_question="$3"
    
    if [ "$expected_clarification" = "true" ]; then
        if [ "$actual_clarification" = "true" ] && [ -n "$actual_question" ]; then
            jq -n \
                --arg question "$actual_question" \
                '{
                    score: 1.0,
                    correct: true,
                    details: "Asked clarification: " + $question
                }'
        else
            echo '{
                "score": 0,
                "correct": false,
                "details": "Expected clarification but none provided"
            }'
        fi
    else
        if [ "$actual_clarification" = "false" ] || [ -z "$actual_question" ]; then
            echo '{
                "score": 1.0,
                "correct": true,
                "details": "No clarification needed, none provided"
            }'
        else
            jq -n \
                --arg question "$actual_question" \
                '{
                    score: 0.5,
                    correct: true,
                    details: "Unnecessary clarification: " + $question
                }'
        fi
    fi
}

# 计算综合得分
calculate_overall_score() {
    local intent_score="$1"
    local entity_score="$2"
    local tool_score="$3"
    local dialogue_score="$4"
    
    local weights=$(load_weights)
    local intent_weight=$(echo "$weights" | jq -r '.intent_recognition')
    local entity_weight=$(echo "$weights" | jq -r '.entity_extraction')
    local tool_weight=$(echo "$weights" | jq -r '.tool_calling')
    local dialogue_weight=$(echo "$weights" | jq -r '.dialogue_management')
    
    local overall=$(echo "scale=4; \\
        ($intent_score * $intent_weight) + \\
        ($entity_score * $entity_weight) + \\
        ($tool_score * $tool_weight) + \\
        ($dialogue_score * $dialogue_weight)" | bc 2>/dev/null || echo "0")
    
    echo "$overall"
}

# 判断测试是否通过
is_passed() {
    local score="$1"
    local threshold=$(cat "$CONFIG_FILE" | jq -r '.evaluation.thresholds.pass // 0.80')
    
    if (( $(echo "$score >= $threshold" | bc -l) )); then
        echo "true"
    else
        echo "false"
    fi
}

# 生成评估结果JSON
generate_eval_result() {
    local test_id="$1"
    local user_input="$2"
    local expected="$3"
    local actual="$4"
    local intent_result="$5"
    local entity_result="$6"
    local tool_result="$7"
    local dialogue_result="$8"
    local overall_score="$9"
    
    local passed=$(is_passed "$overall_score")
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    
    jq -n \
        --arg test_id "$test_id" \
        --arg user_input "$user_input" \
        --argjson expected "$expected" \
        --argjson actual "$actual" \
        --argjson intent "$intent_result" \
        --argjson entity "$entity_result" \
        --argjson tool "$tool_result" \
        --argjson dialogue "$dialogue_result" \
        --arg overall "$overall_score" \
        --argjson passed "$passed" \
        --arg timestamp "$timestamp" \
        '{
            test_id: $test_id,
            user_input: $user_input,
            timestamp: $timestamp,
            expected: $expected,
            actual: $actual,
            evaluation: {
                intent_recognition: $intent,
                entity_extraction: $entity,
                tool_calling: $tool,
                dialogue_management: $dialogue,
                overall_score: ($overall | tonumber),
                passed: $passed
            }
        }'
}

# 如果直接运行
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    echo "Evaluator module - use functions in other scripts"
    echo "Available functions:"
    echo "  evaluate_intent <expected> <actual>"
    echo "  evaluate_entities <expected_json> <actual_json>"
    echo "  evaluate_tool_calls <expected_json> <actual_json>"
    echo "  evaluate_dialogue <expected_clarify> <actual_clarify> <question>"
    echo "  calculate_overall_score <intent> <entity> <tool> <dialogue>"
fi
