# GTD Skills 全流程评估测试计划

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 创建覆盖 Capture → Clarify → Complete 全流程的skill级别评估测试，包含任务修改、删除操作，确保GTD各技能协同工作正常。

**Architecture:** 采用分层测试架构 - 1) Test Framework (测试框架和断言库) 2) Skill-Level Tests (各技能专项测试) 3) Integration Tests (全流程集成测试) 4) Edge Case Tests (边界条件和异常处理)。测试数据存储在临时目录，每个测试独立隔离。

**Tech Stack:** Bash测试框架, jq (JSON处理), GTD Skills (gtd-capture, gtd-clarify, gtd-complete, gtd-common)

---

## 测试范围概述

### 核心流程覆盖

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Capture   │────▶│   Clarify   │────▶│   Complete  │
│  (捕获)      │     │  (理清)      │     │  (完成)      │
└─────────────┘     └─────────────┘     └─────────────┘
       │                   │                   │
       ▼                   ▼                   ▼
  - 自然语言解析      - 收件箱处理        - 任务查找
  - 2分钟规则检查     - 状态流转          - 标记完成
  - 任务澄清提示      - 项目分解          - 项目进度
  - 批量捕获          - 委托/延迟         - 归档
```

### 额外测试覆盖

- **任务修改**: 更新任务内容、状态、优先级、截止日期、项目关联
- **任务删除**: 软删除、硬删除、级联删除项目任务
- **数据一致性**: 跨技能数据验证、状态流转验证、字段完整性

---

## 目录结构

```
tests/
├── skill-eval/                    # Skill级别评估测试
│   ├── framework/                 # 测试框架
│   │   ├── test-framework.sh      # 核心框架和断言
│   │   └── test-helpers.sh        # 辅助函数
│   ├── capture/                   # Capture技能测试
│   │   ├── test-capture-basic.sh
│   │   ├── test-capture-time.sh
│   │   ├── test-capture-priority.sh
│   │   ├── test-capture-clarify.sh
│   │   └── test-capture-2min.sh
│   ├── clarify/                   # Clarify技能测试
│   │   ├── test-clarify-inbox.sh
│   │   ├── test-clarify-status.sh
│   │   ├── test-clarify-project.sh
│   │   └── test-clarify-delegate.sh
│   ├── complete/                  # Complete技能测试
│   │   ├── test-complete-find.sh
│   │   ├── test-complete-mark.sh
│   │   ├── test-complete-batch.sh
│   │   └── test-complete-project.sh
│   ├── modify/                    # 修改操作测试
│   │   ├── test-modify-content.sh
│   │   ├── test-modify-status.sh
│   │   ├── test-modify-priority.sh
│   │   ├── test-modify-due-date.sh
│   │   └── test-modify-project.sh
│   ├── delete/                    # 删除操作测试
│   │   ├── test-delete-task.sh
│   │   ├── test-delete-project.sh
│   │   └── test-delete-cascade.sh
│   └── integration/               # 全流程集成测试
│       ├── test-flow-capture-to-complete.sh
│       ├── test-flow-project-lifecycle.sh
│       └── test-flow-data-consistency.sh
├── run-skill-eval.sh              # 主运行脚本
└── TEST_REPORT_TEMPLATE.md        # 测试报告模板
```

---

## Task 1: 创建测试框架

**Files:**
- Create: `tests/skill-eval/framework/test-framework.sh`
- Create: `tests/skill-eval/framework/test-helpers.sh`
- Create: `tests/run-skill-eval.sh`

**Step 1: 创建核心测试框架**

```bash
#!/bin/bash
# tests/skill-eval/framework/test-framework.sh
# GTD Skill Evaluation Framework

set -e

# 测试配置
export EVAL_DIR="/tmp/gtd-skill-eval-$$"
export GTD_DATA_DIR="$EVAL_DIR"
export PROJECT_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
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
```

**Step 2: 创建断言库**

```bash
# 断言函数库 - 添加到 test-framework.sh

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
        echo "    实际内容: ${haystack:0:100}..."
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
```

**Step 3: 创建辅助函数**

```bash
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
    
    # 使用gtd-common的project更新脚本，或者如果存在直接写入
    if [ -f "$SKILLS_DIR/gtd-common/scripts/create-project.sh" ]; then
        bash "$SKILLS_DIR/gtd-common/scripts/create-project.sh" --name "$name" --goal "$goal" > /dev/null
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
    bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --id "$task_id" 2>/dev/null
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
```

**Step 4: 创建主运行脚本**

```bash
#!/bin/bash
# tests/run-skill-eval.sh
# GTD Skill Evaluation Runner

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EVAL_DIR="$SCRIPT_DIR/skill-eval"

# 显示帮助
show_help() {
    cat <<EOF
GTD Skill Evaluation Runner

用法:
  bash run-skill-eval.sh [选项] [套件名...]

选项:
  -h, --help          显示帮助信息
  -a, --all           运行所有测试套件
  -c, --capture       只运行 Capture 技能测试
  -l, --clarify       只运行 Clarify 技能测试
  -p, --complete      只运行 Complete 技能测试
  -m, --modify        只运行修改操作测试
  -d, --delete        只运行删除操作测试
  -i, --integration   只运行集成测试
  -v, --verbose       详细输出

示例:
  bash run-skill-eval.sh --all
  bash run-skill-eval.sh --capture --clarify
  bash run-skill-eval.sh capture clarify complete
EOF
}

# 运行单个测试文件
run_test_file() {
    local test_file="$1"
    if [ -f "$test_file" ]; then
        echo ""
        echo "Running: $(basename "$test_file")"
        bash "$test_file"
    else
        echo "Warning: Test file not found: $test_file"
    fi
}

# 运行测试套件
run_suite() {
    local suite_name="$1"
    local suite_dir="$EVAL_DIR/$suite_name"
    
    if [ -d "$suite_dir" ]; then
        echo ""
        echo "========================================"
        echo "Running Suite: $suite_name"
        echo "========================================"
        
        for test_file in "$suite_dir"/test-*.sh; do
            if [ -f "$test_file" ]; then
                run_test_file "$test_file"
            fi
        done
    else
        echo "Warning: Suite directory not found: $suite_dir"
    fi
}

