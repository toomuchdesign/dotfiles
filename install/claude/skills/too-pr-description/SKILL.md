---
name: too-pr-description
description: Use when asked to write or generate a PR description, PR body, or human-friendly markdown summary of a branch diff (usually the current branch) to paste into GitHub. Triggers include "PR description for this branch", "describe this diff", "write the PR body".
---

# PR description

Write the PR body that walks a reviewer through the change: professional,
friendly, example-driven. Not a changelog or a commit dump.

## Gather

1. Base branch, don't assume `origin/main`:

   ```sh
   base=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null \
     || (git remote show origin 2>/dev/null | sed -n 's/.*HEAD branch: //p')) ; \
     base=${base#origin/} ; base="origin/${base:-main}"
   ```

   If that yields nothing usable, fall back to `origin/main`, then
   `origin/master`.

2. Read `git log --oneline <base>..HEAD`, `git diff <base>...HEAD --stat`,
   then `git diff <base>...HEAD`.

3. Issue/story id: take a hint from the branch name
   (`git rev-parse --abbrev-ref HEAD | grep -oE '[0-9]{3,6}' | head -1`)
   and confirm it with the user.

4. Existing PR, which decides update vs create:
   `gh pr view --json number,title,url,state,reviewDecision 2>/dev/null`.

Ask the user, in one batch, only what the diff and commits don't answer:
intent, the issue id, how it was tested, whether something breaks.

If the branch mixes unrelated themes, lead with the dominant one in the
Summary, group the rest under Changes and name the mix in Notes. If the
themes are large and independent, suggest splitting the PR.

## Title

One line above the body, in the repo's convention (`git log --oneline`):
`type(scope): summary` for Conventional Commits, else a short imperative
sentence. Include the issue id if the repo requires it.

## Body

Sections in this order, each only when it earns its place. A tiny PR can be
just a Summary. Never pad.

- **Summary**: always. 1-3 sentences: what the PR introduces and the
  problem it solves.
- **Motivation & context**: when the why isn't obvious.
  `Closes https://github.com/<owner>/<repo>/issues/123` if an issue exists.
- **Changes**: several notable changes, in the reader's domain language,
  not file by file.
- **How to review**: when the branch has a clean multi-commit history: the
  commits in reading order, one line each on what to look at.
- **Example / Screenshots**: when behaviour or UI changes: the smallest
  concrete thing that makes it click (before/after, call tree, mermaid
  diagram, screenshot).
- **Testing**: how it was verified: the test, command and output.
- **Breaking changes**: what breaks and how to migrate.
- **Notes**: real risks or follow-ups; say if it's a POC or minimal by
  design.
- **Open points**: questions for the reviewer before merge.

Use `##` headings. Don't hard-wrap prose: one line per paragraph or list
item, GitHub wraps it. Short paragraphs, one idea each.

Every issue, PR, commit, task or file reference is a full clickable URL,
bare or as `[text](https://…)`. Never a shorthand like `#123`,
`owner/repo#123` or a bare SHA. Code gets a permalink at a fixed commit.

For a single step that's hard to grasp from the diff, add a callout right
where it's needed, written the way the `bro` skill talks. Use it sparingly:

> **In plain words:** <one or two jargon-free sentences>

Voice: impersonal by default ("This PR introduces…", "It moves…"). First
person only for a personal call the author wants to own ("I chose X over Y
because…").

Finish with the `unslop` skill.

## Deliver

1. Show the full body in the reply.
2. Write it to a fresh file and print the path. Reuse that literal path on
   every iteration:

   ```sh
   out="$(mktemp -d "${TMPDIR:-/tmp}/pr-body.XXXXXX")/pr-body.md" ; printf '%s\n' "$out"
   ```

3. Print the title separately.
4. Offer Plannotator for inline markup. It blocks until the user submits,
   then prints their annotations on stdout (`--gate --json` for an explicit
   approve/reject):

   ```sh
   plannotator annotate "$out"
   ```

5. Offer to update the PR: `gh pr edit --body-file "$out"` when one exists
   (don't recreate it or rewrite history), else
   `gh pr create --title "<title>" --body-file "$out"`.

Apply edits from chat or Plannotator to the same file and deliver again.
