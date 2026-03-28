#!/bin/bash
# tests/model-eval/run-eval.sh
# Main evaluation runner for GTD skill model testing

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRAMEWORK_DIR="$SCRIPT_DIR/framework"
TEST_CASES_DIR="$SCRIPT_DIR/test-cases"
RESULTS_DIR="$SCRIPT_DIR/results"
PROMPT_FILE="$SCRIPT_DIR/prompts/system-prompt.txt"

# Source evaluator functions
source "$FRAMEWORK_DIR/evaluator.sh"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# 统计
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# 结果数组
RESULTS=()

# 加载系统prompt
load_system_prompt() {
    if [ -f "$PROMPT_FILE" ]; then
        cat "$PROMPT_FILE"
    else
        echo "Error: System prompt not found at $PROMPT_FILE" >&2
        exit 1
    fi
}

# 运行单个测试用例
run_test_case() {
    local test_file="$1"
    local test_case="$2"
    
    local test_id=$(echo "$test_case" | jq -r '.id')
    local test_name=$(echo "$test_case" | jq -r '.name')
    local user_input=$(echo "$test_case" | jq -r '.user_input')
    local expected=$(echo "$test_case" | jq -r '.expected')
    local skill=$(echo "$test_case" | jq -r '.skill')
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    
    echo ""
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}测试: $test_id - $test_name${NC}"
    echo -e "${CYAN}Skill: $skill${NC}"
    echo "用户输入: $user_input"
    echo ""
    
    # 准备系统prompt（可注入上下文）
    local system_prompt=$(load_system_prompt)
    local context=$(echo "$test_case" | jq -r '.context // {}')
    system_prompt=$(echo "$system_prompt" | sed "s/{{CONTEXT}}/$(echo "$context" | jq -sR . | sed 's/\\/\\\\/g')/")
    
    # 调用模型
    echo -e "${BLUE}▶ 调用模型...${NC}"
    local model_response=$(MOCK_MODEL=true bash "$FRAMEWORK_DIR/model-caller.sh" "$system_prompt" "$user_input" 2>/dev/null)
    
    # 检查错误
    if echo "$model_response" | jq -e '.error' > /dev/null 2>&1; then
        echo -e "${RED}✗ 模型调用失败${NC}"
        echo "$model_response" | jq '.error'
        FAILED_TESTS=$((FAILED_TESTS + 1))
        return 1
    fi
    
    # 解析响应
    echo -e "${BLUE}▶ 解析响应...${NC}"
    local parsed=$(echo "$model_response" | bash "$FRAMEWORK_DIR/response-parser.sh")
    
    # 提取实际结果
    local actual_skill=$(echo "$parsed" | jq -r '.skill')
    local actual_intent=$(echo "$parsed" | jq -r '.intent')
    local actual_entities=$(echo "$parsed" | jq -r '.entities')
    local actual_tool_calls=$(echo "$parsed" | jq -r '.tool_calls')
    local actual_clarification=$(echo "$parsed" | jq -r '.clarification_needed')
    local actual_question=$(echo "$parsed" | jq -r '.clarification_question')
    local response_text=$(echo "$parsed" | jq -r '.response_text')
    
    echo "模型响应: $response_text"
    echo "识别Skill: $actual_skill"
    echo ""
    
    # 评估各个维度
    echo -e "${BLUE}▶ 评估结果...${NC}"
    
    # 1. 意图识别
    local expected_skill=$(echo "$expected" | jq -r '.skill')
    local intent_result=$(evaluate_intent "$expected_skill" "$actual_skill")
    local intent_score=$(echo "$intent_result" | jq -r '.score')

    if [ "$intent_score" = "1.0" ]; then
        echo -e "  ${GREEN}✓${NC} 意图识别: $actual_skill"
    else
        echo -e "  ${RED}✗${NC} 意图识别: 期望 $expected_skill, 实际 $actual_skill"
    fi

    # 2. 实体提取
    local expected_entities=$(echo "$expected" | jq -r '.entities // {}')
    local entity_result=$(evaluate_entities "$expected_entities" "$actual_entities")
    local entity_score=$(echo "$entity_result" | jq -r '.score')
    local entity_correct=$(echo "$entity_result" | jq -r '.correct')
    local entity_total=$(echo "$entity_result" | jq -r '.total')

    echo -e "  ${GREEN}✓${NC} 实体提取: $entity_correct/$entity_total 正确"

    # 3. 工具调用
    local expected_calls=$(echo "$expected" | jq -r '.tool_calls // []')
    local tool_result=$(evaluate_tool_calls "$expected_calls" "$actual_tool_calls")
    local tool_score=$(echo "$tool_result" | jq -r '.score')

    echo -e "  ${GREEN}✓${NC} 工具调用: 得分 $tool_score"

    # 4. 对话管理
    local expected_clarification=$(echo "$expected" | jq -r '.clarification_needed // false')
    local dialogue_result=$(evaluate_dialogue "$expected_clarification" "$actual_clarification" "$actual_question")
    local dialogue_score=$(echo "$dialogue_result" | jq -r '.score')

    echo -e "  ${GREEN}✓${NC} 对话管理: 得分 $dialogue_score"

    # 计算综合得分
    local overall_score=$(calculate_overall_score $intent_score $entity_score $tool_score $dialogue_score)

    echo ""
    echo -e "${BLUE}▶ 综合得分: $overall_score${NC}"

    # 判断是否通过
    local passed=$(is_passed $overall_score)
    
    if [ "$passed" = "true" ]; then
        echo -e "${GREEN}✓ 测试通过${NC}"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        echo -e "${RED}✗ 测试失败${NC}"
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi
    
    # 保存结果
    local result=$(jq -n \
        --arg test_id "$test_id" \
        --arg test_name "$test_name" \
        --arg user_input "$user_input" \
        --argjson expected "$expected" \
        --argjson actual "$parsed" \
        --argjson intent "$intent_result" \
        --argjson entity "$entity_result" \
        --argjson tool "$tool_result" \
        --argjson dialogue "$dialogue_result" \
        --arg overall "$overall_score" \
        --argjson passed "$passed" \
        '{
            test_id: $test_id,
            test_name: $test_name,
            user_input: $user_input,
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
        }')
    
    RESULTS+=("$result")
    
    # 保存到文件
    echo "$result" > "$RESULTS_DIR/${test_id}.json"
}

