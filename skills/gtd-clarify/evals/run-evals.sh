#!/bin/bash
# run-evals.sh - 运行 gtd-clarify-organize 技能评估
# Usage: run-evals.sh [--verbose] [--category <category>] [--id <id>]
#
# Options:
#   --verbose              显示详细输出
#   --category <category>  只运行指定类别的评估 (clarify, organize, organize-batch, organize-list, integration, smart-suggestion)
#   --id <id>              只运行指定ID的评估
#   --help                 显示帮助

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EVAL_FILE="$SCRIPT_DIR/evals.json"
VERBOSE=false
CATEGORY=""
EVAL_ID=""

usage() {
  echo "Usage: run-evals.sh [--verbose] [--category <category>] [--id <id>]"
  echo ""
  echo "Options:"
  echo "  --verbose              显示详细输出"
  echo "  --category <category>  只运行指定类别的评估"
  echo "  --id <id>              只运行指定ID的评估"
  echo "  --help                 显示帮助"
  echo ""
  echo "Categories: clarify, organize, organize-batch, organize-list, integration, smart-suggestion"
}

parse_arguments() {
  while [[ $# -gt 0 ]]; do
    case $1 in
      --verbose)
        VERBOSE=true
        shift
        ;;
      --category)
        CATEGORY="$2"
        shift 2
        ;;
      --id)
        EVAL_ID="$2"
        shift 2
        ;;
      --help)
        usage
        exit 0
        ;;
      *)
        echo "Unknown option: $1" >&2
        exit 1
        ;;
    esac
  done
}

print_header() {
  echo ""
  echo "═══════════════════════════════════════════════════════════════"
  echo "  GTD Clarify + Organize 技能评估"
  echo "═══════════════════════════════════════════════════════════════"
  echo ""
}

print_eval_header() {
  local id="$1"
  local name="$2"
  local category="$3"
  echo ""
  echo "───────────────────────────────────────────────────────────────"
  echo "  评估 #$id: $name"
  echo "  类别: $category"
  echo "───────────────────────────────────────────────────────────────"
}

run_eval() {
  local eval_json="$1"
  local id=$(echo "$eval_json" | jq -r '.id')
  local name=$(echo "$eval_json" | jq -r '.name')
  local category=$(echo "$eval_json" | jq -r '.category')
  local prompt=$(echo "$eval_json" | jq -r '.prompt')
  local expected=$(echo "$eval_json" | jq -r '.expected_output')

  print_eval_header "$id" "$name" "$category"

  echo "📝 Prompt: $prompt"
  echo ""
  echo "✅ Expected: $expected"
  echo ""

  echo "📋 Expectations:"
  echo "$eval_json" | jq -r '.expectations[]' | while read -r expectation; do
    echo "   • $expectation"
  done
  echo ""

  # 检查脚本存在性
  check_scripts_existence "$category"
  echo ""

  # 返回评估通过状态（模拟，实际应该由测试框架验证）
  echo "🔄 评估状态: 待人工验证"
  echo ""
}

check_scripts_existence() {
  local category="$1"
  local scripts_dir="$SCRIPT_DIR/../scripts"
  local all_exist=true

  echo "🔍 检查脚本存在性:"

  case "$category" in
    clarify)
      check_script "$scripts_dir/clarify-task.sh" "clarify-task.sh"
      check_script "$scripts_dir/query-inbox.sh" "query-inbox.sh"
      check_script "$scripts_dir/decompose-project.sh" "decompose-project.sh"
      check_script "$scripts_dir/delegate-task.sh" "delegate-task.sh"
      ;;
    organize)
      check_script "$scripts_dir/organize-context.sh" "organize-context.sh"
      check_script "$scripts_dir/organize-project.sh" "organize-project.sh"
      check_script "$scripts_dir/organize-priority.sh" "organize-priority.sh"
      check_script "$scripts_dir/organize-due-date.sh" "organize-due-date.sh"
      check_script "$scripts_dir/organize-tags.sh" "organize-tags.sh"
      ;;
    organize-batch)
      check_script "$scripts_dir/organize-batch.sh" "organize-batch.sh"
      ;;
    organize-list)
      check_script "$scripts_dir/organize-list.sh" "organize-list.sh"
      ;;
    integration)
      check_script "$scripts_dir/clarify-task.sh" "clarify-task.sh"
      check_script "$scripts_dir/organize-context.sh" "organize-context.sh"
      check_script "$scripts_dir/organize-project.sh" "organize-project.sh"
      check_script "$scripts_dir/organize-priority.sh" "organize-priority.sh"
      ;;
    smart-suggestion)
      echo "   ℹ️ 智能推荐是技能逻辑功能，无需单独脚本"
      ;;
  esac
}

