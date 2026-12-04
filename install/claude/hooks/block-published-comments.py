#!/usr/bin/env python3
"""PreToolUse gate: comments and reviews on code hosts only ever go out as drafts.

Blocks any call that would publish a comment, reply or review on GitHub,
GitLab or Bitbucket:
  - gh pr comment, gh issue comment, gh pr review, glab mr/issue note
  - gh api / glab api / curl writes to comment, reply, note, discussion,
    review-submit and draft-publish endpoints
  - a REST review created with an `event` (that submits it)
  - GraphQL mutations that publish: submitPullRequestReview, addComment,
    addPullRequestReview with an event, thread replies outside a pending
    review, GitLab createNote / publishDraftNote, ...
  - MCP tools on code-host servers that add, post or submit comments, unless
    the tool works on a pending/draft review

Allowed: reads, a REST review without `event` (stays PENDING),
addPullRequestReviewThread(Reply) with a pullRequestReviewId, updating a
review's body, GitLab draft_notes.

Contract: reads the PreToolUse JSON on stdin. Exit 0 allows; exit 2 blocks and
feeds stderr back to the agent.
"""
import json
import os
import re
import sys

START = r"(?:^|[;&|(\n`]|\$\()\s*(?:\w+=\S*\s+)*"

PUBLISHING_CLI = re.compile(
    START + r"(?:gh\s+(?:pr|issue)\s+comment|gh\s+pr\s+review|glab\s+(?:mr|issue)\s+note)\b"
)
API_CALL = re.compile(START + r"(?:gh\s+api|glab\s+api|curl)\b")
WRITE = re.compile(
    r"(?:^|\s)(?:-X\s*|--method[\s=]+|--request[\s=]+)['\"]?(?:POST|PUT|PATCH|DELETE)"
    r"|(?:^|\s)(?:-[fFdT]|--field|--raw-field|--input|--data\S*|--json|--form)(?:[\s=]|$)",
    re.I,
)
PUBLISHING_PATH = re.compile(
    r"/(?:comments|replies|notes|discussions|events|dismissals|publish|bulk_publish)(?:[/?\s'\"]|$)"
)
REVIEW_CREATE = re.compile(r"/pulls/\d+/reviews(?:[?\s'\"]|$)")
EVENT_FIELD = re.compile(r"(?<!\\)[\"']?\bevent[\"']?\s*[:=]")
GRAPHQL = re.compile(r"\bgraphql\b")
PUBLISHING_MUTATIONS = re.compile(
    r"\b(?:submitPullRequestReview|addComment|addDiscussionComment|addPullRequestReviewComment"
    r"|updateIssueComment|updatePullRequestReviewComment|updateDiscussionComment"
    r"|createNote|createDiffNote|createImageDiffNote|updateNote|publishDraftNote|bulkPublishDraftNotes)\b"
)
REVIEW_MUTATION = re.compile(r"\baddPullRequestReview\b")
THREAD_MUTATION = re.compile(r"\baddPullRequestReviewThread(?:Reply)?\b")
FILE_ARG = re.compile(r"(?:--input\s+|=@|\s@)(['\"]?)([^\s'\"]+)\1")

CODE_HOSTS = re.compile(r"github|gitlab|bitbucket", re.I)
MCP_TARGET = re.compile(r"comment|review|reply|note|discussion", re.I)
MCP_WRITE = re.compile(r"add|create|post|reply|update|edit|write", re.I)
MCP_SUBMIT = re.compile(r"submit|publish", re.I)
MCP_DRAFT = re.compile(r"pending|draft", re.I)

HELP = (
    "Comments and reviews on remote repositories go out only as drafts the user "
    "submits by hand. Post through the too-pr-draft-review skill (GitHub pending "
    "review, GitLab draft_notes). Don't work around this block; if no draft "
    "route exists, stop and tell the user."
)


def segments(command, pattern):
    starts = [m.start() for m in pattern.finditer(command)]
    return [command[a:b] for a, b in zip(starts, starts[1:] + [len(command)])]


def with_files(segment, cwd):
    text = segment
    for _, path in FILE_ARG.findall(segment):
        if path == "-":
            continue
        try:
            with open(os.path.join(cwd, os.path.expanduser(path))) as f:
                text += "\n" + f.read(200_000)
        except OSError:
            pass
    return text


def check_graphql(text):
    hit = PUBLISHING_MUTATIONS.search(text)
    if hit:
        return f"GraphQL mutation {hit.group(0)} publishes at once"
    if REVIEW_MUTATION.search(text) and re.search(r"\bevent\s*:", text):
        return "addPullRequestReview with an event submits the review"
    if THREAD_MUTATION.search(text) and "pullRequestReviewId" not in text:
        return "a review thread or reply outside a pending review publishes at once"
    return None


def check_bash(command, cwd):
    hit = PUBLISHING_CLI.search(command)
    if hit:
        return f"`{hit.group(0).strip(' ;&|(`$')}` publishes at once"
    for segment in segments(command, API_CALL):
        text = with_files(segment, cwd)
        if GRAPHQL.search(segment):
            reason = check_graphql(text)
            if reason:
                return reason
            continue
        if not WRITE.search(segment):
            continue
        hit = PUBLISHING_PATH.search(segment)
        if hit:
            return f"a write to {hit.group(0).strip()!r} publishes"
        if REVIEW_CREATE.search(segment) and EVENT_FIELD.search(text):
            return "a review created with `event` is submitted, not left pending"
    return None


def check_mcp(name, tool_input):
    if not CODE_HOSTS.search(name):
        return None
    method = str(tool_input.get("method", ""))
    if MCP_SUBMIT.search(name) or MCP_SUBMIT.search(method):
        return f"{name} submits or publishes"
    if tool_input.get("event"):
        return f"{name} with an event submits the review"
    if MCP_DRAFT.search(name) or MCP_DRAFT.search(method):
        return None
    tool = name.split("__")[-1]
    if MCP_TARGET.search(tool) and MCP_WRITE.search(tool):
        return f"{name} posts outside a pending/draft review"
    return None


def main():
    try:
        data = json.load(sys.stdin)
    except Exception:
        sys.exit(0)
    name = data.get("tool_name", "")
    tool_input = data.get("tool_input") or {}
    if name == "Bash":
        reason = check_bash(tool_input.get("command", ""), data.get("cwd") or os.getcwd())
    elif name.startswith("mcp__"):
        reason = check_mcp(name, tool_input)
    else:
        reason = None
    if reason:
        print(f"Blocked: {reason}.\n{HELP}", file=sys.stderr)
        sys.exit(2)
    sys.exit(0)


if __name__ == "__main__":
    main()