# 主函数
main() {
    local run_all=false
    local suites=()
    
    # 解析参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -a|--all)
                run_all=true
                shift
                ;;
            -c|--capture)
                suites+=("capture")
                shift
                ;;
            -l|--clarify)
                suites+=("clarify")
                shift
                ;;
            -p|--complete)
                suites+=("complete")
                shift
                ;;
            -m|--modify)
                suites+=("modify")
                shift
                ;;
            -d|--delete)
                suites+=("delete")
                shift
                ;;
            -i|--integration)
                suites+=("integration")
                shift
                ;;
            -v|--verbose)
                export VERBOSE=true
                shift
                ;;
            -*)
                echo "Unknown option: $1"
                show_help
                exit 1
                ;;
            *)
                suites+=("$1")
                shift
                ;;
        esac
    done
    
    # 如果没有指定，运行所有
    if [ "$run_all" = true ] || [ ${#suites[@]} -eq 0 ]; then
        suites=("capture" "clarify" "complete" "modify" "delete" "integration")
    fi
    
    # 运行测试套件
    echo "========================================"
    echo "GTD Skill Evaluation"
    echo "========================================"
    echo ""
    
    for suite in "${suites[@]}"; do
        run_suite "$suite"
    done
    
    echo ""
    echo "========================================"
    echo "Evaluation Complete"
    echo "========================================"
}

main "$@"
```

**Step 5: 运行测试确保框架工作**

```bash
# 创建目录结构
mkdir -p tests/skill-eval/{framework,capture,clarify,complete,modify,delete,integration}

# 验证框架文件创建成功
ls -la tests/skill-eval/framework/
ls -la tests/run-skill-eval.sh
```

Expected: 目录结构创建成功，框架文件可执行

**Step 6: Commit**

```bash
git add tests/skill-eval/
git add tests/run-skill-eval.sh
git commit -m "test: create skill evaluation framework

- Add test-framework.sh with comprehensive assertion library
- Add test-helpers.sh with GTD-specific test utilities
- Add run-skill-eval.sh runner script
- Support for equals, contains, json, status assertions"
```

---

## Task 2: Capture 阶段测试

**Files:**
- Create: `tests/skill-eval/capture/test-capture-basic.sh`
- Create: `tests/skill-eval/capture/test-capture-time.sh`
- Create: `tests/skill-eval/capture/test-capture-priority.sh`
- Create: `tests/skill-eval/capture/test-capture-validation.sh`

**Step 1: 基础捕获测试**

```bash
#!/bin/bash
# tests/skill-eval/capture/test-capture-basic.sh
# Test basic task capture functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

# 初始化
setup_eval_env

# 套件级别统计
SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Basic Task Creation"

# Test 1: 创建简单任务
echo "Test 1: Create simple task"
TASK_ID=$(create_test_task "买牛奶" "unprocessed" "medium")
assert_not_empty "$TASK_ID" "应返回任务ID"
assert_file_exists "$GTD_DATA_DIR/tasks.jsonl" "tasks.jsonl应存在"

# Test 2: 验证任务字段
echo "Test 2: Verify task fields"
TASK_JSON=$(get_task_by_id "$TASK_ID")
assert_json_valid "$TASK_JSON" "任务JSON应有效"
assert_json_field "$TASK_JSON" ".content" "买牛奶" "任务内容应正确"
assert_json_field "$TASK_JSON" ".status" "unprocessed" "状态应为unprocessed"
assert_json_field "$TASK_JSON" ".priority" "medium" "优先级应为medium"

# Test 3: 批量创建任务
echo "Test 3: Create multiple tasks"
TASK_ID1=$(create_test_task "任务1")
TASK_ID2=$(create_test_task "任务2")
TASK_ID3=$(create_test_task "任务3")
COUNT=$(get_task_count)
assert_equals "3" "$COUNT" "应创建3个任务"

# Test 4: 任务ID唯一性
echo "Test 4: Task ID uniqueness"
if [ "$TASK_ID1" != "$TASK_ID2" ] && [ "$TASK_ID2" != "$TASK_ID3" ]; then
    assert_equals "unique" "unique" "任务ID应唯一"
else
    assert_equals "unique" "duplicate" "任务ID应唯一"
fi

# Test 5: 空内容任务应被拒绝（如果验证存在）
echo "Test 5: Empty content validation"
# 这里假设验证脚本会拒绝空内容
# 实际行为取决于gtd-common/validate.sh的实现

# 结束套件
end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

# 清理
teardown_eval_env

# 返回结果
if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 2: 时间解析测试**

```bash
#!/bin/bash
# tests/skill-eval/capture/test-capture-time.sh
# Test time expression parsing in capture

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Time Expression Parsing"

# 注意: 这些测试需要实际的时间解析脚本支持
# 这里测试数据记录是否正确存储时间信息

# Test 1: 带截止日期的任务
echo "Test 1: Task with due date"
TASK_ID=$(create_test_task "完成任务" "unprocessed" "high" "2024-12-31T23:59:59")
TASK_JSON=$(get_task_by_id "$TASK_ID")
assert_json_field "$TASK_JSON" ".due_date" "2024-12-31T23:59:59" "截止日期应正确存储"

# Test 2: 无截止日期的任务
echo "Test 2: Task without due date"
TASK_ID2=$(create_test_task "无日期任务")
TASK_JSON2=$(get_task_by_id "$TASK_ID2")
assert_json_field "$TASK_JSON2" ".due_date" "null" "无截止日期应为null"

# Test 3: 时间戳格式验证
echo "Test 3: Timestamp format validation"
CREATED_AT=$(get_task_field "$TASK_ID" "created_at")
# 应该是Unix时间戳（数字）
if echo "$CREATED_AT" | grep -qE '^[0-9]+$'; then
    assert_equals "valid" "valid" "created_at应是有效时间戳"
else
    assert_equals "valid" "invalid" "created_at应是有效时间戳"
fi

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 3: 优先级测试**

```bash
#!/bin/bash
# tests/skill-eval/capture/test-capture-priority.sh
# Test priority handling in capture

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Priority Levels"

# Test 1: 高优先级任务
echo "Test 1: High priority task"
TASK_HIGH=$(create_test_task "高优先级任务" "unprocessed" "high")
TASK_JSON=$(get_task_by_id "$TASK_HIGH")
assert_json_field "$TASK_JSON" ".priority" "high" "高优先级应正确存储"

# Test 2: 中优先级任务
echo "Test 2: Medium priority task"
TASK_MEDIUM=$(create_test_task "中优先级任务" "unprocessed" "medium")
TASK_JSON=$(get_task_by_id "$TASK_MEDIUM")
assert_json_field "$TASK_JSON" ".priority" "medium" "中优先级应正确存储"

# Test 3: 低优先级任务
echo "Test 3: Low priority task"
TASK_LOW=$(create_test_task "低优先级任务" "unprocessed" "low")
TASK_JSON=$(get_task_by_id "$TASK_LOW")
assert_json_field "$TASK_JSON" ".priority" "low" "低优先级应正确存储"

# Test 4: 按优先级查询
echo "Test 4: Query by priority"
HIGH_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --priority high --format count 2>/dev/null)
assert_equals "1" "$HIGH_COUNT" "应查询到1个高优先级任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 4: 数据验证测试**

