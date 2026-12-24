# Task reading list

> **Do not trust this file on its own.** It is a copy made to save reading and can be out of date. The contracts and `AGENTS.md` win. Update it in the same commit whenever a contract file or the task table changes, and check it against them from time to time.

Endpoint checklist: `build-api-endpoint.md`.

How to satisfy GATE-2 of `AGENTS.md` without loading whole folders. This file holds no rules. Task triggers and "also load when" conditions stay in `AGENTS.md`; if the two differ, `AGENTS.md` wins.

## Steps

1. Take every TASK code that matches (GATE-1), including "also load when". Always include TASK-00.
2. From this folder, run the command of each matched task. It prints every heading and every rule line with its line number.
3. Read in full every section that holds a rule applying to the change, up to the next heading, including its tables and code blocks. A table or a list under an applicable heading is part of the rule. A section that runs past the end of a file continues at the top of the next file.
4. If you cannot tell whether a rule applies, read its section.
5. Values (limits, timeouts, sizes) come only from the section or parameter table that states them. Never take a number from this file or from memory.

For TASK-14 (changing a contract), read the files in full.

`orchestration/012` has no heading or rule line, so the command prints nothing for it. It continues the section that ends `orchestration/011`: read it when you read that section.

Set the pattern once per shell:

```bash
R='^#{1,4} |MUST|\[[A-Z]{3}-[0-9]{3}\.[0-9]{2}\]'
```

## Agents and wide changes

- **Wide change:** also match TASK-15 (targeted change) and add it to the other matched tasks.
- **Creating an agent:** before spawning, read `../agent-contract/v1.0-decomposition-contract/v1.0-decomposition-contract.md` and `v1.0-part-ix-multi-agent-delegation-and-handoff.md` in the same folder, and state the decomposition first.

## Commands

Sizes were measured when this file was generated. "Rules" is what the command prints, before the sections opened in step 3. Each row excludes TASK-00 unless it is TASK-00.

| Task | Full KB | Rules KB | Rule lines | Command |
| --- | --- | --- | --- | --- |
| TASK-00 | 41 | 12 | 90 | `grep -nHE "$R" contract-harmonization/001-*.md contract-harmonization/002-*.md` |
| TASK-01 | 153 | 38 | 323 | `grep -nHE "$R" package-feature-structure/001-*.md package-feature-structure/002-*.md package-feature-structure/003-*.md core-domain/003-*.md core-domain/007-*.md contract-harmonization/001-*.md contract-harmonization/003-*.md` |
| TASK-02 | 115 | 20 | 145 | `grep -nHE "$R" core-domain/001-*.md core-domain/003-*.md core-domain/004-*.md core-domain/005-*.md core-domain/006-*.md core-domain/007-*.md` |
| TASK-03 | 258 | 54 | 475 | `grep -nHE "$R" api/*.md package-feature-structure/002-*.md package-feature-structure/003-*.md observability-and-debuggability/001-*.md observability-and-debuggability/002-*.md core-domain/003-*.md core-domain/004-*.md testing/*.md security-scanning-and-vulnerability-discovery/003-*.md` |
| TASK-04 | 186 | 40 | 342 | `grep -nHE "$R" data/*.md package-feature-structure/003-*.md` |
| TASK-05 | 154 | 42 | 370 | `grep -nHE "$R" package-feature-structure/002-*.md package-feature-structure/003-*.md contract-harmonization/002-*.md contract-harmonization/003-*.md integration/002-*.md integration/003-*.md core-domain/004-*.md` |
| TASK-06 | 207 | 45 | 426 | `grep -nHE "$R" integration/*.md contract-harmonization/002-*.md contract-harmonization/004-*.md integration-measurement/001-*.md integration-measurement/002-*.md` |
| TASK-07 | 337 | 54 | 456 | `grep -nHE "$R" orchestration/*.md contract-harmonization/002-*.md contract-harmonization/003-*.md contract-harmonization/004-*.md` |
| TASK-08 | 66 | 17 | 139 | `grep -nHE "$R" package-feature-structure/003-*.md api/001-*.md api/002-*.md` |
| TASK-09 | 115 | 16 | 177 | `grep -nHE "$R" testing/*.md integration/004-*.md core-domain/004-*.md security-scanning-and-vulnerability-discovery/006-*.md security-scanning-and-vulnerability-discovery/007-*.md security-scanning-and-vulnerability-discovery/008-*.md` |
| TASK-10 | 62 | 12 | 124 | `grep -nHE "$R" observability-and-debuggability/*.md` |
| TASK-11 | 250 | 35 | 366 | `grep -nHE "$R" security-scanning-and-vulnerability-discovery/*.md data/005-*.md integration/003-*.md api/003-*.md` |
| TASK-12 | 78 | 9 | 88 | `grep -nHE "$R" core-domain/008-*.md observability-and-debuggability/003-*.md security-scanning-and-vulnerability-discovery/004-*.md security-scanning-and-vulnerability-discovery/009-*.md` |
| TASK-13 | 157 | 18 | 186 | `grep -nHE "$R" contract-harmonization/005-*.md contract-harmonization/010-*.md package-feature-structure/004-*.md integration/005-*.md api/004-*.md data/005-*.md core-domain/006-*.md contract-adoption-and-gap-register/*.md` |
| TASK-14 | 199 | 19 | 221 | `grep -nHE "$R" contract-harmonization/006-*.md contract-harmonization/007-*.md contract-harmonization/008-*.md contract-harmonization/009-*.md contract-harmonization/011-*.md core-domain/002-*.md core-domain/009-*.md integration-measurement/003-*.md package-feature-structure/005-*.md package-feature-structure/006-*.md package-feature-structure/007-*.md` |
| TASK-15 | 784 | 56 | 326 | `grep -nHE "$R" ../etc/targeted-search/v1.0-targeted-change-contract.md ../etc/targeted-search/v1.0-part-04-resolving-words-to-entities.md ../etc/targeted-search/v1.0-part-05-impact-map.md ../etc/targeted-search/v1.0-part-06-selection-by-meaning.md ../etc/targeted-search/v1.0-part-08-transformation-rules.md ../etc/targeted-search/v1.0-part-09-one-program-manifest.md ../etc/targeted-search/v1.0-part-10-waves-and-verification.md` |
