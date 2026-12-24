# Git Workflow Guide — SnapSense AI

Practical reference for the commands we use at each milestone.

## Core Daily Commands
| Command | What It Does | When We Use It |
|---|---|---|
| `git status` | Shows modified, staged, and untracked files | Before and after every edit |
| `git add <file>` | Stages changes for the next commit | Choosing exactly what to save |
| `git commit -m "msg"` | Records a permanent snapshot locally | After finishing a small milestone |
| `git diff` | Shows exact line-by-line edits not yet staged | Reviewing your own code before committing |
| `git log --oneline -n 10` | Shows recent commit history cleanly | Checking project progress |
| `git push` | Uploads local commits to GitHub | Backing up milestones |
| `git pull` | Downloads and merges updates from GitHub | Syncing changes |

## Branching & Undo Commands (Used Later)
| Command | What It Does |
|---|---|
| `git branch` | Lists branches (`*` marks active branch) |
| `git switch -c feat/name` | Creates and switches to a new feature branch |
| `git merge feat/name` | Combines a feature branch into current branch |
| `git restore <file>` | Discards unstaged local edits in a file |
| `git revert <commit>` | Safely creates a new commit that undoes an old one |
| `git stash` | Temporarily hides uncommitted edits |

## Commit Message Convention
Use short, clear prefixes:
- `chore:` setup, `.gitignore`, tooling
- `docs:` README, architecture, notes
- `feat:` new user-facing feature (e.g., `feat: add home dashboard UI`)
- `fix:` bug fix
- `test:` adding or updating tests
- `refactor:` cleaning up code without changing behavior
