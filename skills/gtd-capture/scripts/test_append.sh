#!/bin/bash
# test_append.sh - Test script for append.sh stdin support
# TDD: Write tests first, then implement

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPEND_SCRIPT="$SCRIPT_DIR/../scripts/append.sh"
TEST_DIR="/tmp/gtd_test_$$"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

# Setup
echo "Setting up test directory: $TEST_DIR"
export GTD_DATA_DIR="$TEST_DIR"
mkdir -p "$TEST_DIR"

# Cleanup function
cleanup() {
    rm -rf "$TEST_DIR"
}
trap cleanup EXIT

# Test 1: JSON via CLI argument
echo -e "\n=== Test 1: JSON via CLI argument ==="
rm -f "$TEST_DIR/tasks.jsonl"
TEST_RECORD='{"id":"1","content":"test","status":"unprocessed"}'
if bash "$APPEND_SCRIPT" "$TEST_RECORD"; then
    if grep -q "$TEST_RECORD" "$TEST_DIR/tasks.jsonl"; then
        echo -e "${GREEN}✓ Test 1 PASSED: CLI argument works${NC}"
    else
        echo -e "${RED}✗ Test 1 FAILED: Record not found in file${NC}"
        exit 1
    fi
else
    echo -e "${RED}✗ Test 1 FAILED: Script returned non-zero${NC}"
    exit 1
fi

# Test 2: JSON via stdin
echo -e "\n=== Test 2: JSON via stdin ==="
rm -f "$TEST_DIR/tasks.jsonl"
TEST_RECORD2='{"id":"2","content":"from stdin","status":"unprocessed"}'
if echo "$TEST_RECORD2" | bash "$APPEND_SCRIPT"; then
    if grep -q "$TEST_RECORD2" "$TEST_DIR/tasks.jsonl"; then
        echo -e "${GREEN}✓ Test 2 PASSED: Stdin input works${NC}"
    else
        echo -e "${RED}✗ Test 2 FAILED: Record not found in file${NC}"
        cat "$TEST_DIR/tasks.jsonl"
        exit 1
    fi
else
    echo -e "${RED}✗ Test 2 FAILED: Script returned non-zero${NC}"
    exit 1
fi

# Test 3: CLI argument takes precedence over stdin
echo -e "\n=== Test 3: CLI argument takes precedence over stdin ==="
rm -f "$TEST_DIR/tasks.jsonl"
TEST_RECORD3A='{"id":"3a","content":"cli","status":"unprocessed"}'
TEST_RECORD3B='{"id":"3b","content":"stdin","status":"unprocessed"}'
if echo "$TEST_RECORD3B" | bash "$APPEND_SCRIPT" "$TEST_RECORD3A"; then
    if grep -q "$TEST_RECORD3A" "$TEST_DIR/tasks.jsonl" && ! grep -q "$TEST_RECORD3B" "$TEST_DIR/tasks.jsonl"; then
        echo -e "${GREEN}✓ Test 3 PASSED: CLI argument takes precedence${NC}"
    else
        echo -e "${RED}✗ Test 3 FAILED: CLI argument not preferred or stdin used${NC}"
        cat "$TEST_DIR/tasks.jsonl"
        exit 1
    fi
else
    echo -e "${RED}✗ Test 3 FAILED: Script returned non-zero${NC}"
    exit 1
fi

# Test 4: Error when no JSON provided (neither CLI nor stdin)
echo -e "\n=== Test 4: Error when no JSON provided ==="
if ! bash "$APPEND_SCRIPT" 2>/dev/null < /dev/null; then
    echo -e "${GREEN}✓ Test 4 PASSED: Script errors when no JSON provided${NC}"
else
    echo -e "${RED}✗ Test 4 FAILED: Script should have failed without JSON input${NC}"
    exit 1
fi

# Test 5: Valid JSON via stdin with pipe from file
echo -e "\n=== Test 5: JSON via stdin from file ==="
rm -f "$TEST_DIR/tasks.jsonl"
TEST_RECORD5='{"id":"5","content":"from file via stdin","status":"unprocessed"}'
echo "$TEST_RECORD5" > "$TEST_DIR/input.txt"
if bash "$APPEND_SCRIPT" < "$TEST_DIR/input.txt"; then
    if grep -q "$TEST_RECORD5" "$TEST_DIR/tasks.jsonl"; then
        echo -e "${GREEN}✓ Test 5 PASSED: Stdin from file works${NC}"
    else
        echo -e "${RED}✗ Test 5 FAILED: Record not found${NC}"
        exit 1
    fi
else
    echo -e "${RED}✗ Test 5 FAILED: Script returned non-zero${NC}"
    exit 1
fi

# Test 6: Multiple records appended to tasks.jsonl
echo -e "\n=== Test 6: Multiple records appended ==="
rm -f "$TEST_DIR/tasks.jsonl"
TEST_RECORD6A='{"id":"6a","content":"first"}'
TEST_RECORD6B='{"id":"6b","content":"second"}'
bash "$APPEND_SCRIPT" "$TEST_RECORD6A" > /dev/null
bash "$APPEND_SCRIPT" "$TEST_RECORD6B" > /dev/null

LINE_COUNT=$(wc -l < "$TEST_DIR/tasks.jsonl" | tr -d ' ')
if [ "$LINE_COUNT" -eq 2 ]; then
    echo -e "${GREEN}✓ Test 6 PASSED: Multiple records appended correctly${NC}"
else
    echo -e "${RED}✗ Test 6 FAILED: Expected 2 lines, got $LINE_COUNT${NC}"
    cat "$TEST_DIR/tasks.jsonl"
    exit 1
fi

echo -e "\n${GREEN}=== All tests passed! ===${NC}"
