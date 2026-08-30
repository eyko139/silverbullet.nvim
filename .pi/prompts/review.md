---
description: Review the current diff for correctness, security, test coverage, and documentation drift
argument-hint: "[focus]"
---
Review the current working tree changes. ${@:-Use the repository conventions.}

First inspect `git diff`, relevant source, and relevant tests. Report findings ordered by severity with file paths and line references. Focus on bugs, remote-data safety, credential exposure, Neovim API misuse, regressions, missing tests, formatting, and documentation drift. Do not modify files unless explicitly asked.
