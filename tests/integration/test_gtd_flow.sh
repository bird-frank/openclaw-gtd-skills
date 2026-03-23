#!/bin/bash
# GTD Flow Integration Tests
# Tests the complete flow: capture → complete → archive

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TEST_DATA_DIR="/tmp/test-gtd-flow-$$"

export GTD_DATA_DIR="$TEST_DATA_DIR"
mkdir -p "$TEST_DATA_DIR/archive"

CAPTURE_DIR="$PROJECT_ROOT/skills/gtd-capture"
COMPLETE_DIR="$PROJECT_ROOT/skills/gtd-complete"
COMMON_DIR="$PROJECT_ROOT/skills/gtd-common"

TESTS_PASSED=0
TESTS_FAILED=0

assert_equals() {
    local expected="$1"
    local actual="$2"
    local test_name="$3"
    
    if [ "$expected" = "$actual" ]; then
        echo "  ✓ $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo "  ✗ $test_name"
        echo "    Expected: $expected"
        echo "    Actual:   $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

assert_contains() {
    local expected="$1"
    local actual="$2"
    local test_name="$3"
    
    if echo "$actual" | grep -q "$expected"; then
        echo "  ✓ $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo "  ✗ $test_name"
        echo "    Expected to contain: $expected"
        echo "    Actual:   $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

echo "=================================="
echo "GTD Flow Integration Tests"
echo "=================================="
echo ""

# Test 1: Create project
echo "Test 1: Create project"
PROJECT_RESULT=$("$CAPTURE_DIR/scripts/create-project.sh" --name "Test Project" --goal "Test goal" 2>&1)
assert_contains '"success": true' "$PROJECT_RESULT" "create-project.sh returns success"
assert_contains '"proj_test_project"' "$PROJECT_RESULT" "project_id is normalized correctly"

# Test 2: Capture task
echo ""
echo "Test 2: Capture task"
TASK_ID=$("$CAPTURE_DIR/scripts/generate-id.sh")
NOW=$(date +%s)
TASK_RECORD='{
  "id": "'$TASK_ID'",
  "content": "Test task for integration",
  "raw_input": "Test task for integration",
  "created_at": '$NOW',
  "updated_at": '$NOW',
  "status": "unprocessed",
  "project_id": "proj_test_project",
  "context": null,
  "priority": "high",
  "due_date": null,
  "completed_at": null,
  "completion_note": null
}'
echo "$TASK_RECORD" | "$CAPTURE_DIR/scripts/append.sh" tasks.jsonl > /dev/null
assert_equals "exists" "$(test -f "$TEST_DATA_DIR/tasks.jsonl" && echo exists || echo missing)" "tasks.jsonl created"

# Test 3: Find task
echo ""
echo "Test 3: Find task"
FOUND=$("$COMPLETE_DIR/scripts/find-task.sh" --query "Test task" --limit 1)
assert_contains "$TASK_ID" "$FOUND" "find-task.sh finds the task"

# Test 4: Complete task
echo ""
echo "Test 4: Complete task"
COMPLETE_RESULT=$("$COMPLETE_DIR/scripts/complete-task.sh" --id "$TASK_ID" --note "Test completion")
assert_contains '"success": true' "$COMPLETE_RESULT" "complete-task.sh returns success"
assert_contains '"status":"completed"' "$COMPLETE_RESULT" "task status is completed"
assert_contains '"completion_note":"Test completion"' "$COMPLETE_RESULT" "completion note is recorded"

# Test 5: Archive task
echo ""
echo "Test 5: Archive task"
ARCHIVE_TASK_ID=$("$CAPTURE_DIR/scripts/generate-id.sh")
NOW=$(date +%s)
ARCHIVE_TASK_RECORD='{
  "id": "'$ARCHIVE_TASK_ID'",
  "content": "Task to archive",
  "raw_input": "Task to archive",
  "created_at": '$NOW',
  "updated_at": '$NOW',
  "status": "unprocessed",
  "project_id": null,
  "context": null,
  "priority": "medium",
  "due_date": null,
  "completed_at": null,
  "completion_note": null
}'
echo "$ARCHIVE_TASK_RECORD" | "$CAPTURE_DIR/scripts/append.sh" tasks.jsonl > /dev/null

