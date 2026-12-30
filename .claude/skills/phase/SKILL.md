---
name: phase
description: Build the next BarkSocial phase, or the phase number given, across backend, mobile and admin.
argument-hint: "[phase number]"
disable-model-invocation: true
---

Phase requested: $ARGUMENTS

If no number is given, take the first phase in `docs/PROGRESS.md` that is not marked done.

1. **Load context.** Read `CLAUDE.md`, `docs/PROGRESS.md`, this phase in `docs/04-PHASES.md`, and only the sections of the other docs that the phase points to. Look at the matching pictures in `docs/design/`. Look at the code that already exists.
2. **Check the ground.** If an earlier phase is not done, or its checks fail, say so and fix that first. Make sure git is clean, then create or switch to branch `phase-N`.
3. **Plan.** Write a short task list for backend, mobile and admin. Ask the user only if a decision costs money, deletes data or changes a rule in `docs/01-PRODUCT.md`. Otherwise choose the sensible option and note it in `docs/PROGRESS.md`.
4. **Build in this order:** schema and migration, API with tests, background jobs, mobile screens, admin pages, seed data.
5. **Verify.** Run every check in `CLAUDE.md`. Start the stack and go through each "Done when" line for real. Fix what fails. Do not mark a line done if you could not test it; write why.
6. **Record.** Update `docs/PROGRESS.md`: status, decisions, anything that needs the owner. Commit.
7. **Report in Bangla, briefly:** what works now, how to run and try it (exact commands and a test login), what the owner must do, and what the next phase is. Then stop.
