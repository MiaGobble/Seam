---
sidebar_position: 6
llms: false
---

# Using Seam with AI
Most AI models were trained before Seam 2, so, left alone, they write `State.Value` and other APIs that no longer exist. Giving your AI tool Seam's docs fixes most of that.

The docs come in a few forms made for AI:

- [llms.txt](https://seam.igottic.com/llms.txt) has the rules below and a link to every docs page.
- [llms-full.txt](https://seam.igottic.com/llms-full.txt) has the rules and every docs page in one file.
- Any docs page has a Markdown copy at the same address with `.md` on the end, like [Spring.md](https://seam.igottic.com/docs/API/states/Spring.md).

## The rules
Each setup below gives your AI the same short list of rules. They cover the mistakes AI makes most often with Seam:

<<< @/.vitepress/seam-rules.md

## Claude Code
Add this line to your project's `CLAUDE.md`:

```md
This project uses Seam, a Roblox state and animation library. Before writing Seam code, read https://seam.igottic.com/llms.txt and follow its rules.
```

Claude Code reads the page when it needs it, and can open any docs page linked from there.

## Cursor
Cursor is now called Grok Build, and the setup is the same in both. Make a rule file at `.cursor/rules/seam.mdc` that starts with this:

```md
---
description: Writing or editing code that uses the Seam library
alwaysApply: false
---
```

Then paste [the rules](#the-rules) under it. The description lets the agent pull the rule in only when it's working with Seam. If you want it in every chat, set `alwaysApply` to `true`.

To give it the full docs too, save [llms-full.txt](https://seam.igottic.com/llms-full.txt) in your project and mention its path in the rule, like `@seam-docs.txt`. The agent opens that file when it needs more than the rules.

## Chat apps
For ChatGPT, Claude, Gemini, and other chat apps, download [llms-full.txt](https://seam.igottic.com/llms-full.txt) and attach it to your chat. It has the rules and every docs page, so the model can look up exact signatures instead of guessing. Attaching the file works better than pasting the link, since not every app can open links.

## Roblox Studio Assistant
Studio's Assistant learns new libraries through skills, so give it Seam's rules as one:

1. Open Assistant, then click **...** > **Assistant Settings**.
2. Select the **Skills** tab and click **Add**.
3. Name it `seam`, and give it a description like "Writing or editing code that uses the Seam library".
4. Paste [the rules](#the-rules) into the editor.

Skills belong to your Roblox account, so this works in every place you open. Assistant loads the skill when a request matches its description, or you can load it yourself by typing `/` in the chat.