ARCHIVE_RESULT=$("$COMPLETE_DIR/scripts/complete-task.sh" --id "$ARCHIVE_TASK_ID" --archive --note "Archived task")
assert_contains '"success": true' "$ARCHIVE_RESULT" "complete with archive returns success"
assert_contains '"archived": true' "$ARCHIVE_RESULT" "task is archived"
assert_equals "exists" "$(test -f "$TEST_DATA_DIR/archive/completed.jsonl" && echo exists || echo missing)" "completed.jsonl created"

# Test 6: Batch complete
echo ""
echo "Test 6: Batch complete"
BATCH_ID1=$("$CAPTURE_DIR/scripts/generate-id.sh")
BATCH_ID2=$("$CAPTURE_DIR/scripts/generate-id.sh")
NOW=$(date +%s)

for ID in "$BATCH_ID1" "$BATCH_ID2"; do
  BATCH_RECORD='{
    "id": "'$ID'",
    "content": "Batch task",
    "raw_input": "Batch task",
    "created_at": '$NOW',
    "updated_at": '$NOW',
    "status": "unprocessed",
    "project_id": null,
    "context": null,
    "priority": "low",
    "due_date": null,
    "completed_at": null,
    "completion_note": null
  }'
  echo "$BATCH_RECORD" | "$CAPTURE_DIR/scripts/append.sh" tasks.jsonl > /dev/null
done

BATCH_RESULT=$("$COMPLETE_DIR/scripts/complete-batch.sh" --ids "$BATCH_ID1,$BATCH_ID2" --archive)
assert_contains '"success": true' "$BATCH_RESULT" "complete-batch.sh returns success"
assert_contains '"completed_count": 2' "$BATCH_RESULT" "batch completes 2 tasks"

# Test 7: Project progress
echo ""
echo "Test 7: Project progress"
PROGRESS_RESULT=$("$COMPLETE_DIR/scripts/get-project-progress.sh" --project-id "proj_test_project")
assert_contains '"project_id": "proj_test_project"' "$PROGRESS_RESULT" "project progress returns correct project"
assert_contains '"total_tasks":' "$PROGRESS_RESULT" "project progress includes total_tasks"

# Test 8: Completion stats
echo ""
echo "Test 8: Completion stats"
STATS_RESULT=$("$COMPLETE_DIR/scripts/get-completion-stats.sh" --period today)
assert_contains '"period": "today"' "$STATS_RESULT" "stats returns correct period"
assert_contains '"completed_count":' "$STATS_RESULT" "stats includes completed_count"

# Test 9: Constants loading
echo ""
echo "Test 9: Constants loading"
source "$COMMON_DIR/scripts/constants.sh"
assert_equals "$STATUS_UNPROCESSED" "unprocessed" "STATUS_UNPROCESSED is correct"
assert_equals "$STATUS_COMPLETED" "completed" "STATUS_COMPLETED is correct"
assert_equals "$PROJECT_STATUS_DRAFT" "draft" "PROJECT_STATUS_DRAFT is correct"

# Test 10: Schema validation
echo ""
echo "Test 10: Schema validation"
VALID_TASK='{"id":"1234567890123456789","content":"Valid task","raw_input":"test","created_at":1711077000,"updated_at":1711077000,"status":"unprocessed"}'
VALIDATION_RESULT=$("$COMMON_DIR/scripts/validate.sh" task "$VALID_TASK" 2>&1)
if [ $? -eq 0 ]; then
    echo "  ✓ validate.sh accepts valid task"
    TESTS_PASSED=$((TESTS_PASSED + 1))
else
    echo "  ✗ validate.sh accepts valid task"
    echo "    Result: $VALIDATION_RESULT"
    TESTS_FAILED=$((TESTS_FAILED + 1))
fi

# Cleanup
rm -rf "$TEST_DATA_DIR"

echo ""
echo "=================================="
echo "Results: $TESTS_PASSED passed, $TESTS_FAILED failed"
echo "=================================="

if [ $TESTS_FAILED -gt 0 ]; then
    exit 1
else
    echo "All integration tests passed!"
    exit 0
fi
