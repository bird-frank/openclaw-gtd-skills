#!/bin/bash
# tests/run-all.sh
# Main entry point for running all GTD skill tests

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

show_help() {
    cat <<EOF
GTD Skills Test Suite Runner

Usage: bash run-all.sh [选项] [测试类型]

选项:
  -h, --help       显示帮助信息
  -v, --verbose    详细输出
  -q, --quick      快速模式（跳过耗时测试）

测试类型:
  unit             单元测试
  integration      集成测试
  e2e              端到端测试
  skill-eval       Skill级别评估
  model-eval       模型评估
  all              所有测试（默认）

示例:
  bash run-all.sh                    # 运行所有测试
  bash run-all.sh unit               # 仅运行单元测试
  bash run-all.sh e2e --verbose      # 详细运行E2E测试
  bash run-all.sh all --quick        # 快速模式运行所有测试

EOF
}

run_unit_tests() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}  运行单元测试${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if [ -f "$SCRIPT_DIR/unit/run-all.sh" ]; then
        bash "$SCRIPT_DIR/unit/run-all.sh"
    else
        echo -e "${YELLOW}⚠ 单元测试脚本未找到${NC}"
    fi
}

run_integration_tests() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}  运行集成测试${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if [ -f "$SCRIPT_DIR/integration/test-gtd-flow.sh" ]; then
        bash "$SCRIPT_DIR/integration/test-gtd-flow.sh"
    else
        echo -e "${YELLOW}⚠ 集成测试脚本未找到${NC}"
    fi
}

run_e2e_tests() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}  运行端到端测试${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if [ -f "$SCRIPT_DIR/e2e/run-all.sh" ]; then
        bash "$SCRIPT_DIR/e2e/run-all.sh"
    else
        echo -e "${YELLOW}⚠ E2E测试脚本未找到${NC}"
    fi
}

run_skill_evaluation() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}  运行Skill级别评估${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if [ -f "$SCRIPT_DIR/evaluation/skill-level/run-all.sh" ]; then
        bash "$SCRIPT_DIR/evaluation/skill-level/run-all.sh"
    else
        echo -e "${YELLOW}⚠ Skill评估脚本未找到${NC}"
    fi
}

run_model_evaluation() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}  运行模型评估${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if [ -f "$SCRIPT_DIR/evaluation/model/run-eval.sh" ]; then
        bash "$SCRIPT_DIR/evaluation/model/run-eval.sh"
    else
        echo -e "${YELLOW}⚠ 模型评估脚本未找到${NC}"
    fi
}

show_results() {
    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}  评估结果位置${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    echo "评估报告可查看："
    echo ""
    
    # List available reports
    for report in "$SCRIPT_DIR/evaluation/results"/*/iteration-1/*.md; do
        if [ -f "$report" ]; then
            skill=$(basename $(dirname $(dirname "$report")))
            echo "  📄 $skill: $report"
        fi
    done
    
    for report in "$SCRIPT_DIR/evaluation/results"/*/iteration-1/*.html; do
        if [ -f "$report" ]; then
            skill=$(basename $(dirname $(dirname "$report")))
            echo "  🌐 $skill: $report"
        fi
    done
    
    echo ""
}

# Parse arguments
TEST_TYPE="all"
VERBOSE=false
QUICK=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -q|--quick)
            QUICK=true
            shift
            ;;
        unit|integration|e2e|skill-eval|model-eval|all)
            TEST_TYPE="$1"
            shift
            ;;
        *)
            echo "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Run tests based on type
case $TEST_TYPE in
    unit)
        run_unit_tests
        ;;
    integration)
        run_integration_tests
        ;;
    e2e)
        run_e2e_tests
        ;;
    skill-eval)
        run_skill_evaluation
        ;;
    model-eval)
        run_model_evaluation
        ;;
    all)
        run_unit_tests
        run_integration_tests
        if [ "$QUICK" = false ]; then
            run_e2e_tests
            run_skill_evaluation
            run_model_evaluation
        else
            echo -e "${YELLOW}⚠ 快速模式：跳过耗时测试${NC}"
        fi
        ;;
esac

show_results

echo -e "${GREEN}✅ 测试完成！${NC}"
echo ""
