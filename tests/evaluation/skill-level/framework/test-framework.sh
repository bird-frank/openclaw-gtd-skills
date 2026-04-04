#!/bin/bash
# tests/skill-eval/framework/test-framework.sh
# GTD Skill Evaluation Framework

set -e

# 测试配置
export EVAL_DIR="/tmp/gtd-skill-eval-$$"
export GTD_DATA_DIR="$EVAL_DIR"
# 从tests/skill-eval/framework/test-framework.sh计算项目根目录
export PROJECT_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
export SKILLS_DIR="$PROJECT_ROOT/skills"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# 测试结果统计
TESTS_TOTAL=0
TESTS_PASSED=0
TESTS_FAILED=0
TEST_SUITE_NAME=""

# 套件级别统计
SUITES_TOTAL=0
SUITES_PASSED=0
SUITES_FAILED=0

# 初始化评估环境
setup_eval_env() {
    echo -e "${BLUE}初始化测试环境...${NC}"
    rm -rf "$EVAL_DIR"
    mkdir -p "$EVAL_DIR/archive"
    echo "GTD_DATA_DIR: $GTD_DATA_DIR"
    echo ""
}

# 清理评估环境
teardown_eval_env() {
    echo -e "${BLUE}清理测试环境...${NC}"
    rm -rf "$EVAL_DIR"
}

# 开始测试套件
start_suite() {
    local suite_name="$1"
    TEST_SUITE_NAME="$suite_name"
    SUITES_TOTAL=$((SUITES_TOTAL + 1))
    echo ""
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}测试套件: $suite_name${NC}"
    echo -e "${CYAN}========================================${NC}"
    echo ""
}

# 结束测试套件
end_suite() {
    local suite_tests="$1"
    local suite_passed="$2"
    local suite_failed="$3"
    
    if [ $suite_failed -eq 0 ]; then
        echo -e "${GREEN}✓ 套件通过: $TEST_SUITE_NAME ($suite_tests 个测试)${NC}"
        SUITES_PASSED=$((SUITES_PASSED + 1))
    else
        echo -e "${RED}✗ 套件失败: $TEST_SUITE_NAME ($suite_failed/$suite_tests 失败)${NC}"
        SUITES_FAILED=$((SUITES_FAILED + 1))
    fi
    echo ""
}

# 相等断言
assert_equals() {
    local expected="$1"
    local actual="$2"
    local message="${3:-值不相等}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if [ "$expected" = "$actual" ]; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    期望: $expected"
        echo "    实际: $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 不相等断言
assert_not_equals() {
    local expected="$1"
    local actual="$2"
    local message="${3:-值不应相等}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if [ "$expected" != "$actual" ]; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    期望不等于: $expected"
        echo "    实际: $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 不为空断言
assert_not_empty() {
    local value="$1"
    local message="${2:-值不应为空}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if [ -n "$value" ] && [ "$value" != "null" ]; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    值为空或null"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 包含断言
assert_contains() {
    local haystack="$1"
    local needle="$2"
    local message="${3:-应包含指定内容}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if echo "$haystack" | grep -q "$needle"; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    字符串应包含: $needle"
        echo "    实际内容: ${haystack:0:100}"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 不包含断言
assert_not_contains() {
    local haystack="$1"
    local needle="$2"
    local message="${3:-不应包含指定内容}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if ! echo "$haystack" | grep -q "$needle"; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    字符串不应包含: $needle"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 文件存在断言
assert_file_exists() {
    local file="$1"
    local message="${2:-文件应存在}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if [ -f "$file" ]; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    文件不存在: $file"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 文件不存在断言
assert_file_not_exists() {
    local file="$1"
    local message="${2:-文件不应存在}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if [ ! -f "$file" ]; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    文件不应存在: $file"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# JSON有效断言
assert_json_valid() {
    local json="$1"
    local message="${2:-JSON应有效}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    if echo "$json" | jq empty 2>/dev/null; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    JSON解析失败"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# JSON字段断言
assert_json_field() {
    local json="$1"
    local field="$2"
    local expected="$3"
    local message="${4:-JSON字段值应匹配}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    local actual=$(echo "$json" | jq -r "$field" 2>/dev/null)
    if [ "$actual" = "$expected" ]; then
        echo -e "  ${GREEN}✓${NC} $message"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    字段: $field"
        echo "    期望: $expected"
        echo "    实际: $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 状态流转断言
assert_status_transition() {
    local task_id="$1"
    local from_status="$2"
    local to_status="$3"
    local message="${4:-状态应正确流转}"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    
    local task=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --id "$task_id" 2>/dev/null)
    local current_status=$(echo "$task" | jq -r '.status' 2>/dev/null)
    
    if [ "$current_status" = "$to_status" ]; then
        echo -e "  ${GREEN}✓${NC} $message ($from_status → $to_status)"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "  ${RED}✗${NC} $message"
        echo "    期望状态: $to_status"
        echo "    实际状态: $current_status"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}