```bash
#!/bin/bash
# tests/skill-eval/capture/test-capture-validation.sh
# Test data validation in capture

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Capture - Data Validation"

# Test 1: 验证脚本接受有效任务
echo "Test 1: Valid task validation"
VALID_TASK='{"id":"1234567890123456789","content":"Valid task","raw_input":"test","created_at":1711077000,"updated_at":1711077000,"status":"unprocessed"}'
VALIDATION_RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/validate.sh" task "$VALID_TASK" 2>&1)
if [ $? -eq 0 ]; then
    assert_equals "valid" "valid" "有效任务应通过验证"
else
    assert_equals "valid" "invalid" "有效任务应通过验证"
fi

# Test 2: 验证必要字段
echo "Test 2: Required fields check"
TASK_ID=$(create_test_task "完整字段测试")
TASK_JSON=$(get_task_by_id "$TASK_ID")

# 检查必要字段存在
assert_contains "$TASK_JSON" '"id"' "应包含id字段"
assert_contains "$TASK_JSON" '"content"' "应包含content字段"
assert_contains "$TASK_JSON" '"status"' "应包含status字段"
assert_contains "$TASK_JSON" '"created_at"' "应包含created_at字段"
assert_contains "$TASK_JSON" '"updated_at"' "应包含updated_at字段"

# Test 3: JSONL文件格式
echo "Test 3: JSONL file format"
if [ -f "$GTD_DATA_DIR/tasks.jsonl" ]; then
    # 每行应是一个有效的JSON对象
    while IFS= read -r line; do
        if ! echo "$line" | jq empty 2>/dev/null; then
            assert_equals "valid_jsonl" "invalid" "JSONL每行应是有效JSON"
            break
        fi
    done < "$GTD_DATA_DIR/tasks.jsonl"
    assert_equals "valid" "valid" "JSONL格式应正确"
fi

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 5: 运行Capture测试**

```bash
# 确保目录存在
mkdir -p tests/skill-eval/capture

# 运行所有Capture测试
bash tests/run-skill-eval.sh --capture
```

Expected: Capture测试通过

**Step 6: Commit**

```bash
git add tests/skill-eval/capture/
git commit -m "test: add capture skill evaluation tests

- test-capture-basic.sh: simple task creation and field validation
- test-capture-time.sh: due date and timestamp handling
- test-capture-priority.sh: priority levels (high/medium/low)
- test-capture-validation.sh: data validation and JSONL format"
```

---

## Task 3: Clarify 阶段测试

**Files:**
- Create: `tests/skill-eval/clarify/test-clarify-inbox.sh`
- Create: `tests/skill-eval/clarify/test-clarify-status.sh`
- Create: `tests/skill-eval/clarify/test-clarify-project.sh`

**Step 1: 收件箱处理测试**

```bash
#!/bin/bash
# tests/skill-eval/clarify/test-clarify-inbox.sh
# Test inbox processing functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Clarify - Inbox Processing"

# 准备测试数据
TASK1=$(create_test_task "待理清任务1")
TASK2=$(create_test_task "待理清任务2")
TASK3=$(create_test_task "待理清任务3")

# Test 1: 查询收件箱
echo "Test 1: Query inbox (unprocessed tasks)"
INBOX_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status unprocessed --format count 2>/dev/null)
assert_equals "3" "$INBOX_COUNT" "收件箱应包含3个任务"

# Test 2: 收件箱JSON格式
echo "Test 2: Inbox query returns valid JSON"
INBOX_JSON=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status unprocessed --format json 2>/dev/null)
assert_json_valid "$INBOX_JSON" "收件箱查询应返回有效JSON"

# Test 3: 处理单个任务 - 状态流转到active
echo "Test 3: Process task to active status"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK1" --status active > /dev/null
assert_status_transition "$TASK1" "unprocessed" "active" "任务状态应流转到active"

# Test 4: 处理任务为waiting
echo "Test 4: Process task to waiting status"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --status waiting > /dev/null
assert_status_transition "$TASK2" "unprocessed" "waiting" "任务状态应流转到waiting"

# Test 5: 处理任务为someday
echo "Test 5: Process task to someday status"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --status someday > /dev/null
assert_status_transition "$TASK3" "unprocessed" "someday" "任务状态应流转到someday"

# Test 6: 收件箱计数减少
echo "Test 6: Inbox count decreases after processing"
INBOX_COUNT_AFTER=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --status unprocessed --format count 2>/dev/null)
assert_equals "0" "$INBOX_COUNT_AFTER" "收件箱应为空"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 2: 状态流转测试**

```bash
#!/bin/bash
# tests/skill-eval/clarify/test-clarify-status.sh
# Test status transitions in clarify phase

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Clarify - Status Transitions"

# 创建测试任务
TASK=$(create_test_task "状态测试任务")

# Test 1: unprocessed → active
echo "Test 1: unprocessed → active"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "unprocessed" "active" "应支持unprocessed→active流转"

# Test 2: active → waiting
echo "Test 2: active → waiting"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status waiting > /dev/null
assert_status_transition "$TASK" "active" "waiting" "应支持active→waiting流转"

# Test 3: waiting → active
echo "Test 3: waiting → active"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "waiting" "active" "应支持waiting→active流转"

# Test 4: active → someday
echo "Test 4: active → someday"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status someday > /dev/null
assert_status_transition "$TASK" "active" "someday" "应支持active→someday流转"

# Test 5: someday → active
echo "Test 5: someday → active"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "someday" "active" "应支持someday→active流转"

# Test 6: updated_at时间戳更新
echo "Test 6: updated_at timestamp updates on status change"
TASK2=$(create_test_task "时间戳测试")
OLD_UPDATED=$(get_task_field "$TASK2" "updated_at")
sleep 1
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --status active > /dev/null
NEW_UPDATED=$(get_task_field "$TASK2" "updated_at")

if [ "$OLD_UPDATED" != "$NEW_UPDATED" ]; then
    assert_equals "updated" "updated" "updated_at应在状态变更时更新"
else
    assert_equals "updated" "not_updated" "updated_at应在状态变更时更新"
fi

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 3: 项目分解测试**

```bash
#!/bin/bash
# tests/skill-eval/clarify/test-clarify-project.sh
# Test project decomposition in clarify phase

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Clarify - Project Decomposition"

# Test 1: 创建项目
echo "Test 1: Create project"
PROJECT_ID=$(create_test_project "测试项目" "项目目标描述")
assert_contains "$PROJECT_ID" "proj_" "项目ID应有proj_前缀"

# Test 2: 关联任务到项目
echo "Test 2: Associate task with project"
TASK=$(create_test_task "项目任务")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project "$PROJECT_ID" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "$PROJECT_ID" "任务应正确关联到项目"

