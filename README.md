# linchpinr

`linchpinr` computes Linchpin scores for provider networks represented as
`igraph` objects.

For teams updating directly from the GitHub `0.0.2` release, `2.0.1` keeps the
same `linchpin_score()` entry point but replaces repeated graph queries with
precomputed lookups.

The package now scores from precomputed:

- first-order neighbor lists
- second-order neighbor specialty counts
- edge-weight lookups

The package also includes the `preferred` weighted second-order method for
directed Linchpin scoring.

## Updated Since 0.0.2

- `0.0.2` exposed the original default scorer and the weighted second-order
  `directed_reference` method.
- `1.0.0` rewrote the default scorer so it builds neighbor and weight lookup
  objects once, before scoring while keeping the same pair-based Linchpin
  formula for weighted simple graphs.
- `2.0.0` did not change scoring logic. It added package-level help so the
  package can be understood directly from `?linchpinr` and `help("linchpinr")`.
- `2.0.1` renames the public weighted second-order method to
  `method = "preferred"` and removes `directed_reference` from the public API.
- `2.0.1` also optimizes `preferred` by precomputing first-order pair weights
  and second-order same-specialty totals before the scoring loop.
- The weighted second-order formula itself is unchanged from the old
  `directed_reference` calculation.

## Why 2.0.1 Is Faster

Version `0.0.2` repeatedly asked the graph for:

- the focal provider's neighbors
- each neighbor's other neighbors after removing the focal provider
- the relevant edge weight for each focal-neighbor pair

Version `2.0.1` moves that work outside the scoring loop:

- `default` builds all first-order neighbor lists once
- `default` builds all neighbor-specialty lookup tables once
- `default` builds a direct edge-weight lookup once
- `preferred` builds all first-order pair weights once
- `preferred` builds all second-order same-specialty weight totals once

That cuts down repeated `neighbors()`, attribute filtering, and edge lookup work
for every focal provider.

## Installation

Install from GitHub:

```r
install.packages("remotes")
remotes::install_github("WZ1117/linchpinr0.0.2")
```

Install from a local clone opened in RStudio:

```r
install.packages(".", repos = NULL, type = "source")
```

Install from a built source tarball:

```r
install.packages("linchpinr_2.0.1.tar.gz", repos = NULL, type = "source")
```

Inside R, open the package overview with:

```r
?linchpinr
```

## Main Function

```r
linchpin_score(
  g,
  id = "name",
  attr = "spec",
  specs = NULL,
  method = c("default", "preferred"),
  focal_mode = NULL,
  neighbor_mode = NULL,
  type = NULL,
  isolates = c("na", "zero")
)
```

## Methods

- `method = "default"` uses the optimized package scorer for undirected graphs
  and directed graphs with explicit `focal_mode` / `neighbor_mode`.
- `method = "preferred"` applies the weighted preferred-linchpin formulation
  using first-order ties and second-order subtraction.

## Expected Graph Format

`linchpinr` is intended for weighted simple graphs:

- one edge per provider pair
- `weight` equals the shared-patient count for that pair
- provider pairs should be aggregated before graph creation

This keeps the graph aligned with the scientific definition of edge strength
used by the package.

## How The Default Score Works

For each focal provider `i`:

1. find the first-order neighbors of `i`
2. filter to the focal specialty if `specs` is supplied
3. for each neighbor `j`, remove `i` conceptually and ask whether `j` still has
   another neighbor with the same specialty as `i`
4. if no same-specialty replacement exists, count that tie in the numerator
5. divide by the focal provider's degree or weighted strength

In weighted graphs, the numerator and denominator both use edge weights.

## How The Preferred Score Works

`method = "preferred"` is the directed weighted second-order formulation.

For each focal provider `i` and first-order neighbor `j`:

1. compute the first-order tie weight from `i` to `j`
2. compute the total same-specialty second-order weight available to `j`
3. subtract `i`'s own contribution from that same-specialty total
4. keep only the part of the focal tie that is not replaced by alternative
   same-specialty strength
5. sum those residual contributions and divide by the focal weighted strength

This is the same second-order weighted formula used previously under
`directed_reference`; only the public method name and implementation structure
changed.

## Worked Example

```r
library(igraph)
library(linchpinr)

g <- graph_from_data_frame(
  data.frame(
    from = c("m1", "m1", "m2"),
    to = c("s1", "s2", "s1"),
    weight = c(3, 1, 1)
  ),
  directed = FALSE,
  vertices = data.frame(
    name = c("m1", "m2", "s1", "s2"),
    spec = c("medonc", "medonc", "surgery", "surgery")
  )
)

scores <- linchpin_score(g, attr = "spec", specs = "medonc")

data.frame(
  name = V(g)$name,
  spec = V(g)$spec,
  linchpin = scores
)
```

This example gives:

- `m1` a score of `0.25` because only the `m1-s2` tie is uniquely medonc after
  accounting for the alternative medonc tie from `m2` to `s1`
- `m2` a score of `0` because `s1` still reaches medonc through `m1`
- non-medonc providers `NA` because `specs = "medonc"` filters the output

## Notes

- Vertex identifiers in `id` must be unique.
- Weighted graphs use edge weights in both the numerator and denominator.
- The package is designed for weighted simple graphs built from one row per
  provider pair.
- The optimized preferred scorer precomputes first-order pair weights and
  second-order same-specialty totals before entering the scoring loop.
- Directed graphs require `focal_mode` and `neighbor_mode` unless
  `method = "preferred"` is used with `type = "out"` or `"in"`.

## Validation

The package includes tests for:

- unweighted undirected graphs
- weighted denominator handling
- preferred in-linchpin and out-linchpin calculations
- agreement between the old and new weighted second-order formulas on the demo
  directed cases

Version `2.0.1` also ships a package help page designed to be readable from
`help()` without leaving the R session.
