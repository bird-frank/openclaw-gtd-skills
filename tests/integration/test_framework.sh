#!/bin/bash
# GTD Skills 全流程集成测试框架
# 使用方法: bash run_all_tests.sh

set -e

# 测试配置
export TEST_DIR="/tmp/gtd-test-$$"
export GTD_DATA_DIR="$TEST_DIR"
export SKILLS_DIR="$(cd "$(dirname "$0")/../../skills" && pwd)"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 测试结果统计
TESTS_TOTAL=0
TESTS_PASSED=0
TESTS_FAILED=0

# 初始化测试环境
setup_test_env() {
    echo -e "${BLUE}初始化测试环境...${NC}"
    rm -rf "$TEST_DIR"
    mkdir -p "$TEST_DIR/archive"
    echo "GTD_DATA_DIR: $GTD_DATA_DIR"
    echo ""
}

# 清理测试环境
teardown_test_env() {
    echo -e "${BLUE}清理测试环境...${NC}"
    rm -rf "$TEST_DIR"
}

# 断言函数
assert_equals() {
    local expected="$1"
    local actual="$2"
    local message="$3"
    
    if [ "$expected" = "$actual" ]; then
        return 0
    else
        echo -e "${RED}断言失败: $message${NC}"
        echo "  期望: $expected"
        echo "  实际: $actual"
        return 1
    fi
}

assert_contains() {
    local string="$1"
    local substring="$2"
    local message="$3"
    
    if echo "$string" | grep -q "$substring"; then
        return 0
    else
        echo -e "${RED}断言失败: $message${NC}"
        echo "  字符串: $string"
        echo "  应包含: $substring"
        return 1
    fi
}

assert_file_exists() {
    local file="$1"
    local message="${2:-文件不存在}"
    
    if [ -f "$file" ]; then
        return 0
    else
        echo -e "${RED}断言失败: $message${NC}"
        echo "  文件: $file"
        return 1
    fi
}

assert_json_valid() {
    local json="$1"
    local message="${2:-JSON格式无效}"
    
    if echo "$json" | jq empty 2>/dev/null; then
        return 0
    else
        echo -e "${RED}断言失败: $message${NC}"
        echo "  JSON: $json"
        return 1
    fi
}

# 运行单个测试用例
run_test() {
    local test_name="$1"
    local test_func="$2"
    
    TESTS_TOTAL=$((TESTS_TOTAL + 1))
    echo -e "${YELLOW}运行测试: $test_name${NC}"
    
    # 为每个测试创建独立的数据目录
    export GTD_DATA_DIR="$TEST_DIR/test_$TESTS_TOTAL"
    mkdir -p "$GTD_DATA_DIR/archive"
    
    if $test_func; then
        echo -e "${GREEN}✓ 通过: $test_name${NC}"
        echo ""
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}✗ 失败: $test_name${NC}"
        echo ""
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# 辅助函数：创建测试任务
create_test_task() {
    local content="$1"
    local status="${2:-unprocessed}"
    local priority="${3:-medium}"
    local due_date="${4:-null}"
    local project_id="${5:-null}"
    
    local id=$(date +%s%N)
    local now=$(date +%s)
    
    local record=$(cat <<EOF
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
  "due_date": $due_date,
  "completed_at": null,
  "completion_note": null
}
EOF
)
    
    bash "$SKILLS_DIR/gtd-capture/scripts/append.sh" "$record"
    echo "$id"
}

# 辅助函数：获取任务数量
get_task_count() {
    local file="$GTD_DATA_DIR/tasks.jsonl"
    if [ -f "$file" ]; then
        wc -l < "$file" | tr -d ' '
    else
        echo "0"
    fi
}

# 辅助函数：查询任务
query_task_by_id() {
    local task_id="$1"
    bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --id "$task_id" 2>/dev/null
}

# 打印测试报告
print_report() {
    echo ""
    echo "========================================"
    echo -e "${BLUE}测试报告${NC}"
    echo "========================================"
    echo "总测试数: $TESTS_TOTAL"
    echo -e "通过: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "失败: ${RED}$TESTS_FAILED${NC}"
    echo ""
    
    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "${GREEN}所有测试通过! ✓${NC}"
        return 0
    else
        echo -e "${RED}有测试失败 ✗${NC}"
        return 1
    fi
}

# 主函数
main() {
    echo "========================================"
    echo "GTD Skills 全流程集成测试"
    echo "========================================"
    echo ""
    
    setup_test_env
    
    # 运行所有测试文件
    for test_file in "$(dirname "$0")"/test_*.sh; do
        if [ -f "$test_file" ] && [ "$test_file" != "$(dirname "$0")/test_framework.sh" ]; then
            echo -e "${BLUE}加载测试文件: $(basename "$test_file")${NC}"
            source "$test_file"
        fi
    done
    
    print_report
    local exit_code=$?
    
    teardown_test_env
    
    exit $exit_code
}

# 如果直接运行此脚本
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    main "$@"
fi
