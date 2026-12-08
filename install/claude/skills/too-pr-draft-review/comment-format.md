# PR comments drafted by an agent

Any review comment or thread reply an agent drafts for the user to post must show
who raised the point, so the author knows when the user is relaying an AI review.

- The AI part of a comment opens with a label line carrying the user's
  stance: `🤖 AI-flagged · 👍 I agree`,
  `🤖 AI-flagged · 🤔 not sure, what do you think?` or
  `🤖 AI-flagged · FYI`. Comments fully the user's get no label.
- Write the AI part neutrally ("Possible leak when…"), never in first
  person. The user's own words, if any, go first, above the label line, with no
  prefix: the label marks where the AI part starts.
- The first line after the label carries the point, as a question where it
  fits: notifications and collapsed threads show only the opening. Then the
  concrete fix. 🤔 is never blocking; FYI reads as a nit.
- Lay it out for a quick read on GitHub: short paragraphs with a blank line
  between them, one idea each; a list for steps or several cases. Inline
  code, paths and values go in backticks; multi-line code in a fenced block
  with a language tag. Each paragraph and list item on one line, with no
  hard wraps: break a line only where the text has a new line.
- Don't tell the author what their code does. Code elsewhere gets a
  permalink at the reviewed commit, not "see foo.ts line 42". Every
  reference (PR, issue, commit, task, file) is a full clickable URL, never a
  shorthand like `#123`, `owner/repo#123` or a bare SHA.
- The review summary says: "🤖 marks points raised by the AI review. Push
  back freely, and ping me if you want more context on any of them." Praise
  only there, and only when earned.

Not this:

> Great catch! This function fetches the user from the database and returns
> it. However, it doesn't handle the case where the user is not found, which
> could potentially lead to issues. Consider adding a check for robustness.

This:

````markdown
🤖 AI-flagged · 👍 I agree

What happens when `id` matches no row? `getUser` returns `undefined`, and `renderProfile` reads `.name` on it ([profile.ts#L42](https://github.com/acme/app/blob/3f2c1ab/src/profile.ts#L42)).

Throw here instead:

```ts
if (!user) throw new NotFoundError(id);
```
````