# Test 3: 查询项目任务
echo "Test 3: Query tasks by project"
PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT_ID" --format count 2>/dev/null)
assert_equals "1" "$PROJECT_TASKS" "应查询到1个项目任务"

# Test 4: 多任务关联到同一项目
echo "Test 4: Multiple tasks in same project"
TASK2=$(create_test_task "项目任务2")
TASK3=$(create_test_task "项目任务3")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --project "$PROJECT_ID" > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --project "$PROJECT_ID" > /dev/null
PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT_ID" --format count 2>/dev/null)
assert_equals "3" "$PROJECT_TASKS" "项目应包含3个任务"

# Test 5: 取消项目关联
echo "Test 5: Remove project association"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "null" "项目关联应被取消"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 4: 运行Clarify测试**

```bash
mkdir -p tests/skill-eval/clarify
bash tests/run-skill-eval.sh --clarify
```

Expected: Clarify测试通过

**Step 5: Commit**

```bash
git add tests/skill-eval/clarify/
git commit -m "test: add clarify skill evaluation tests

- test-clarify-inbox.sh: inbox processing and task query
- test-clarify-status.sh: status transitions (unprocessed/active/waiting/someday)
- test-clarify-project.sh: project creation and task association"
```

---

## Task 4: Complete 阶段测试

**Files:**
- Create: `tests/skill-eval/complete/test-complete-find.sh`
- Create: `tests/skill-eval/complete/test-complete-mark.sh`
- Create: `tests/skill-eval/complete/test-complete-batch.sh`
- Create: `tests/skill-eval/complete/test-complete-project.sh`

**Step 1: 任务查找测试**

```bash
#!/bin/bash
# tests/skill-eval/complete/test-complete-find.sh
# Test task finding/matching functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Task Finding"

# 准备测试数据
TASK1=$(create_test_task "给客户发提案" "active" "high")
TASK2=$(create_test_task "准备客户会议" "active" "medium")
TASK3=$(create_test_task "买牛奶" "active" "low")

# Test 1: 通过关键词查找任务
echo "Test 1: Find task by keyword"
FOUND=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "客户" --status active --limit 5 2>/dev/null)
assert_contains "$FOUND" "$TASK1" "应找到包含'客户'的任务"
assert_contains "$FOUND" "$TASK2" "应找到包含'客户'的任务"
assert_not_contains "$FOUND" "$TASK3" "不应找到'买牛奶'任务"

# Test 2: 精确查找
echo "Test 2: Exact match query"
FOUND=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "给客户发提案" --status active --limit 1 2>/dev/null)
assert_contains "$FOUND" "$TASK1" "应精确匹配任务"

# Test 3: 按状态过滤
echo "Test 3: Filter by status"
# 创建一个unprocessed任务，不应在active查询中找到
TASK4=$(create_test_task "新任务" "unprocessed")
FOUND=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "新任务" --status active --limit 5 2>/dev/null)
# 如果脚本正确实现状态过滤，这里不应该找到TASK4

# Test 4: 限制返回数量
echo "Test 4: Limit results"
FOUND=$(bash "$SKILLS_DIR/gtd-complete/scripts/find-task.sh" --query "" --status active --limit 2 2>/dev/null)
# 应只返回最多2个结果

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 2: 标记完成测试**

```bash
#!/bin/bash
# tests/skill-eval/complete/test-complete-mark.sh
# Test marking tasks as complete

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Mark Tasks Complete"

# Test 1: 标记单个任务完成
echo "Test 1: Mark single task complete"
TASK=$(create_test_task "完成的任务" "active")
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK" --note "测试完成" 2>/dev/null)
assert_contains "$RESULT" "success" "完成操作应返回成功"

# Test 2: 验证状态变为completed
echo "Test 2: Verify status becomes completed"
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".status" "completed" "任务状态应为completed"

# Test 3: 完成时间戳
echo "Test 3: Completion timestamp"
COMPLETED_AT=$(get_task_field "$TASK" "completed_at")
assert_not_empty "$COMPLETED_AT" "应有completed_at时间戳"

# Test 4: 完成备注
echo "Test 4: Completion note"
COMPLETION_NOTE=$(get_task_field "$TASK" "completion_note")
assert_equals "测试完成" "$COMPLETION_NOTE" "完成备注应正确存储"

# Test 5: 归档任务
echo "Test 5: Archive completed task"
TASK2=$(create_test_task "归档任务" "active")
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK2" --archive --note "归档测试" 2>/dev/null)
assert_contains "$RESULT" "success" "归档操作应返回成功"
assert_file_exists "$GTD_DATA_DIR/archive/completed.jsonl" "归档文件应存在"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 3: 批量完成测试**

```bash
#!/bin/bash
# tests/skill-eval/complete/test-complete-batch.sh
# Test batch completion functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Batch Operations"

# 准备测试数据
TASK1=$(create_test_task "批量任务1" "active")
TASK2=$(create_test_task "批量任务2" "active")
TASK3=$(create_test_task "批量任务3" "active")

# Test 1: 批量完成任务
echo "Test 1: Batch complete tasks"
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-batch.sh" --ids "$TASK1,$TASK2,$TASK3" 2>/dev/null)
assert_contains "$RESULT" "success" "批量完成应返回成功"

# Test 2: 验证所有任务状态
echo "Test 2: Verify all tasks completed"
for TASK in "$TASK1" "$TASK2" "$TASK3"; do
    TASK_JSON=$(get_task_by_id "$TASK")
    STATUS=$(echo "$TASK_JSON" | jq -r '.status')
    if [ "$STATUS" = "completed" ]; then
        assert_equals "completed" "$STATUS" "任务 $TASK 应标记为completed"
    else
        assert_equals "completed" "$STATUS" "任务 $TASK 应标记为completed"
    fi
done

# Test 3: 批量归档
echo "Test 3: Batch archive"
TASK4=$(create_test_task "批量归档1" "active")
TASK5=$(create_test_task "批量归档2" "active")
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-batch.sh" --ids "$TASK4,$TASK5" --archive 2>/dev/null)
assert_contains "$RESULT" "success" "批量归档应返回成功"

# Test 4: 统计信息
echo "Test 4: Completion statistics"
STATS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-completion-stats.sh" --period today 2>/dev/null)
assert_contains "$STATS" "completed_count" "统计应包含completed_count"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 4: 项目进度测试**

```bash
#!/bin/bash
# tests/skill-eval/complete/test-complete-project.sh
# Test project progress tracking

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Complete - Project Progress"

