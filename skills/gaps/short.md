# Backend gaps — short prompt

Goal: give the user one block of text they can paste into another bot. The block says what the
backend must add and why (the spec link), and nothing about how.

## Step 1 — Get the gaps

- If `/gaps` already ran in this conversation for the same tickets, reuse its result. Do not repeat
  the analysis.
- Otherwise run the analysis of `/gaps` (Steps 1–4 of `~/.claude-dev-workflow/skills/gaps/ticket.md`) and keep
  only the 🟡 Partial and ❌ Missing rows. Do not print the full report.
- No argument and no earlier analysis: ask for the ticket.

## Step 2 — Find the spec link for each gap

- The spec repository is `{{SPECS_GITHUB}}`. Read the local clone that `wf sync` prints, at the
  specs commit of `wf sync`.
- For each gap, find the spec section that requires it. Link to that section:
  `https://github.com/{{SPECS_GITHUB}}/blob/{{BASE_BRANCH}}/<path with %20 for spaces>#<anchor>`.
  The GitHub anchor is the heading in lowercase, with spaces turned into `-` and punctuation removed
  (`### Search, sorting, and filters` → `#search-sorting-and-filters`).
- If only the design asks for it (the spec does not), link the Figma node instead and say "Design:"
  instead of "Spec:".
- If neither the spec nor the design requires it, drop it from the prompt. Mention it to the user
  outside the block.

## Step 3 — Write the prompt

Rules for the text:

- No API shapes, no field names to add, no endpoint paths to create, no tables, no file paths.
  Describe what the product needs, not how to build it.
- Name existing endpoints only in "Context", so the other bot knows where the feature lives.
- One numbered item per gap: one or two plain sentences on what is missing (and what happens today,
  if that explains the need), then the spec or design link.
- If the prompt covers more than one ticket, start each item with
  `For {{TICKET_PREFIX}}-<n> (<feature>):`, so the reader knows which task misses it. An item that more
  than one ticket needs names all of them. With one ticket, name it once in "Context".
- Say which scopes or surfaces each item affects. If all items affect the same scopes, one line in
  "Context" is enough.
- Items that need a product decision go under "Question for product (do not build until
  answered)", not into the work list.
- Write simple English: short sentences, no idioms.

Output exactly one fenced `text` block in this shape, then nothing else except a short note about
dropped items, if any:

```text
Task: close the backend gaps for <feature> in the backend repository ({{BACKEND_GITHUB}}, branch {{BASE_BRANCH}}).

Context
- <what already exists on the backend, by endpoint group>
- <which frontend tickets are built and that the items below are hidden in the UI>
- <which scopes or surfaces the items apply to>
- Product spec: <link to the spec file>
- Figma: <link to the design page or frame>

What is missing

1. <For {{TICKET_PREFIX}}-<n> (<feature>), when more than one ticket:> <what is missing, one or two sentences>
   Spec: <link to the section>

2. ...

Question for product (do not build until answered)
<n>. <the open decision, one or two sentences>
   Spec: <link to the section>

Done when
- Each item above is available through <the endpoint group> for <the scopes>, with the same permissions as today.
- The changes are in the published API schema, so the web app can generate its client.
```

Leave out the "Question for product" section when there are no open decisions.
