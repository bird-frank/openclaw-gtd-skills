#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SKILL_DIR="$PROJECT_ROOT/skills/gtd-capture"
TEST_DATA_DIR="/tmp/test-gtd-capture-$$"

export GTD_DATA_DIR="$TEST_DATA_DIR"
mkdir -p "$TEST_DATA_DIR"

TESTS_PASSED=0
TESTS_FAILED=0

assert_equals() {
    local expected="$1"
    local actual="$2"
    local test_name="$3"
    
    if [ "$expected" = "$actual" ]; then
        echo "✓ $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo "✗ $test_name"
        echo "  Expected: $expected"
        echo "  Actual:   $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

test_generate_id_format() {
    local id
    id=$("$SKILL_DIR/scripts/generate-id.sh")
    
    if [[ "$id" =~ ^[0-9]{19}$ ]]; then
        assert_equals "valid" "valid" "generate-id produces 19-digit timestamp"
    else
        assert_equals "19-digit number" "$id" "generate-id produces 19-digit timestamp"
    fi
}

test_generate_id_uniqueness() {
    local id1 id2
    id1=$("$SKILL_DIR/scripts/generate-id.sh")
    sleep 0.001
    id2=$("$SKILL_DIR/scripts/generate-id.sh")
    
    if [ "$id1" != "$id2" ]; then
        assert_equals "different" "different" "generate-id produces unique IDs"
    else
        assert_equals "different" "same" "generate-id produces unique IDs"
    fi
}

test_append_no_args() {
    local result
    result=$("$SKILL_DIR/scripts/append.sh" 2>&1) || true
    
    if [[ "$result" == *"Error:"* ]]; then
        assert_equals "error" "error" "append.sh fails without JSON input"
    else
        assert_equals "error message" "$result" "append.sh fails without JSON input"
    fi
}

test_append_creates_tasks_file() {
    "$SKILL_DIR/scripts/append.sh" '{"id":"123","content":"test"}' > /dev/null
    
    if [ -f "$TEST_DATA_DIR/tasks.jsonl" ]; then
        assert_equals "exists" "exists" "append.sh creates tasks.jsonl"
    else
        assert_equals "exists" "missing" "append.sh creates tasks.jsonl"
    fi
}

test_append_content() {
    rm -f "$TEST_DATA_DIR/tasks.jsonl"
    local expected='{"id":"456","content":"hello"}'
    "$SKILL_DIR/scripts/append.sh" "$expected" > /dev/null
    
    local actual
    actual=$(cat "$TEST_DATA_DIR/tasks.jsonl")
    
    assert_equals "$expected" "$actual" "append.sh writes correct JSON"
}

test_append_via_stdin() {
    rm -f "$TEST_DATA_DIR/tasks.jsonl"
    local expected='{"id":"789","content":"from stdin"}'
    echo "$expected" | "$SKILL_DIR/scripts/append.sh" > /dev/null
    
    local actual
    actual=$(cat "$TEST_DATA_DIR/tasks.jsonl")
    
    assert_equals "$expected" "$actual" "append.sh accepts JSON via stdin"
}

test_append_multiple() {
    rm -f "$TEST_DATA_DIR/tasks.jsonl"
    "$SKILL_DIR/scripts/append.sh" '{"n":1}' > /dev/null
    "$SKILL_DIR/scripts/append.sh" '{"n":2}' > /dev/null
    "$SKILL_DIR/scripts/append.sh" '{"n":3}' > /dev/null
    
    local count
    count=$(wc -l < "$TEST_DATA_DIR/tasks.jsonl" | tr -d ' ')
    
    assert_equals "3" "$count" "append.sh appends multiple records to tasks.jsonl"
}

test_append_returns_ok() {
    rm -f "$TEST_DATA_DIR/tasks.jsonl"
    local result
    result=$("$SKILL_DIR/scripts/append.sh" '{"test":"ok"}')
    
    assert_equals "OK" "$result" "append.sh returns OK on success"
}

echo "Running gtd-capture tests..."
echo "============================"
echo ""

test_generate_id_format
test_generate_id_uniqueness
test_append_no_args
test_append_creates_tasks_file
test_append_content
test_append_via_stdin
test_append_multiple
test_append_returns_ok

rm -rf "$TEST_DATA_DIR"

echo ""
echo "============================"
echo "Passed: $TESTS_PASSED"
if [ $TESTS_FAILED -gt 0 ]; then
    echo "Failed: $TESTS_FAILED"
    exit 1
else
    echo "All tests passed!"
    exit 0
fi