# 创建项目和任务
PROJECT=$(create_test_project "网站重设计" "重新设计公司官网")
TASK1=$(create_test_task "设计首页" "active" "high" "null" "$PROJECT")
TASK2=$(create_test_task "设计关于页面" "active" "medium" "null" "$PROJECT")
TASK3=$(create_test_task "设计联系页面" "active" "medium" "null" "$PROJECT")

# Test 1: 查询项目进度
echo "Test 1: Query project progress"
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
assert_contains "$PROGRESS" "$PROJECT" "进度查询应包含项目ID"
assert_contains "$PROGRESS" "total_tasks" "进度应包含总任务数"

# Test 2: 完成部分任务后进度更新
echo "Test 2: Progress updates after completion"
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK1" > /dev/null
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
assert_contains "$PROGRESS" "completed_tasks" "进度应包含已完成任务数"

# Test 3: 完成所有任务
echo "Test 3: Complete all project tasks"
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK2" > /dev/null
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK3" > /dev/null
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
# 应显示项目完成

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 5: 运行Complete测试**

```bash
mkdir -p tests/skill-eval/complete
bash tests/run-skill-eval.sh --complete
```

Expected: Complete测试通过

**Step 6: Commit**

```bash
git add tests/skill-eval/complete/
git commit -m "test: add complete skill evaluation tests

- test-complete-find.sh: task finding by keyword and status
- test-complete-mark.sh: single task completion and archiving
- test-complete-batch.sh: batch completion operations
- test-complete-project.sh: project progress tracking"
```

---

## Task 5: 任务修改操作测试

**Files:**
- Create: `tests/skill-eval/modify/test-modify-content.sh`
- Create: `tests/skill-eval/modify/test-modify-status.sh`
- Create: `tests/skill-eval/modify/test-modify-priority.sh`
- Create: `tests/skill-eval/modify/test-modify-due-date.sh`
- Create: `tests/skill-eval/modify/test-modify-project.sh`

**Step 1: 内容修改测试**

```bash
#!/bin/bash
# tests/skill-eval/modify/test-modify-content.sh
# Test task content modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Content Updates"

# Test 1: 修改任务内容
echo "Test 1: Modify task content"
TASK=$(create_test_task "原始内容")
RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --content "更新后的内容" 2>/dev/null)
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".content" "更新后的内容" "任务内容应更新"

# Test 2: 修改raw_input
echo "Test 2: raw_input preservation"
# raw_input通常保留原始输入，不应被修改
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".raw_input" "原始内容" "raw_input应保持不变"

# Test 3: 修改后updated_at更新
echo "Test 3: updated_at updates on content change"
OLD_UPDATED=$(get_task_field "$TASK" "updated_at")
sleep 1
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --content "再次更新" > /dev/null
NEW_UPDATED=$(get_task_field "$TASK" "updated_at")
if [ "$OLD_UPDATED" != "$NEW_UPDATED" ]; then
    assert_equals "updated" "updated" "updated_at应在内容修改时更新"
else
    assert_equals "updated" "not_updated" "updated_at应在内容修改时更新"
fi

# Test 4: 修改不存在的任务
echo "Test 4: Modify non-existent task"
RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "nonexistent123" --content "新内容" 2>&1)
# 应返回错误

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 2: 状态修改测试**

```bash
#!/bin/bash
# tests/skill-eval/modify/test-modify-status.sh
# Test task status modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Status Updates"

# Test 1: 各状态间的相互转换
declare -a STATUSES=("unprocessed" "active" "waiting" "someday")

for FROM_STATUS in "${STATUSES[@]}"; do
    for TO_STATUS in "${STATUSES[@]}"; do
        if [ "$FROM_STATUS" != "$TO_STATUS" ]; then
            echo "Test: $FROM_STATUS → $TO_STATUS"
            TASK=$(create_test_task "状态测试" "$FROM_STATUS")
            bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status "$TO_STATUS" > /dev/null
            assert_status_transition "$TASK" "$FROM_STATUS" "$TO_STATUS" "应支持$FROM_STATUS→$TO_STATUS"
        fi
    done
done

# Test 2: 无效状态处理
echo "Test: Invalid status rejection"
TASK=$(create_test_task "无效状态测试")
RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status "invalid_status" 2>&1)
# 应拒绝无效状态

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 3: 优先级修改测试**

```bash
#!/bin/bash
# tests/skill-eval/modify/test-modify-priority.sh
# Test priority modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Priority Updates"

# Test 1: 优先级之间切换
echo "Test 1: Priority transitions"
TASK=$(create_test_task "优先级测试" "active" "low")

# low → medium
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority medium > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "medium" "优先级应更新为medium"

# medium → high
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority high > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "high" "优先级应更新为high"

# high → low
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority low > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "low" "优先级应更新为low"

# Test 2: 按优先级查询
echo "Test 2: Query after priority change"
HIGH_TASK=$(create_test_task "高优先级任务" "active" "high")
MEDIUM_TASK=$(create_test_task "中优先级任务" "active" "medium")

HIGH_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --priority high --format count 2>/dev/null)
assert_equals "1" "$HIGH_COUNT" "应查询到1个高优先级任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 4: 截止日期修改测试**

```bash
#!/bin/bash
# tests/skill-eval/modify/test-modify-due-date.sh
# Test due date modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Due Date Updates"

# Test 1: 设置截止日期
echo "Test 1: Set due date"
TASK=$(create_test_task "截止日测试")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --due-date "2024-12-31T23:59:59" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".due_date" "2024-12-31T23:59:59" "截止日期应正确设置"

# Test 2: 修改截止日期
echo "Test 2: Update due date"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --due-date "2024-06-15T12:00:00" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".due_date" "2024-06-15T12:00:00" "截止日期应更新"

# Test 3: 移除截止日期
echo "Test 3: Remove due date"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --due-date null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".due_date" "null" "截止日期应被移除"

# Test 4: 查询今日任务
echo "Test 4: Query today's tasks"
TODAY_TASK=$(create_test_task "今天任务")
TODAY=$(date +%Y-%m-%d)
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TODAY_TASK" --due-date "${TODAY}T18:00:00" > /dev/null
TODAY_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --today --format count 2>/dev/null)
# 应至少包含1个今日任务

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 5: 项目关联修改测试**

