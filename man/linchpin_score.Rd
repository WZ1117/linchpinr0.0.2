\name{linchpin_score}
\alias{linchpin_score}
\title{Compute Linchpin scores for each vertex in a graph}
\usage{
linchpin_score(
  g,
  id = "name",
  attr = "spec",
  specs = NULL,
  method = c("default", "directed_reference"),
  focal_mode = NULL,
  neighbor_mode = NULL,
  type = NULL,
  isolates = c("na", "zero")
)
}
\arguments{
  \item{g}{An \code{igraph} graph.}
  \item{id}{Vertex attribute containing unique identifiers.}
  \item{attr}{Vertex attribute used to compare local uniqueness.}
  \item{specs}{Optional character vector. Nodes outside this set return \code{NA}.}
  \item{method}{Scoring logic to use. \code{"default"} keeps the original package behavior. \code{"directed_reference"} applies the directed in/out weighted formulation based on first-order and second-order ties.}
  \item{focal_mode}{Direction used to define the focal node's immediate neighbors in a directed graph. Use values such as \code{"in"}, \code{"out"}, or \code{"all"}. Required for directed graphs.}
  \item{neighbor_mode}{Direction used when checking each neighbor's other ties in a directed graph. Use values such as \code{"in"}, \code{"out"}, or \code{"all"}. Required for directed graphs.}
  \item{type}{Optional alias for directed mode when \code{method = "directed_reference"}. Use \code{"out"} or \code{"in"}.}
  \item{isolates}{Either \code{"na"} or \code{"zero"}. If a node has no eligible first-order ties, return \code{NA} or \code{0}.}
}
\value{
A named numeric vector of Linchpin scores.
}
\description{
Linchpin score measures how locally unique a focal node is with respect to a
categorical attribute such as physician specialty.
}
\examples{
library(igraph)

g <- graph_from_data_frame(
  data.frame(from = c("a", "b", "b"), to = c("b", "c", "d")),
  directed = FALSE,
  vertices = data.frame(
    name = c("a", "b", "c", "d"),
    spec = c("medical oncology", "surgery", "radiation oncology", "pcp")
  )
)

linchpin_score(g, attr = "spec")
}
