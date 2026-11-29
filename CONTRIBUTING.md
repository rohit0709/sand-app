# Contributing to SAND

Thank you for helping. A few rules keep the project healthy.

## The most useful help right now
SAND is an early beta. The best contributions are reports: [bugs](https://github.com/rohit0709/sand-app/issues/new?template=bug.yml), [numbers that look wrong](https://github.com/rohit0709/sand-app/issues/new?template=accuracy.yml) and [ideas](https://github.com/rohit0709/sand-app/issues/new?template=idea.yml). Never post your database, exports, strap logs or screenshots with your real health data; issues are public.

## Code contributions and the contributor licence agreement
Code contributions open once the contributor licence agreement (CLA) is in place. Until then, pull requests can't be merged, so please open an issue first to talk about a change.

When it is in place, you sign the CLA before your first pull request is merged. You keep the copyright on your work; the CLA lets the project use and license it, including under other licences later (for example, an App Store version). No contribution is merged without a signed CLA.

## Rules
- **Never commit personal data.** No databases, exports, strap logs, screenshots with real data, or anything about a real person. `.gitignore` covers the usual files; check `git status` before every commit.
- **Respect licences.** Read other projects to learn, write the method in your own words, never copy code. Never decompile any company's app or firmware.
- **Every number needs evidence.** A new metric starts as a spec in `docs/metrics/` (question, method, literature, validation) before code, and is shown as an estimate until checked against a reference.
- **Every screen follows the design system** (`docs/design/system.md`): build from the components in `app/lib/design/`, and check light and dark mode and a small phone.

## Workflow
- Branch from `main` and open a pull request; keep each one to a single change.
- `tools/check.sh` must pass before you push.
- Database changes: edit `packages/store/lib/src/tables.dart`, bump the schema version with a migration, then run `dart run build_runner build` in `packages/store`.
- Commit messages say what changed for the person using the app, in plain words.

## Code style
- **Dart:** the analyzer must be clean; line length 120.
- **Comments:** explain why, in plain sentences, and cite the paper or spec section a number comes from.
- **Wording in the app:** plain words; every unit takes a space ("68 ms", "94 %").