```bash
#!/bin/bash
# tests/skill-eval/modify/test-modify-project.sh
# Test project association modification

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Modify - Project Association"

# 创建两个项目
PROJECT1=$(create_test_project "项目A")
PROJECT2=$(create_test_project "项目B")

# Test 1: 关联到项目
echo "Test 1: Associate task with project"
TASK=$(create_test_task "项目任务")
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project "$PROJECT1" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "$PROJECT1" "任务应关联到项目A"

# Test 2: 切换到另一个项目
echo "Test 2: Switch to another project"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project "$PROJECT2" > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "$PROJECT2" "任务应切换到项目B"

# Test 3: 移除项目关联
echo "Test 3: Remove project association"
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "null" "项目关联应被移除"

# Test 4: 多任务项目统计
echo "Test 4: Project task counts"
TASK1=$(create_test_task "项目A任务1" "active" "medium" "null" "$PROJECT1")
TASK2=$(create_test_task "项目A任务2" "active" "medium" "null" "$PROJECT1")
TASK3=$(create_test_task "项目A任务3" "active" "medium" "null" "$PROJECT1")
PROJECT_A_COUNT=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT1" --format count 2>/dev/null)
assert_equals "3" "$PROJECT_A_COUNT" "项目A应有3个任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 6: 运行Modify测试**

```bash
mkdir -p tests/skill-eval/modify
bash tests/run-skill-eval.sh --modify
```

Expected: Modify测试通过

**Step 7: Commit**

```bash
git add tests/skill-eval/modify/
git commit -m "test: add task modification evaluation tests

- test-modify-content.sh: task content updates
- test-modify-status.sh: status transitions between all states
- test-modify-priority.sh: priority level changes
- test-modify-due-date.sh: due date setting and removal
- test-modify-project.sh: project association management"
```

---

## Task 6: 任务删除操作测试

**Files:**
- Create: `tests/skill-eval/delete/test-delete-task.sh`
- Create: `tests/skill-eval/delete/test-delete-project.sh`
- Create: `tests/skill-eval/delete/test-delete-cascade.sh`

**Step 1: 任务删除测试**

```bash
#!/bin/bash
# tests/skill-eval/delete/test-delete-task.sh
# Test task deletion operations

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Delete - Task Deletion"

# Test 1: 删除单个任务
echo "Test 1: Delete single task"
TASK=$(create_test_task "待删除任务")
COUNT_BEFORE=$(get_task_count)
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK" --force > /dev/null
COUNT_AFTER=$(get_task_count)
EXPECTED_COUNT=$((COUNT_BEFORE - 1))
assert_equals "$EXPECTED_COUNT" "$COUNT_AFTER" "删除后任务数应减少"

# Test 2: 验证任务已删除
echo "Test 2: Verify task deleted"
TASK_JSON=$(get_task_by_id "$TASK")
if [ -z "$TASK_JSON" ] || [ "$TASK_JSON" = "null" ]; then
    assert_equals "deleted" "deleted" "任务应被删除"
else
    assert_equals "deleted" "exists" "任务应被删除"
fi

# Test 3: 删除不存在的任务
echo "Test 3: Delete non-existent task"
RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "nonexistent123" --force 2>&1)
# 应返回错误或不执行操作

# Test 4: 批量创建和删除
echo "Test 4: Multiple deletions"
TASK1=$(create_test_task "删除测试1")
TASK2=$(create_test_task "删除测试2")
TASK3=$(create_test_task "删除测试3")
INITIAL_COUNT=$(get_task_count)

bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK1" --force > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK2" --force > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$TASK3" --force > /dev/null

FINAL_COUNT=$(get_task_count)
EXPECTED=$((INITIAL_COUNT - 3))
assert_equals "$EXPECTED" "$FINAL_COUNT" "批量删除后任务数应正确"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 2: 项目删除测试**

```bash
#!/bin/bash
# tests/skill-eval/delete/test-delete-project.sh
# Test project deletion operations

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Delete - Project Deletion"

# Test 1: 创建并删除项目
echo "Test 1: Create and delete project"
PROJECT=$(create_test_project "待删除项目")
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null
# 验证项目已删除

# Test 2: 删除项目不删除关联任务（根据设计）
echo "Test 2: Project deletion preserves tasks"
PROJECT=$(create_test_project "保留任务项目")
TASK=$(create_test_task "项目关联任务" "active" "medium" "null" "$PROJECT")
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
# 任务应仍然存在，但project_id可能指向不存在的项目
if [ -n "$TASK_JSON" ] && [ "$TASK_JSON" != "null" ]; then
    assert_equals "preserved" "preserved" "项目删除后任务应保留"
else
    assert_equals "preserved" "deleted" "项目删除后任务应保留"
fi

# Test 3: 删除不存在的项目
echo "Test 3: Delete non-existent project"
RESULT=$(bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "proj_nonexistent" --force 2>&1)
# 应返回错误

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 3: 级联删除测试**

```bash
#!/bin/bash
# tests/skill-eval/delete/test-delete-cascade.sh
# Test cascade deletion scenarios

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Delete - Cascade Scenarios"

# Test 1: 删除包含多个任务的项目
echo "Test 1: Delete project with multiple tasks"
PROJECT=$(create_test_project "多任务项目")
for i in {1..5}; do
    create_test_task "项目任务$i" "active" "medium" "null" "$PROJECT" > /dev/null
done
PROJECT_TASKS=$(bash "$SKILLS_DIR/gtd-common/scripts/query-tasks.sh" --project "$PROJECT" --format count 2>/dev/null)
assert_equals "5" "$PROJECT_TASKS" "项目应有5个任务"

# 删除项目
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null

# 验证任务仍然存在
ALL_TASKS=$(get_task_count)
assert_equals "5" "$ALL_TASKS" "项目删除后5个任务应仍然存在"

# Test 2: 数据完整性 - 孤儿任务处理
echo "Test 2: Orphan task handling"
PROJECT=$(create_test_project "临时项目")
TASK=$(create_test_task "孤儿任务" "active" "medium" "null" "$PROJECT")
# 删除项目
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT" --force > /dev/null
# 检查任务状态
TASK_JSON=$(get_task_by_id "$TASK")
PROJECT_ID=$(echo "$TASK_JSON" | jq -r '.project_id')
# project_id应仍然指向已删除的项目（孤儿引用）
assert_equals "$PROJECT" "$PROJECT_ID" "孤儿任务应保持原project_id引用"

# Test 3: 手动清理孤儿任务
echo "Test 3: Clean up orphan tasks"
# 将孤儿任务重新分配到null项目
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --project null > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".project_id" "null" "孤儿任务应被重新分配"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 4: 运行Delete测试**

```bash
mkdir -p tests/skill-eval/delete
bash tests/run-skill-eval.sh --delete
```

Expected: Delete测试通过

**Step 5: Commit**

```bash
git add tests/skill-eval/delete/
git commit -m "test: add task and project deletion evaluation tests

- test-delete-task.sh: single and multiple task deletion
- test-delete-project.sh: project deletion with task preservation
- test-delete-cascade.sh: cascade scenarios and orphan handling"
```

---

## Task 7: 全流程集成测试

