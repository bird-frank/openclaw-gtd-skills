#!/bin/bash
# tests/skill-eval/run-all.sh
# Run all skill evaluation tests with comprehensive reporting

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

TOTAL_SUITES=0
PASSED_SUITES=0
FAILED_SUITES=0
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

REPORT_FILE="$SCRIPT_DIR/EVAL_REPORT.md"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

cat > "$REPORT_FILE" <<EOF
# GTD Skills 评估测试报告

生成时间: $TIMESTAMP

## 测试概述

本文档记录了GTD系统全流程评估测试的结果，涵盖Capture、Clarify、Complete各阶段以及任务修改、删除操作。

## 测试套件统计

| 套件 | 状态 | 测试数 | 通过 | 失败 |
|------|------|--------|------|------|
EOF

run_suite() {
    local suite_name="$1"
    local suite_dir="$SCRIPT_DIR/$suite_name"
    
    TOTAL_SUITES=$((TOTAL_SUITES + 1))
    
    echo ""
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}运行套件: $suite_name${NC}"
    echo -e "${CYAN}========================================${NC}"
    
    local suite_tests=0
    local suite_passed=0
    local suite_failed=0
    local suite_status="✅ 通过"
    
    for test_file in "$suite_dir"/test-*.sh; do
        if [ -f "$test_file" ]; then
            echo ""
            echo "Running: $(basename "$test_file")"
            
            TESTS_TOTAL=0
            TESTS_PASSED=0
            TESTS_FAILED=0
            
            if bash "$test_file" 2>&1; then
                suite_passed=$((suite_passed + TESTS_PASSED))
            else
                suite_failed=$((suite_failed + TESTS_FAILED))
                suite_status="❌ 失败"
            fi
            suite_tests=$((suite_tests + TESTS_TOTAL))
        fi
    done
    
    if [ $suite_failed -gt 0 ]; then
        FAILED_SUITES=$((FAILED_SUITES + 1))
    else
        PASSED_SUITES=$((PASSED_SUITES + 1))
    fi
    
    TOTAL_TESTS=$((TOTAL_TESTS + suite_tests))
    PASSED_TESTS=$((PASSED_TESTS + suite_passed))
    FAILED_TESTS=$((FAILED_TESTS + suite_failed))
    
    echo "| $suite_name | $suite_status | $suite_tests | $suite_passed | $suite_failed |" >> "$REPORT_FILE"
}

echo "========================================"
echo "GTD Skill Evaluation"
echo "========================================"
echo ""

for suite in capture clarify complete modify delete integration; do
    if [ -d "$SCRIPT_DIR/$suite" ]; then
        run_suite "$suite"
    fi
done

cat >> "$REPORT_FILE" <<EOF

## 总体统计

- **总套件数**: $TOTAL_SUITES
- **通过套件**: $PASSED_SUITES
- **失败套件**: $FAILED_SUITES
- **总测试数**: $TOTAL_TESTS
- **通过测试**: $PASSED_TESTS
- **失败测试**: $FAILED_TESTS

## 结论

EOF

if [ $FAILED_SUITES -eq 0 ]; then
    echo "✅ **所有测试通过！** GTD系统功能完整，数据一致性良好。" >> "$REPORT_FILE"
else
    echo "❌ **存在测试失败。** 请查看详细日志了解失败原因。" >> "$REPORT_FILE"
fi

echo ""
echo "========================================"
echo -e "${BLUE}测试完成${NC}"
echo "========================================"
echo "总套件数: $TOTAL_SUITES"
echo -e "通过: ${GREEN}$PASSED_SUITES${NC}"
echo -e "失败: ${RED}$FAILED_SUITES${NC}"
echo ""
echo "总测试数: $TOTAL_TESTS"
echo -e "通过: ${GREEN}$PASSED_TESTS${NC}"
echo -e "失败: ${RED}$FAILED_TESTS${NC}"
echo ""
echo "报告已保存至: $REPORT_FILE"

if [ $FAILED_SUITES -eq 0 ]; then
    echo -e "${GREEN}✅ 所有测试通过！${NC}"
    exit 0
else
    echo -e "${RED}❌ 存在测试失败${NC}"
    exit 1
fi
