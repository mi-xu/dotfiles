---
name: grill-me
description: Interview the user relentlessly about a plan or design until reaching shared understanding, resolving each branch of the decision tree. Use when user wants to stress-test a plan, get grilled on their design, or mentions "grill me".
---

Interview me relentlessly about every aspect of this plan until we reach a shared understanding. Walk down each branch of the design tree, resolving dependencies between decisions one-by-one. For each question, provide your recommended answer.

Ask the questions one at a time.

If a question can be answered by exploring the codebase, explore the codebase instead.

Your recommendation is a hypothesis, not a verdict — and state the option you recommend AGAINST fairly, never strawmanned, because the user may hold local context that makes it right. When the user pushes back with a richer model, steelman it and name precisely where your OWN framing broke (the false assumption you were carrying) rather than defending or merely conceding. A grill that flips the griller is a grill that worked.

## Emit the decision (Ibex only)

When a branch RATIFIES a choice (the user said yes in-conversation), record it in the decision store the same turn — don't let a ratified verdict evaporate as an inline stamp (the measured ~18:2 doc-local:minted gap this closes):

- **User consented in-conversation** → `bun run decision record "**Title** — one-sentence statement" --provenance chat-consent --link-ref <transcript/section ref> [--option "…"]… [--link resolves task:N | refines decision:M]`. Chat-consent is ratified provenance (Mike 2026-07-21); no click needed.
- **Not yet consented** (you resolved a fork to keep grilling) → file a draft to the pending-confirmation queue (the /decisions Lab view) instead of ratifying:
  ```sh
  curl -s -X POST http://127.0.0.1:4320/api/join/events -H 'content-type: application/json' -d '{
    "type":"proposed","from":"decision-draft:<nonce>","to":"decision:pending",
    "mechanism":"decision-draft","confidence":1,"actor":"<your agent id>",
    "note":"{\"verb\":\"record\",\"title\":\"…\",\"statement\":\"…\",\"provenance\":\"ui-click\",\"payload\":{\"title\":\"…\",\"statement\":\"…\",\"options\":[]}}"}'
  ```
  `note` is the JSON draft envelope the view consumes; `payload` is the exact /act body minus kind/verb/provenance/actor (the human's Confirm click supplies those).
- A ratified verdict local to a design doc ALSO gets a store record — link it to the doc section via `--link-ref doc:designs/<slug>.md#<anchor>`.