check_script() {
  local script_path="$1"
  local script_name="$2"

  if [ -f "$script_path" ]; then
    if [ -x "$script_path" ]; then
      echo "   ✓ $script_name 存在且可执行"
    else
      echo "   ⚠ $script_name 存在但不可执行"
    fi
  else
    echo "   ✗ $script_name 不存在"
  fi
}

run_all_evals() {
  local evals

  if [ -n "$EVAL_ID" ]; then
    # 运行指定ID的评估
    evals=$(jq -c ".evals[] | select(.id == $EVAL_ID)" "$EVAL_FILE")
    if [ -z "$evals" ]; then
      echo "错误: 找不到ID为 $EVAL_ID 的评估" >&2
      exit 1
    fi
  elif [ -n "$CATEGORY" ]; then
    # 运行指定类别的评估
    evals=$(jq -c ".evals[] | select(.category == \"$CATEGORY\")" "$EVAL_FILE")
    if [ -z "$evals" ]; then
      echo "错误: 找不到类别为 $CATEGORY 的评估" >&2
      exit 1
    fi
  else
    # 运行所有评估
    evals=$(jq -c ".evals[]" "$EVAL_FILE")
  fi

  local total_count=$(echo "$evals" | wc -l)
  local current=0

  echo ""
  echo "📊 共 $total_count 个评估用例"
  echo ""

  while IFS= read -r eval_json; do
    ((current++))
    run_eval "$eval_json"
  done <<< "$evals"
}

print_summary() {
  echo ""
  echo "═══════════════════════════════════════════════════════════════"
  echo "  评估完成"
  echo "═══════════════════════════════════════════════════════════════"
  echo ""
  echo "📈 评估统计:"

  local total=$(jq '.evals | length' "$EVAL_FILE")
  local clarify_count=$(jq '[.evals[] | select(.category == "clarify")] | length' "$EVAL_FILE")
  local organize_count=$(jq '[.evals[] | select(.category == "organize")] | length' "$EVAL_FILE")
  local batch_count=$(jq '[.evals[] | select(.category == "organize-batch")] | length' "$EVAL_FILE")
  local list_count=$(jq '[.evals[] | select(.category == "organize-list")] | length' "$EVAL_FILE")
  local integration_count=$(jq '[.evals[] | select(.category == "integration")] | length' "$EVAL_FILE")
  local smart_count=$(jq '[.evals[] | select(.category == "smart-suggestion")] | length' "$EVAL_FILE")

  echo "   • 总计: $total 个评估用例"
  echo "   • Clarify: $clarify_count 个"
  echo "   • Organize: $organize_count 个"
  echo "   • Batch Organize: $batch_count 个"
  echo "   • List Management: $list_count 个"
  echo "   • Integration: $integration_count 个"
  echo "   • Smart Suggestions: $smart_count 个"
  echo ""
}

main() {
  parse_arguments "$@"

  if [ ! -f "$EVAL_FILE" ]; then
    echo "错误: 找不到评估文件 $EVAL_FILE" >&2
    exit 1
  fi

  print_header
  run_all_evals
  print_summary
}

main "$@"