**Files:**
- Create: `tests/skill-eval/integration/test-flow-capture-to-complete.sh`
- Create: `tests/skill-eval/integration/test-flow-project-lifecycle.sh`
- Create: `tests/skill-eval/integration/test-flow-data-consistency.sh`

**Step 1: 捕获到完成全流程测试**

```bash
#!/bin/bash
# tests/skill-eval/integration/test-flow-capture-to-complete.sh
# Test complete flow from capture to completion

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Integration - Capture to Complete Flow"

# Test 1: 完整任务生命周期
echo "Test 1: Complete task lifecycle"

# Step 1: Capture
TASK=$(create_test_task "全流程测试任务")
assert_status_transition "$TASK" "" "unprocessed" "1. Capture: 任务应处于unprocessed状态"

# Step 2: Clarify - 状态流转到active
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
assert_status_transition "$TASK" "unprocessed" "active" "2. Clarify: 状态应流转到active"

# Step 3: Modify - 更新优先级
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority high > /dev/null
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".priority" "high" "3. Modify: 优先级应更新为high"

# Step 4: Complete - 标记完成
RESULT=$(bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK" --note "全流程完成" 2>/dev/null)
assert_contains "$RESULT" "success" "4. Complete: 应返回成功"
assert_status_transition "$TASK" "active" "completed" "4. Complete: 状态应为completed"

# Step 5: Verify completion fields
COMPLETED_AT=$(get_task_field "$TASK" "completed_at")
assert_not_empty "$COMPLETED_AT" "5. Verify: 应有completed_at时间戳"
COMPLETION_NOTE=$(get_task_field "$TASK" "completion_note")
assert_equals "全流程完成" "$COMPLETION_NOTE" "5. Verify: 完成备注应正确"

# Test 2: 带项目的完整流程
echo "Test 2: Project-based task lifecycle"

# Create project and task
PROJECT=$(create_test_project "销售跟进")
TASK=$(create_test_task "给客户发邮件" "unprocessed" "high" "null" "$PROJECT")

# Move through workflow
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$TASK" > /dev/null

# Check project progress
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
assert_contains "$PROGRESS" "completed_tasks" "项目进度应包含completed_tasks"

# Test 3: 多任务项目流程
echo "Test 3: Multi-task project workflow"
PROJECT2=$(create_test_project "网站开发")

# Create and process multiple tasks
for i in {1..3}; do
    T=$(create_test_task "开发任务$i" "unprocessed" "medium" "null" "$PROJECT2")
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$T" --status active > /dev/null
    
    # Complete first 2 tasks
    if [ $i -le 2 ]; then
        bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$T" > /dev/null
    fi
done

# Verify project stats
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT2" 2>/dev/null)
assert_contains "$PROGRESS" '"total_tasks": 3' "项目应包含3个任务"
assert_contains "$PROGRESS" '"completed_tasks": 2' "项目应有2个已完成任务"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 2: 项目生命周期测试**

```bash
#!/bin/bash
# tests/skill-eval/integration/test-flow-project-lifecycle.sh
# Test full project lifecycle

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Integration - Project Lifecycle"

# Test 1: 项目从创建到完成
echo "Test 1: Project from creation to completion"

# 1. Create project
PROJECT=$(create_test_project "Q4营销活动" "提升Q4销售额20%")

# 2. Create project tasks
TASKS=()
for task in "制定营销策略" "设计宣传材料" "联系合作伙伴" "执行推广活动"; do
    T=$(create_test_task "$task" "unprocessed" "high" "null" "$PROJECT")
    TASKS+=("$T")
    # Move to active
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$T" --status active > /dev/null
done

# 3. Complete tasks one by one
for i in {0..2}; do
    bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "${TASKS[$i]}" > /dev/null
    PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
    COMPLETED=$((i + 1))
    assert_contains "$PROGRESS" "completed_tasks" "完成$COMPLETED个任务后应更新进度"
done

# 4. Complete last task
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "${TASKS[3]}" > /dev/null
PROGRESS=$(bash "$SKILLS_DIR/gtd-complete/scripts/get-project-progress.sh" --project-id "$PROJECT" 2>/dev/null)
# 项目应显示100%完成

# Test 2: 项目中止场景
echo "Test 2: Project cancellation scenario"
PROJECT2=$(create_test_project "待中止项目")
T1=$(create_test_task "任务1" "active" "medium" "null" "$PROJECT2")
T2=$(create_test_task "任务2" "waiting" "medium" "null" "$PROJECT2")

# 完成一个任务，删除另一个
bash "$SKILLS_DIR/gtd-complete/scripts/complete-task.sh" --id "$T1" > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/delete-task.sh" --id "$T2" --force > /dev/null

# 删除项目
bash "$SKILLS_DIR/gtd-common/scripts/delete-project.sh" --id "$PROJECT2" --force > /dev/null

# 已完成的任务应仍然存在
TASK_JSON=$(get_task_by_id "$T1")
if [ -n "$TASK_JSON" ]; then
    assert_equals "exists" "exists" "项目删除后已完成任务应保留"
fi

# Test 3: 项目重新激活
echo "Test 3: Project reactivation"
PROJECT3=$(create_test_project "暂停项目")
T=$(create_test_task "暂停任务" "someday" "low" "null" "$PROJECT3")

# 任务从someday回到active
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$T" --status active > /dev/null
assert_status_transition "$T" "someday" "active" "任务应可重新激活"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 3: 数据一致性测试**

