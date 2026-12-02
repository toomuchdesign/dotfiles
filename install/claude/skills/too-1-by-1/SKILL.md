---
name: too-1-by-1
description: Use for "/too-1-by-1", "go through them one by one", "one at a time", "point by point", or "walk me through each" over a set of findings, review comments, problems, research points, evidence, or open questions the user needs to decide on. Works mid-task on items already in the conversation.
---

# One by one

Take a set of items and put each one to the user as its own decision, with enough context to decide without scrolling back.

## Collect

1. **Source:** the argument if given: a file (such as `findings.md` from `too-review-all`), a URL, command output, or a reference to earlier output ("the review above"). Otherwise the most recent list of findings, review comments or questions in this conversation, whatever produced it. If neither is clear, ask which. Numbers after the source (`1,3,5`) pick items and keep the source's numbering; without them take the source's `default:` list if it has one, else everything.
2. **Check each item** against its source: read the referenced code or document, and everything its card will quote, so later items don't wait on reads. Drop items that don't hold up and say which ones.
3. **Importance:** if the source rates items (severity, priority, P1/P2, blocker/nit), map each to a meter: `▮▮▮ high`, `▮▮▯ medium`, `▮▯▯ low`. If it doesn't, show no meter.
4. **Order** by what unblocks others first, then by importance.
5. **Log:** create it once and print the path. When the source is a file, the log's first line is `source: <its absolute path>`, so a later session can find it. A `too-review-all` source keeps its log beside it, where `--since` looks:

   ```sh
   log="$(mktemp -d "$(dirname "$source")/1-by-1.XXXXXX")/decisions.md" ; printf '%s\n' "$log"  # too-review-all source
   log="$(mktemp -d "${TMPDIR:-/tmp}/1-by-1.XXXXXX")/decisions.md" ; printf '%s\n' "$log"           # anything else
   ```

6. **Mode:** `decide-first` (default) or `loop` if the user asked for it.
7. **Contract:** when the source's header names a `contract:` file, or a skill hands over the items and defines what a decision is, read and follow it: its options replace the fix options, its finish step replaces **Finish**, and in `loop` its action replaces implementing. Without one, the default below applies. `absorb` / `new` apply only to code changes on the current branch.
8. **History:** without a contract, when at least one item fixes lines a commit on this branch introduced, those fixes land as `amend` (folded into their commits at Finish, needs a force-push) or `fixup` (stacked on top as `fixup!` commits, nothing rewritten). Recommend `fixup` when the branch's PR has reviews (`gh pr view --json number,reviews`), else `amend`. If `gh` can't tell, recommend `fixup` when the branch is pushed and say why.

End the Collect turn with the numbered index (one line per item, with its meter), the total, the mode, the log path, and "Reply `go` to start." as its last text, with no tool call after it. Item 1 opens the next turn. When **History** applies, the last line instead names the recommended one and why, and the other: "Reply `go` to start with fixup commits (PR #12 has 2 reviews), or `go amend`." Item 1's `Bash` call appends `history: <fixup|amend>` to the log.

## Each item

One item per message, always these sections in this order. The card is visible output text, never only reasoning: drafting it while thinking doesn't show it to the user.

````markdown
### <n>/<total> · <short name> · <meter, if any>

> <the problem and its consequence in one line> **Pick: <option number>[, absorb | new].**

<Origin and Since review 1 line, copied from the source when it has one>

**Where**
/absolute/path/file.ts:42
<who calls it or where the point came from> · /absolute/path/caller.ts:10

```ts
<the code, quote, or data that shows it>
```

**In plain words:** <what goes wrong and who feels it, jargon-free, the way the `bro` skill talks>

**Options**
1. ★ **<option name>**
   \+ <gain>
   − <cost>
2. **<option name>**
   \+ <gain>
   − <cost>

**Why ★:** <the reasoning behind the pick>

**Need from you:** <a fact you can't find that changes the pick>

---
**Your call:** `1`–`<n>` · `custom` · `rephrase` · `skip` · `defer` + `absorb` (<sha>) or `new`
````

Give each section all the information that helps the decision; there is no length limit. Use as many `+` / `−` lines per option as the trade-offs need. The ★ option is always listed first.

Every file you mention, in any message, is a plain absolute path with `:line` on its own line or after a `·`, never a markdown link and never relative, so the user can click it open in their IDE.