# 运行测试套件
run_suite() {
    local suite_name="$1"
    local test_file="$TEST_CASES_DIR/$suite_name/test-cases.json"
    
    if [ ! -f "$test_file" ]; then
        echo "Warning: Test file not found: $test_file"
        return
    fi
    
    echo ""
    echo -e "${YELLOW}═══════════════════════════════════════════════════${NC}"
    echo -e "${YELLOW}  运行测试套件: $suite_name${NC}"
    echo -e "${YELLOW}═══════════════════════════════════════════════════${NC}"
    
    # 读取测试用例并逐个运行
    local test_count=$(jq 'length' "$test_file")
    
    for ((i=0; i<test_count; i++)); do
        local test_case=$(jq ".[$i]" "$test_file")
        run_test_case "$test_file" "$test_case"
    done
}

# 生成最终报告
generate_report() {
    local report_file="$SCRIPT_DIR/MODEL_EVAL_REPORT.md"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # 计算通过率
    local pass_rate=0
    if [ $TOTAL_TESTS -gt 0 ]; then
        pass_rate=$(echo "scale=2; $PASSED_TESTS / $TOTAL_TESTS * 100" | bc 2>/dev/null || echo "0")
    fi
    
    cat > "$report_file" <<EOF
# GTD Skill Model Evaluation Report

生成时间: $timestamp

## 总体统计

| 指标 | 数值 |
|------|------|
| 总测试数 | $TOTAL_TESTS |
| 通过 | $PASSED_TESTS |
| 失败 | $FAILED_TESTS |
| 通过率 | ${pass_rate}% |

## 详细结果

EOF

    # 添加每个测试的详细结果
    for result_file in "$RESULTS_DIR"/*.json; do
        if [ -f "$result_file" ]; then
            local test_id=$(jq -r '.test_id' "$result_file")
            local test_name=$(jq -r '.test_name' "$result_file")
            local score=$(jq -r '.evaluation.overall_score' "$result_file")
            local passed=$(jq -r '.evaluation.passed' "$result_file")
            local status="✅ 通过"
            
            if [ "$passed" = "false" ]; then
                status="❌ 失败"
            fi
            
            echo "### $test_id: $test_name" >> "$report_file"
            echo "" >> "$report_file"
            echo "- **状态**: $status" >> "$report_file"
            echo "- **得分**: $score" >> "$report_file"
            echo "" >> "$report_file"
            echo "\`\`\`json" >> "$report_file"
            jq '.evaluation' "$result_file" >> "$report_file"
            echo "\`\`\`" >> "$report_file"
            echo "" >> "$report_file"
        fi
    done
    
    # 添加结论
    cat >> "$report_file" <<EOF
## 结论

EOF

    if [ $FAILED_TESTS -eq 0 ]; then
        echo "✅ **所有测试通过！** 模型对GTD技能的理解和调用表现优秀。" >> "$report_file"
    elif (( $(echo "$pass_rate >= 80" | bc -l) )); then
        echo "⚠️ **大部分测试通过。** 模型表现良好，但仍有改进空间。" >> "$report_file"
    else
        echo "❌ **测试未通过。** 模型需要进一步优化训练。" >> "$report_file"
    fi
    
    echo ""
    echo -e "${BLUE}详细报告已保存至: $report_file${NC}"
}

# 主函数
main() {
    echo "========================================"
    echo "GTD Skill Model Evaluation"
    echo "========================================"
    echo ""
    
    # 创建结果目录
    mkdir -p "$RESULTS_DIR"
    rm -f "$RESULTS_DIR"/*.json
    
    # 运行各个测试套件
    for suite in capture clarify complete; do
        if [ -d "$TEST_CASES_DIR/$suite" ]; then
            run_suite "$suite"
        fi
    done
    
    # 生成报告
    generate_report
    
    # 打印总结
    echo ""
    echo "========================================"
    echo -e "${BLUE}评估完成${NC}"
    echo "========================================"
    echo "总测试数: $TOTAL_TESTS"
    echo -e "通过: ${GREEN}$PASSED_TESTS${NC}"
    echo -e "失败: ${RED}$FAILED_TESTS${NC}"
    
    if [ $FAILED_TESTS -eq 0 ]; then
        echo -e "${GREEN}✅ 所有测试通过！${NC}"
        exit 0
    else
        echo -e "${RED}❌ 存在测试失败${NC}"
        exit 1
    fi
}

# 运行主函数
main "$@"
