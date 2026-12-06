# vellumplot: agent notes

## Tests

- `tests/testthat/test-<file>.R` tests `R/<file>.R`. A file that would
  pass about 1,500 lines splits as `test-<file>-<topic>.R`. End-to-end
  suites that cross many files keep their own names
  (`test-layout-matrix.R`).
- Name each test after the behaviour it checks. Test names, comments and
  file names carry no tracker ids, sprint or review rounds, or
  “fix”/“regression” wording; a GitHub issue link (`#123`) may stay
  where it explains why.
- Shared setup and helpers live in `tests/testthat/helper-*.R`; do not
  copy a helper into a test file.
- A snapshot moves and renames with its test (`_snaps/<file>.md`, one
  entry per test name). Run the layout matrix only through
  `devtools::test()`, never `test_file()` alone (see `tools/README.md`).

## Source comments

- Comments in `R/` and `tools/` explain why the code does what it does.
  They do not cite tracker ids, sprints or review rounds, and do not
  narrate history; a GitHub issue link (`#123`) may stay where it
  explains why.
