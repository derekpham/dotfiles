# Java rules

Read alongside `general.md`. Add new Java rules here.

## Let the build enforce what it can

Where a repo's build runs these tools, rely on them instead of prose rules, and never weaken their config to get a green build:

- **Error Prone**: compile-time bug patterns, plus `UnusedVariable`, `UnusedMethod` and `RemoveUnusedImports` for dead code.
- **NullAway**: null safety from JSpecify `@Nullable`. Annotate what can really be null; see "Static analysis findings" in `general.md` for findings.
- **ArchUnit**: package boundaries, no cycles, no field injection.
- **Checkstyle / Spotless**: style and formatting.

When a repo lacks them, these are the tools to propose. Don't add PMD alongside Error Prone; they overlap.

## Judgment rules

No tool catches these reliably:

- Constructor injection only.
- Controllers map requests to collaborators; multi-step work (an upload pipeline, an ingest) lives in its own class.
- Classes and members are package-private unless another package needs them.
- Whole-project "unused declaration" scans aren't authoritative: anything reached only through reflection, DI (Spring) or serialization looks unused but isn't. Confirm before removing non-private symbols.
