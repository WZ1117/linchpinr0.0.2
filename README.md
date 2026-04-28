# linchpinr

`linchpinr` computes the Linchpin score, a network measure for identifying
locally unique physicians in provider networks.

The package exports:

- `linchpin_score()`: computes a Linchpin score for each node in an `igraph` network by measuring whether that node's neighbors have access to another node with the same categorical attribute.

## Installation

Install directly from GitHub:

```r
install.packages("remotes")
remotes::install_github("WZ1117/linchpinr")
```

Install from a source tarball downloaded from GitHub Releases:

```r
install.packages("linchpinr_0.0.2.tar.gz", repos = NULL, type = "source")
```

Install from a local clone of the repository:

```r
install.packages(".", repos = NULL, type = "source")
```

## Two Methods

`linchpin_score()` supports two scoring logics:

- `method = "default"`: original package logic (works for undirected and directed graphs).
- `method = "directed_reference"`: directed in/out formulation with second-order weighted subtraction.

Use `type = "out"` or `type = "in"` with `method = "directed_reference"`.

## Examples

```r
library(igraph)
library(linchpinr)

g <- graph_from_data_frame(
  data.frame(
    from = c("a", "b", "b"),
    to = c("b", "c", "d")
  ),
  directed = FALSE,
  vertices = data.frame(
    name = c("a", "b", "c", "d"),
    spec = c("medical oncology", "surgery", "radiation oncology", "pcp")
  )
)

linchpin_score(g, attr = "spec")
```

Directed reference mode:

```r
g_dir <- graph_from_data_frame(
  data.frame(
    from = c("i", "i", "k1", "k1", "j", "j", "p"),
    to = c("j", "p", "j", "p", "i", "k1", "i"),
    weight = c(4, 6, 5, 4, 10, 4, 8)
  ),
  directed = TRUE,
  vertices = data.frame(
    name = c("i", "j", "p", "k1"),
    spec = c("medical oncology", "surgery", "pcp", "medical oncology")
  )
)

# Out-linchpin
linchpin_score(g_dir, attr = "spec", method = "directed_reference", type = "out")

# In-linchpin
linchpin_score(g_dir, attr = "spec", method = "directed_reference", type = "in")
```

Validation test case outputs for node `i`:

```r
linchpin_score(g_dir, attr = "spec", method = "directed_reference", type = "out")["i"]
# 0.2

linchpin_score(g_dir, attr = "spec", method = "directed_reference", type = "in")["i"]
# 14/18 = 0.7777778
```

## Output

`linchpin_score()` returns a named numeric vector with one score per node.

Scores range from 0 to 1:

- `0` means the focal node's neighbors all have access to another node with the same attribute.
- `1` means none of the focal node's neighbors have access to another node with the same attribute.

## Main Arguments

- `g`: an `igraph` network.
- `id`: the vertex attribute used as the node identifier. By default this is `name`.
- `attr`: the vertex attribute used to define node type, such as specialty, role, or status.
- `specs`: an optional subset of attribute values to score. Nodes outside this set return `NA`.
- `method`: scoring logic. Use `"default"` for the original package behavior, or `"directed_reference"` for directed in/out second-order weighted logic.
- `focal_mode`: for directed graphs, the direction used to define the focal node's first-order neighbors (`"in"`, `"out"`, or `"all"`).
- `neighbor_mode`: for directed graphs, the direction used when checking each neighbor's other ties (`"in"`, `"out"`, or `"all"`).
- `type`: when `method = "directed_reference"`, use `"out"` or `"in"` to choose out-linchpin vs in-linchpin.
- `isolates`: controls how nodes with no eligible first-order ties are returned. Use `"na"` to return `NA` or `"zero"` to return `0`.

## Notes

- The graph must be an `igraph` object.
- The comparison variable must be stored as a vertex attribute.
- For directed graphs in `method = "default"`, supply both `focal_mode` and `neighbor_mode`.
- For `method = "directed_reference"`, provide `type = "out"` or `type = "in"`.
- For weighted graphs, edge weights are used in the denominator and numerator.

## Repository

Source repository:

<https://github.com/WZ1117/linchpinr0.0.2>

Release downloads:

Use the `linchpinr_0.0.2.tar.gz` asset attached to the GitHub Release for version `v0.0.2`.