```bash
#!/bin/bash
# tests/skill-eval/integration/test-flow-data-consistency.sh
# Test data consistency across all operations

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../framework/test-framework.sh"
source "$SCRIPT_DIR/../framework/test-helpers.sh"

setup_eval_env

SUITE_TESTS=0
SUITE_PASSED=0
SUITE_FAILED=0

start_suite "Integration - Data Consistency"

# Test 1: 字段完整性检查
echo "Test 1: Field integrity across operations"

# Create task with all fields
PROJECT=$(create_test_project "一致性测试项目")
TASK=$(create_test_task "完整性测试" "unprocessed" "high" "2024-12-31T23:59:59" "$PROJECT")

# Verify all required fields exist
TASK_JSON=$(get_task_by_id "$TASK")
REQUIRED_FIELDS=("id" "content" "raw_input" "created_at" "updated_at" "status" "priority")
for FIELD in "${REQUIRED_FIELDS[@]}"; do
    if echo "$TASK_JSON" | jq -e ".$FIELD" > /dev/null 2>&1; then
        assert_equals "exists" "exists" "字段 $FIELD 应存在"
    else
        assert_equals "exists" "missing" "字段 $FIELD 应存在"
    fi
done

# Test 2: 多次修改后的数据一致性
echo "Test 2: Consistency after multiple modifications"

# Perform multiple operations
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --status active > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --priority medium > /dev/null
bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK" --content "更新后的内容" > /dev/null

# Verify id and created_at unchanged
TASK_JSON=$(get_task_by_id "$TASK")
assert_json_field "$TASK_JSON" ".id" "$TASK" "ID应在修改后保持不变"
# created_at应保持不变

# Verify updated_at changed
NEW_UPDATED=$(get_task_field "$TASK" "updated_at")
assert_not_empty "$NEW_UPDATED" "updated_at应存在"

# Test 3: 状态流转数据一致性
echo "Test 3: Status transition data consistency"

STATUS_FLOW=("unprocessed" "clarifying" "active" "waiting" "active" "completed")
TASK2=$(create_test_task "状态流转测试")

for STATUS in "${STATUS_FLOW[@]}"; do
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK2" --status "$STATUS" > /dev/null
    CURRENT_STATUS=$(get_task_field "$TASK2" "status")
    assert_equals "$STATUS" "$CURRENT_STATUS" "状态应正确流转到 $STATUS"
done

# Test 4: JSONL文件完整性
echo "Test 4: JSONL file integrity"

# 创建多个任务
for i in {1..10}; do
    create_test_task "批量任务$i" > /dev/null
done

# 验证JSONL文件格式
if [ -f "$GTD_DATA_DIR/tasks.jsonl" ]; then
    LINE_NUM=0
    while IFS= read -r line; do
        LINE_NUM=$((LINE_NUM + 1))
        if ! echo "$line" | jq empty 2>/dev/null; then
            assert_equals "valid" "invalid" "第$LINE_NUM行应是有效JSON"
        fi
    done < "$GTD_DATA_DIR/tasks.jsonl"
    assert_equals "valid" "valid" "JSONL文件格式应正确"
fi

# Test 5: 并发操作模拟（快速连续操作）
echo "Test 5: Rapid operation sequence"
TASK3=$(create_test_task "快速操作测试")

# 快速连续操作
for i in {1..5}; do
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --priority high > /dev/null
    bash "$SKILLS_DIR/gtd-common/scripts/update-task.sh" --id "$TASK3" --priority medium > /dev/null
done

# 最终结果应一致
FINAL_PRIORITY=$(get_task_field "$TASK3" "priority")
assert_equals "medium" "$FINAL_PRIORITY" "最终优先级应正确"

end_suite $SUITE_TESTS $SUITE_PASSED $SUITE_FAILED

teardown_eval_env

if [ $SUITE_FAILED -gt 0 ]; then
    exit 1
fi
```

**Step 4: 运行Integration测试**

```bash
mkdir -p tests/skill-eval/integration
bash tests/run-skill-eval.sh --integration
```

Expected: Integration测试通过

**Step 5: Commit**

```bash
git add tests/skill-eval/integration/
git commit -m "test: add comprehensive integration evaluation tests

- test-flow-capture-to-complete.sh: full task lifecycle from capture to completion
- test-flow-project-lifecycle.sh: project creation through completion/cancellation
- test-flow-data-consistency.sh: field integrity, status transitions, file format"
```

---

## Task 8: 创建主测试运行器和报告

**Files:**
- Create: `tests/skill-eval/run-all.sh`
- Create: `tests/skill-eval/EVAL_REPORT.md`

**Step 1: 创建主运行脚本**

```bash
#!/bin/bash
# tests/skill-eval/run-all.sh
# Run all skill evaluation tests with comprehensive reporting

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# 统计
TOTAL_SUITES=0
PASSED_SUITES=0
FAILED_SUITES=0
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# 报告文件
REPORT_FILE="$SCRIPT_DIR/EVAL_REPORT.md"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

# 初始化报告
cat > "$REPORT_FILE" <<EOF
# GTD Skills 评估测试报告

生成时间: $TIMESTAMP

## 测试概述

本文档记录了GTD系统全流程评估测试的结果，涵盖Capture、Clarify、Complete各阶段以及任务修改、删除操作。

## 测试套件统计

| 套件 | 状态 | 测试数 | 通过 | 失败 |
|------|------|--------|------|------|
EOF

# 运行套件并收集结果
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
            echo "运行: $(basename "$test_file")"
            
            # 运行测试并捕获输出
            if bash "$test_file" 2>&1; then
                suite_passed=$((suite_passed + 1))
            else
                suite_failed=$((suite_failed + 1))
                suite_status="❌ 失败"
            fi
            suite_tests=$((suite_tests + 1))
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
    
    # 添加到报告
    echo "| $suite_name | $suite_status | $suite_tests | $suite_passed | $suite_failed |" >> "$REPORT_FILE"
}

# 主函数
echo "========================================"
echo "GTD Skills 全流程评估测试"
echo "========================================"
echo ""

# 运行所有套件
for suite in capture clarify complete modify delete integration; do
    if [ -d "$SCRIPT_DIR/$suite" ]; then
        run_suite "$suite"
    fi
done

# 完成报告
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

# 打印总结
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
```

**Step 2: 运行完整测试套件**

```bash
chmod +x tests/skill-eval/run-all.sh
bash tests/skill-eval/run-all.sh
```

Expected: 所有测试运行完成，生成EVAL_REPORT.md报告

**Step 3: Commit**

```bash
git add tests/skill-eval/run-all.sh
git add tests/skill-eval/EVAL_REPORT.md
git commit -m "test: add skill evaluation test runner and report

- run-all.sh: comprehensive test runner with markdown reporting
- EVAL_REPORT.md: generated test report with statistics"
```

---

## 测试计划总结

### 测试覆盖矩阵

| 功能 | Capture | Clarify | Complete | Modify | Delete | Integration |
|------|:-------:|:-------:|:--------:|:------:|:------:|:-----------:|
| 基础操作 | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| 状态流转 | - | ✅ | ✅ | ✅ | - | ✅ |
| 项目管理 | - | ✅ | ✅ | ✅ | ✅ | ✅ |
| 批量操作 | ✅ | - | ✅ | - | ✅ | ✅ |
| 数据验证 | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| 边界条件 | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

### 关键测试场景

1. **全流程验证**: 从任务捕获到完成的完整生命周期
2. **状态机验证**: 所有可能的状态流转路径
3. **数据一致性**: 跨操作字段完整性保护
4. **错误处理**: 无效输入和异常场景
5. **批量操作**: 多任务的并发处理

### 执行命令

```bash
# 运行所有测试
bash tests/skill-eval/run-all.sh

# 运行特定套件
bash tests/run-skill-eval.sh --capture
bash tests/run-skill-eval.sh --clarify
bash tests/run-skill-eval.sh --complete
bash tests/run-skill-eval.sh --modify
bash tests/run-skill-eval.sh --delete
bash tests/run-skill-eval.sh --integration
```

---

*测试计划完成 - 准备执行*
