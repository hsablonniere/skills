---
name: markdown-preview
description: Show a markdown draft in a live preview pane to the right of the agent, using backtuick inside Herdr. Use when another skill (issue, pull-request, paper-review) or the user needs a markdown draft written, reviewed or iterated on, for example "montre-moi le brouillon", "preview the description", or whenever a long markdown text is about to be produced for the user to read.
---

# Markdown preview

Show a markdown draft in a `backtuick` pane to the right of the agent, so the user reads rendered markdown while the conversation continues on the left.

`backtuick` reloads the file by itself when it changes.
Never relaunch it after an edit.

This runs inside the Herdr desktop app. If `HC_TERMINAL_ID` is empty, skip the pane and give the file path instead.

## Workflow

### 1. Create the draft file

```bash
mktemp --suffix=.md
```

Write the draft to that file with the Write tool.
Keep the path: all later revisions edit this same file.

### 2. Open the pane

Reuse the preview pane if one was already opened in this session.
Otherwise find the agent's own pane from its terminal address, then split it to the right with `backtuick` as the program.
The split does not take the focus away from the agent.

```bash
me=$(herdr-app ls | jq -r --arg t "$HC_TERMINAL_ID" '.. | objects | select(.terminal == $t) | .pane')
herdr-app do pane.split --direction right --pane "$me" --argv '["backtuick","<file>"]'
```

The reply gives the new `pane` and `terminal` IDs. Keep the pane ID.
Announce the pane in one line (ID and purpose).

### 3. Iterate

Edit the draft file in place.
The preview updates on its own.
Discuss changes in the conversation, not in the pane.

For a second draft in the same session, close the existing pane and open a new one on the new file (step 2).

### 4. Clean up

Once the draft is consumed (issue created, PR opened, review done):

```bash
herdr-app do pane.close --pane <pane-id>
rm <file>
```

Closing the pane ends `backtuick`.
Only close the pane created by this workflow.
Keep both if the user wants to keep working on the draft.
