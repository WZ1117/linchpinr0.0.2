# linchpinr 2.0.1

- Clarified the direct upgrade path from GitHub `0.0.2` in the README and
  package help.
- Clarified that the package is intended for weighted simple graphs built from
  one edge per provider pair.
- Removed `directed_reference` from the public API and kept `preferred` as the
  public weighted second-order method.
- Optimized the preferred scorer by precomputing first-order pair weights and
  second-order same-specialty totals before the scoring loop.
- Preserved the weighted preferred formula while keeping package help and
  release packaging intact.

# linchpinr 2.0.0

- No scoring-logic change relative to `1.0.0`; `linchpin_score()` returns the
  same Linchpin scores.
- Added a package help page designed to be readable directly from `?linchpinr`
  and `help("linchpinr")`.
- Refreshed the README to match the interactive help workflow.
- Kept the optimized default `linchpin_score()` implementation based on
  precomputed neighbor and weight lookups.
- Kept regression coverage for default and directed reference scoring.

# linchpinr 1.0.0

- Added an optimized default `linchpin_score()` implementation based on
  precomputed neighbor and weight lookups.
- Preserved the existing user-facing API for undirected and directed default
  scoring.
- Kept the directed reference method for weighted in/out linchpin scoring.
- Added regression coverage for default and directed scoring.