Include the `absorb` / `new` part (in the summary line and the answer line) only when the lines to change were introduced by a commit on the current branch (`git log <base>..HEAD -L<start>,<end>:<file>` or `git blame`); otherwise the fix is a new commit and it's left out. Classify it yourself: absorb when the fix corrects that commit's own change, new when it's a separate concern. With `history: fixup`, show absorb as `fixup <sha>`; the log says `absorb <sha>` either way. The user overrides by typing `absorb` or `new` with the answer; don't ask. `absorb` on lines no branch commit introduced stays `new`; say so.

Include **Need from you** only when the choice depends on a fact you can't find.

### Ask with a picker

Every item message has this order:

1. The card as text, before any tool call in the turn, leaving out the `---` / **Your call** lines. Text that follows a tool result gets collapsed and never reaches the user.
2. Any `Bash` calls (the previous item's log append, `loop` work).
3. `AskUserQuestion`, last.

Never put the choice only as a typed list when the tool is available. A picker with no card above it is a failed item.

- One question, header `<n>/<total>`. Its text stands on its own, since the picker can hide the message above it: what the code does, what goes wrong, who feels it, then "Which fix?" or the question the contract sets. Options, in list order: up to 3 item options, then `Rephrase` (description: "Explain this point again in different words"). Label `<option name> (Recommended)` for ★, `<option name>` for the rest; description is its main gain and cost. With more than 3 item options, the picker carries the first 3 and the card says the rest are picked by typing their number.

The picker's free-text field takes an option number (with `absorb` or `new` to override the classification), `custom <text>`, `rephrase <hint>` and the commands below. Only without the tool, end with the **Your call** line instead.

Stop after asking. The next item goes in the next message, after the user answers.

## After each answer

- `Rephrase`: rewrite the whole card for the same item from scratch, with new wording, a different angle or example, and a simpler **In plain words**. Keep the facts, the number, and the options with their numbering. A hint (`rephrase focus on who's affected`) steers it. Ask again; nothing is logged.
- Append `<n>. <name> → <option name> [absorb <sha> | new] [after #<m>]` to the log. Add `after #<m>` when the decision only holds if item m lands. Don't spend a round trip on it: the append is a `Bash` call in the next item's message, after its card. The last item's append goes in the **Finish** message, after the decision table.
- An answer that picks no option and no command: show the same item again, card and picker, with one line saying what's needed. Don't guess, and log nothing.
- `defer`: log it as deferred; it goes to `open.md` to be decided once the other fixes have landed. When an item is decided again, the later log line replaces the earlier one.
- If the answer changes an earlier decision or makes a later item moot, say so.
- `decide-first`: show the next item.
- `loop`: write the next card, then implement this decision and run the narrowest check (type check, the related test), then ask. The picker question opens with the check result in one line. If the check fails and the fix isn't obvious, end the turn with its output instead of asking; the next item waits.

The user can type at any point: `defer` (this item), `back`, `list` (index with decisions so far), `switch to loop` / `switch to decide-first`, `switch to fixup` / `switch to amend` (logged as a new `history:` line), `stop`.

## Finish

Show the decision table: the log plus the last answer. In `loop` the fixes are already in the tree: ask one go-ahead to commit them as step 3 below does. In `decide-first`, propose an implementation order and ask for one go-ahead that covers implementing and landing everything in the log. The message keeps the item order: the table and proposal as text, the log append, then `AskUserQuestion` with `Go (Recommended)` / `Stop here`.

On the go-ahead, hand the log to a background `general-purpose` agent and give control back; say the working tree is in use until it reports. The agent works through the decisions in order without asking anything:

1. Re-read the code. If an earlier fix already resolved the item, record it as resolved by that fix. If the item's `after #<m>` didn't land, or an earlier fix made the decision wrong, record it as open with the reason. Either way, move on.
2. Implement it and run the narrowest check (type check, the related test). If the check fails and the fix isn't obvious, revert that change and record it as open with the output.
3. Commit each `new` fix on its own as it lands. With `history: fixup`, commit each `absorb` fix as it lands with `git commit --fixup=<sha>`. With `history: amend`, run `too-commit-absorb` on the `absorb` fixes after the last item, so absorb can't fold a new fix into history.

Open items go in `open.md` next to the log, each with its location and why it's open. When the agent finishes, report what landed, with the commits and check results, what earlier fixes resolved, and what's open. If anything is open, run this skill again on `open.md`.

With `history: fixup`, list the fixups with their targets, then ask with `AskUserQuestion`: `Keep fixups (Recommended)` / `Fold now`. `Fold now` runs `~/.claude/skills/too-commit-absorb/absorb.sh fold --base $(git merge-base HEAD origin/<PR base branch>)` and shows its output; the push is the user's (`git push --force-with-lease`). Kept fixups can be folded any time later the same way.

If this was started in the middle of another task, say what that task was and pick it up again with the decisions applied.
