#!/bin/bash
# generate-weekly-report.sh - Generate weekly review report
# Usage: generate-weekly-report.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

INBOX=$(bash "$SCRIPT_DIR/check-inbox.sh" 2>/dev/null || echo '{"count":0,"status":"ok"}')
PROJECTS=$(bash "$SCRIPT_DIR/check-projects.sh" 2>/dev/null || echo '{"projects":[],"needs_attention":0}')
STATS=$(bash "$SCRIPT_DIR/get-weekly-stats.sh" --week current 2>/dev/null || echo '{"completed_count":0,"new_count":0}')
CONTEXTS=$(bash "$SCRIPT_DIR/get-context-distribution.sh" 2>/dev/null || echo '{"contexts":[],"no_context_count":0}')
SUGGESTIONS=$(bash "$SCRIPT_DIR/get-suggestions.sh" 2>/dev/null || echo '{"stale_tasks":[],"project_suggestions":[],"high_priority_tasks":[]}')

NOW_CN=$(date '+%Y-%m-%d %a %H:%M')

COMPLETED_COUNT=$(echo "$STATS" | jq -r '.completed_count // 0')
NEW_COUNT=$(echo "$STATS" | jq -r '.new_count // 0')
DIFF=$(echo "$STATS" | jq -r '.diff // 0')
PERCENT=$(echo "$STATS" | jq -r '.percent_change // 0')
AVG_TIME=$(echo "$STATS" | jq -r '.avg_time_days // 0')

INBOX_COUNT=$(echo "$INBOX" | jq -r '.count // 0')
INBOX_STATUS=$(echo "$INBOX" | jq -r '.status // "ok"')
NEEDS_ATTENTION=$(echo "$PROJECTS" | jq -r '.needs_attention // 0')
NO_CONTEXT=$(echo "$CONTEXTS" | jq -r '.no_context_count // 0')

# Build trend indicator
TREND=""
if [ "$DIFF" -gt 0 ]; then
  TREND="↑ $DIFF 个任务（+$PERCENT%）"
elif [ "$DIFF" -lt 0 ]; then
  TREND="↓ ${DIFF#-} 个任务（$PERCENT%）"
else
  TREND="→ 与上周持平"
fi

# Build report
cat << EOF
🗓️ GTD 每周回顾报告
生成时间: $NOW_CN

═══════════════════════════════════════

📊 本周概览
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
✅ 已完成: $COMPLETED_COUNT 个任务
📋 新增: $NEW_COUNT 个任务
⏰ 平均用时: ${AVG_TIME} 天/任务
📈 与上周对比: $TREND

═══════════════════════════════════════

⚠️ 需要关注
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF

if [ "$INBOX_COUNT" -gt 0 ]; then
  echo "1. 收件箱有 $INBOX_COUNT 个未处理任务"
fi

if [ "$NEEDS_ATTENTION" -gt 0 ]; then
  echo "$NEEDS_ATTENTION 个项目需要关注" | awk -v idx=$((INBOX_COUNT > 0 ? 2 : 1)) '{print idx ". " $0}'
fi

if [ "$NO_CONTEXT" -gt 0 ]; then
  echo "$NO_CONTEXT 个任务未分配情境" | awk -v idx=$(((INBOX_COUNT > 0 ? 1 : 0) + (NEEDS_ATTENTION > 0 ? 1 : 0) + 1)) '{print idx ". " $0}'
fi

if [ "$INBOX_COUNT" -eq 0 ] && [ "$NEEDS_ATTENTION" -eq 0 ] && [ "$NO_CONTEXT" -eq 0 ]; then
  echo "🎉 暂无需要关注的问题"
fi

cat << EOF

═══════════════════════════════════════

📁 项目状态
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF

echo "$PROJECTS" | jq -r '.projects[] |
  (if .health == "ok" then "🟢" else "🟡" end) as $icon |
  "\($icon) \(.id): " +
  (if .health == "ok" then "正常（\(.active_count) 个活跃" else "警告（需关注）" end) +
  (if .health == "ok" and .waiting_count > 0 then "，\(.waiting_count) 个 waiting" else "" end) +
  (if .health == "ok" then "）" else "" end) +
  (if .suggestion != "" then "\n   └─ 建议: \(.suggestion)" else "" end)
'

cat << EOF

总计: $(echo "$PROJECTS" | jq -r '.total // 0') 个项目，$NEEDS_ATTENTION 个需要关注

═══════════════════════════════════════

📍 情境分布
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF

echo "$CONTEXTS" | jq -r '.contexts[] |
  "  \(.context // "无情境"): \(.count) 个任务（\(.percentage)%）"
'

SUGG_TEXT=$(echo "$SUGGESTIONS" | jq -r '.suggestion // ""')
if [ -n "$SUGG_TEXT" ] && [ "$SUGG_TEXT" != "null" ]; then
  echo ""
  echo "建议: $SUGG_TEXT"
fi

cat << EOF

═══════════════════════════════════════

💡 下周建议
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF

# High priority tasks
HP_COUNT=$(echo "$SUGGESTIONS" | jq '.high_priority_tasks | length')
if [ "$HP_COUNT" -gt 0 ]; then
  echo "🔥 高优先级:"
  echo "$SUGGESTIONS" | jq -r '.high_priority_tasks[] | "  - \(.content)"'
  echo ""
fi

# Follow up tasks
FU_COUNT=$(echo "$SUGGESTIONS" | jq '.follow_up_tasks | length')
if [ "$FU_COUNT" -gt 0 ]; then
  echo "⏳ 需要跟进:"
  echo "$SUGGESTIONS" | jq -r '.follow_up_tasks[] | "  - \(.content)（waiting \(.age_days) 天）"'
  echo ""
fi

# Project reviews
PR_COUNT=$(echo "$SUGGESTIONS" | jq '.project_suggestions | length')
if [ "$PR_COUNT" -gt 0 ]; then
  echo "📁 项目检查:"
  echo "$SUGGESTIONS" | jq -r '.project_suggestions[] | "  - \(.project_name): \(.suggestion)"'
  echo ""
fi

# Stale tasks
STALE_COUNT=$(echo "$SUGGESTIONS" | jq '.stale_tasks | length')
if [ "$STALE_COUNT" -gt 0 ]; then
  echo "⚠️ 需要关注的任务:"
  echo "$SUGGESTIONS" | jq -r '.stale_tasks[] | "  - \(.content)（\(.status) \(.age_days) 天）\n    └─ 建议: \(.suggestion)"'
  echo ""
fi

cat << EOF
═══════════════════════════════════════

✅ 每周回顾检查清单
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  $(if [ "$INBOX_COUNT" -eq 0 ]; then echo "✅"; else echo "⚠️"; fi) 清空收件箱（$INBOX_COUNT 个未处理）
  ✅ 回顾 Next Actions 列表
  $(if [ "$NEEDS_ATTENTION" -eq 0 ]; then echo "✅"; else echo "⚠️"; fi) 回顾 Projects 列表（$NEEDS_ATTENTION 个需关注）
  ✅ 回顾 Waiting 列表
  ✅ 回顾 Someday/Maybe 列表
  ✅ 清理已完成任务
  ✅ 设定下周目标

═══════════════════════════════════════
EOF
