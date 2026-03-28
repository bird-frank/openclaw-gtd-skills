# GTD Capture Skill - Benchmark Report

**Generated:** 2026-03-28  
**Skill:** gtd-capture  
**Model:** Sisyphus-Junior  
**Evaluations:** 5 test cases (eval-5 timed out)

---

## Summary

| Metric | With Skill | Without Skill | Delta |
|--------|:----------:|:-------------:|:-----:|
| **Pass Rate** | 100% | 53% | **+47%** ✅ |
| **Avg Time** | 91s | 100s | -9s |
| **Avg Tokens** | 2,760 | 3,200 | -440 |

**Key Finding:** The skill provides **critical value** for GTD workflow compliance, especially for ambiguous or edge-case inputs.

---

## Detailed Results

### ✅ Eval 1: Capture with Time and Priority
**Prompt:** 明天下午3点提醒我给客户发提案，高优先级

| Configuration | Pass Rate | Result |
|--------------|:---------:|--------|
| With Skill | 100% (4/4) | ✅ Perfect - Bilingual confirmation, asked about project |
| Without Skill | 100% (4/4) | ✅ Good - Extra suggestions not required |

**Both passed, but skill was more concise and focused.**

---

### ❌/✅ Eval 2: Vague Input (CRITICAL DIFFERENCE)
**Prompt:** 网站

| Configuration | Pass Rate | Result |
|--------------|:---------:|--------|
| With Skill | 100% (3/3) | ✅ Asked for clarification with 4 options |
| Without Skill | 0% (0/3) | ❌ **CRITICAL FAILURE** - Created website files instead |

**Without skill:** Agent interpreted "网站" as "create a website" and generated HTML/CSS/JS files completely missing the GTD capture intent.

**With skill:** Correctly identified vague input, refused to capture, and asked for clarification per GTD protocol.

---

### ❌/✅ Eval 3: Two-Minute Rule (CRITICAL DIFFERENCE)
**Prompt:** 回复张三邮件

| Configuration | Pass Rate | Result |
|--------------|:---------:|--------|
| With Skill | 100% (3/3) | ✅ Detected 2-min task, suggested immediate execution |
| Without Skill | 0% (0/3) | ❌ Tried to help write the email instead of capturing |

**Without skill:** Agent treated this as "help me compose an email" request, asking for original email content, relationship info, tone preferences.

**With skill:** Correctly identified as quick task, applied 2-minute rule, marked as completed immediately.

---

### ✅ Eval 4: Capture with Future Date
**Prompt:** 下周二需要完成季度报告，很重要

| Configuration | Pass Rate | Result |
|--------------|:---------:|--------|
| With Skill | 100% (4/4) | ✅ Perfect - Suggested might be project (proper GTD) |
| Without Skill | 100% (4/4) | ⚠️ Over-processed - Auto-decomposed into 5 steps |

**Both passed, but baseline violated GTD principle:** Capture first, process/clarify later. Auto-decomposition during capture phase is wrong.

---

### ✅/⚠️ Eval 6: English Task Capture
**Prompt:** Capture this: call John about the project proposal tomorrow morning

| Configuration | Pass Rate | Result |
|--------------|:---------:|--------|
| With Skill | 100% (3/3) | ✅ Perfect English capture |
| Without Skill | 67% (2/3) | ⚠️ Partial - Failed to create response.txt |

---

## Key Insights

### Where Skill Is Essential

1. **Ambiguous Inputs (eval-2)**
   - Without skill: Makes assumptions, creates wrong outputs
   - With skill: Follows protocol, asks for clarification

2. **2-Minute Tasks (eval-3)**
   - Without skill: Doesn't recognize quick task pattern
   - With skill: Applies 2-minute rule correctly

### Where Both Perform Well

1. **Clear Structured Inputs (eval-1, eval-4)**
   - Both extract content, time, priority correctly
   - Skill is more disciplined about workflow stages

### Skill Advantages

- ✅ **GTD Compliance:** Maintains proper capture→clarify→organize workflow
- ✅ **Discipline:** Doesn't over-process during capture phase
- ✅ **Consistency:** Follows same protocol every time
- ✅ **Efficiency:** Slightly faster, fewer tokens

### Baseline Issues

- ❌ **Context Confusion:** Misinterprets GTD requests as other tasks
- ❌ **Over-Processing:** Tries to do clarify/organize work during capture
- ❌ **Inconsistency:** Behavior varies based on interpretation

---

## Recommendations

1. **Skill is REQUIRED for production use** - The 47% pass rate improvement is critical
2. **Most valuable for:** Ambiguous inputs, edge cases, users new to GTD
3. **Continue testing:** Run eval-5 (simple capture) and add more edge cases
4. **Consider adding:** Multi-language inputs, project detection, integration tests

---

## Next Steps

1. Re-run eval-5 (timed out)
2. Add evals for gtd-clarify and gtd-complete skills
3. Run full benchmark across all 3 skills
4. Generate eval-viewer HTML report for interactive review
