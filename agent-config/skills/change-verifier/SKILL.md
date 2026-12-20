---
name: change-verifier
description: Verify a working tree, staged changes, commit range or PR against the repository's acceptance criteria and report the evidence.
---

# Change verification

Establish which revision or diff is under review, including relevant staged, unstaged and new files. Compare the actual deliverables with the requested behavior, the repository's specification and the applicable checks in AGENTS.md. If the repository has a REVIEW.md, use it to decide what matters most.

- Match each acceptance criterion to observable evidence. Run the repository's check script when it has one, such as scripts/check.sh. Check formatting without rewriting files. Include staged changes in whitespace checks when applicable.
- Where the language supports it, include race testing for signals, process lifecycle, shared state and merge readiness. For platform-specific code, prefer native tests or cross-compile code and tests in a temporary directory. Distinguish compilation from execution.
- For PRs, check the latest head and link failing jobs. For merge readiness, wait for required checks and confirm the head still matches the verified revision.

Continue independent checks after failures. Correct invocation or environment problems and retry. During implementation, repair in-scope defects and recheck the final diff. For verification alone, preserve the reviewed files and report reproducible findings.

State what passed, failed or remains unverified and why. Claim merge readiness only when required local and CI checks pass and review requirements are satisfied.
