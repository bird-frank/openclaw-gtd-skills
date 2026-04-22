# Error Handling

## Common Error Scenarios

### Storage Errors

| Error Scenario    | Detection                   | Response                                                                                                         |
| ---------------- | --------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `append.sh` fails | Exit code != 0              | "I couldn't save this right now, but here's what I captured: [show data]. Please try again or check disk space." |
| Permission denied | Error contains "Permission" | "I don't have permission to write to $GTD_DATA_DIR. Please check permissions or change GTD_DATA_DIR."            |
| Disk full         | Error contains "No space"   | "The disk appears to be full. Please free up space and I'll retry. Here's your task: [show data]"                |
| Invalid JSON      | `jq` validation fails       | "There was an issue formatting the data. Let me fix that and try again."                                         |

### Time Parsing Errors

| Ambiguous Input          | Clarification Question                              |
| ------------------------ | --------------------------------------------------- |
| "3点" (no AM/PM)         | "上午3点还是下午3点？" / "3 AM or 3 PM?"            |
| "下周" (no specific day) | "下周几呢？周一、周三还是其他？"                    |
| "月底"                   | "本月最后一天吗？" / "Last day of this month?"      |
| "过两天"                 | "是指后天吗？" / "You mean the day after tomorrow?" |

### Script Errors

| Missing Component            | Fallback Action                                                          |
| ---------------------------- | ------------------------------------------------------------------------ |
| `scripts/` directory missing | Inform user and ask them to reinstall skill                              |
| `jq` not installed           | Store raw text temporarily: "jq not found, storing simplified format"    |
| `date` command incompatible  | Use Python fallback: `python3 -c "import time; print(int(time.time()))"` |

### Recovery Strategies

**Retry Logic:**

```bash
# If append.sh fails, retry up to 3 times
for i in 1 2 3; do
    if bash scripts/append.sh "$record"; then
        echo "✅ Task captured successfully"
        break
    else
        echo "⚠️ Attempt $i failed, retrying..."
        sleep 1
    fi
done
```

**Data Preservation on Failure:**
If all retries fail, preserve data in conversation context:

````
I couldn't save to your tasks file right now, but here's your task data:

```json
{"content":"给客户发提案","due_date":"2024-03-23T15:00:00","priority":"high"}
```

Please try again later, or I can remind you to manually add this.

````

### Validation Before Storage

Always validate JSON before calling append.sh:
```bash
# Validate JSON structure using gtd-common
if bash ../gtd-common/scripts/validate.sh task "$record"; then
    bash scripts/append.sh "$record"
else
    echo "Error: Invalid task structure"
    exit 1
fi
```