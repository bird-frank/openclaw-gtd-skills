#!/bin/bash
# GTD Skills 全流程集成测试 - 主运行脚本

set -e

# 测试配置
export TEST_DIR="/tmp/gtd-test-$$"
export SKILLS_DIR="$(cd "$(dirname "$0")/../../skills" && pwd)"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 测试结果统计
TESTS_TOTAL=0
TESTS_PASSED=0
TESTS_FAILED=0

# 初始化测试环境
setup_test_env() {
    echo -e "${BLUE}初始化测试环境...${NC}"
    rm -rf "$TEST_DIR"
    mkdir -p "$TEST_DIR"
    echo "GTD_DATA_DIR: $TEST_DIR"
    echo "SKILLS_DIR: $SKILLS_DIR"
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

# 辅助函数：创建测试任务
create_test_task() {
    local content="$1"
    local status="${2:-unprocessed}"
    local priority="${3:-medium}"
    local due_date="${4:-null}"
    local project_id="${5:-null}"
    
    local id=$(date +%s%N)
    local now=$(date +%s)
    
    local record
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
  "due_date": $due_date,
  "completed_at": null,
  "completion_note": null
}
EOF
)
    
    bash "$SKILLS_DIR/gtd-capture/scripts/append.sh" "$record" > /dev/null 2>&1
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

query_task_by_id() {
    local task_id="$1"
    if [ -f "$GTD_DATA_DIR/tasks.jsonl" ]; then
        jq -s "map(select(.id == \"$task_id\")) | .[0]" "$GTD_DATA_DIR/tasks.jsonl" 2>/dev/null || echo ""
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
    
    # 设置当前测试环境
    export GTD_DATA_DIR
    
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

# 导入测试文件
import_tests() {
    local test_dir="$(dirname "$0")"
    
    # 导入 TC-001: 基本任务捕获与完成流程
    source "$test_dir/test_basic_workflow.sh"
    
    # 导入 TC-002: 项目分解流程
    source "$test_dir/test_project_decomposition.sh"
    
    # 导入 TC-003: 跨技能数据一致性
    source "$test_dir/test_data_consistency.sh"
    
    # 导入 TC-004: 批量处理流程
    source "$test_dir/test_bulk_operations.sh"
    
    # 导入 TC-005: 边界条件
    source "$test_dir/test_edge_cases.sh"
}

# 运行所有测试
run_all_tests() {
    echo "========================================"
    echo "GTD Skills 全流程集成测试"
    echo "========================================"
    echo ""
    
    setup_test_env
    import_tests
    
    echo -e "${BLUE}========== TC-001: 基本任务捕获与完成流程 ==========${NC}"
    run_test "Capture创建任务" test_capture_creates_task
    run_test "Clarify读取已捕获任务" test_clarify_reads_captured_task
    run_test "任务状态流转" test_task_status_transition
    run_test "Complete读取并完成已捕获任务" test_complete_reads_and_finishes_captured_task
    run_test "完整流程集成" test_full_workflow_integration
    
    echo -e "${BLUE}========== TC-002: 项目分解流程 ==========${NC}"
    run_test "创建项目" test_create_project
    run_test "分解项目为子任务" test_decompose_project
    run_test "项目进度更新" test_project_progress_update
    run_test "项目完成状态" test_project_completion
    
    echo -e "${BLUE}========== TC-003: 跨技能数据一致性 ==========${NC}"
    run_test "完整字段数据一致性" test_full_field_data_consistency
    run_test "空值字段处理" test_null_field_handling
    run_test "时间戳字段更新" test_timestamp_update
    run_test "特殊字符内容处理" test_special_characters
    run_test "数据隔离" test_data_isolation
    
    echo -e "${BLUE}========== TC-004: 批量处理流程 ==========${NC}"
    run_test "批量捕获任务" test_bulk_capture
    run_test "批量澄清任务" test_bulk_clarify
    run_test "批量完成任务" test_bulk_complete
    run_test "收件箱数量查询" test_inbox_count_query
    run_test "任务列表查询" test_task_list_query
    
    echo -e "${BLUE}========== TC-005: 边界条件测试 ==========${NC}"
    run_test "极简任务" test_minimal_task
    run_test "超长内容任务" test_long_content_task
    run_test "优先级边界值" test_priority_values
    run_test "空收件箱查询" test_empty_inbox
    run_test "无效任务ID查询" test_invalid_task_id
    run_test "任务删除" test_task_deletion
    run_test "项目删除" test_project_deletion
    
    print_report
    local exit_code=$?
    
    teardown_test_env
    
    exit $exit_code
}

# 如果直接运行此脚本
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    run_all_tests "$@"
fi
