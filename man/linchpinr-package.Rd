\name{linchpinr-package}
\alias{linchpinr}
\alias{linchpinr-package}
\title{linchpinr: Compute Linchpin Scores in Provider Networks}
\description{
\code{linchpinr} computes Linchpin scores for provider networks represented as
\code{igraph} objects.
}
\details{
The package keeps the existing \code{linchpin_score()} interface while using a
faster default implementation based on precomputed:
\itemize{
  \item first-order neighbor lists
  \item second-order neighbor specialty counts
  \item edge-weight lookups
}

The package also includes the \code{preferred} weighted second-order method for
directed Linchpin scoring.
}
\section{Open In Help}{
After installation, open this overview inside R with:

\preformatted{
?linchpinr
}
}
\section{Installation}{
Install from GitHub:

\preformatted{
install.packages("remotes")
remotes::install_github("WZ1117/linchpinr0.0.2")
}

Install from a local clone opened in RStudio:

\preformatted{
install.packages(".", repos = NULL, type = "source")
}

Install from a built source tarball:

\preformatted{
install.packages("linchpinr_2.0.1.tar.gz", repos = NULL, type = "source")
}
}
\section{Main Function}{
\preformatted{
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
}
}
\section{Methods}{
\itemize{
  \item \code{method = "default"} uses the optimized package scorer for
  undirected graphs and directed graphs with explicit \code{focal_mode} and
  \code{neighbor_mode}.
  \item \code{method = "preferred"} applies the weighted preferred-linchpin
  formulation using first-order ties and second-order subtraction.
}
}
\section{Expected Graph Format}{
\code{linchpinr} is intended for weighted simple graphs:
\itemize{
  \item one edge per provider pair
  \item \code{weight} equals the shared-patient count for that pair
  \item provider pairs should be aggregated before graph creation
}
}
\section{Updated Since 0.0.2}{
\itemize{
  \item \code{0.0.2} exposed the original default scorer and the weighted
  second-order \code{directed_reference} method.
  \item \code{1.0.0} rewrote the default scorer so it builds neighbor and
  weight lookup objects once, before scoring while keeping the same pair-based
  Linchpin formula for weighted simple graphs.
  \item \code{2.0.0} did not change scoring logic. It added package-level help
  so the package can be understood directly from \code{?linchpinr} and
  \code{help("linchpinr")}.
  \item \code{2.0.1} renames the public weighted second-order method to
  \code{method = "preferred"} and removes \code{directed_reference} from the
  public API.
  \item \code{2.0.1} also optimizes \code{preferred} by precomputing
  first-order pair weights and second-order same-specialty totals before the
  scoring loop.
  \item The weighted second-order formula itself is unchanged from the old
  \code{directed_reference} calculation.
}
}
\section{How The Score Works}{
For each focal provider \code{i}:

\itemize{
  \item find the first-order neighbors of \code{i}
  \item if \code{specs} is supplied, keep only focal providers in that set
  \item for each neighbor \code{j}, remove \code{i} conceptually and ask
  whether \code{j} still has another neighbor with the same specialty as
  \code{i}
  \item if no same-specialty replacement exists, count that tie in the
  numerator
  \item divide by the focal provider's degree or weighted strength
}
}
\section{How Preferred Works}{
\code{method = "preferred"} is the directed weighted second-order
formulation.

For each focal provider \code{i} and first-order neighbor \code{j}:

\itemize{
  \item compute the first-order tie weight from \code{i} to \code{j}
  \item compute the total same-specialty second-order weight available to
  \code{j}
  \item subtract \code{i}'s own contribution from that same-specialty total
  \item keep only the part of the focal tie that is not replaced by
  alternative same-specialty strength
  \item sum those residual contributions and divide by the focal weighted
  strength
}
}
\section{Notes}{
\itemize{
  \item Vertex identifiers in \code{id} must be unique.
  \item Weighted graphs use edge weights in both the numerator and denominator.
  \item The package is designed for weighted simple graphs built from one row
  per provider pair.
  \item The optimized preferred scorer precomputes first-order pair weights and
  second-order same-specialty totals before entering the scoring loop.
  \item Directed graphs require \code{focal_mode} and \code{neighbor_mode}
  unless \code{method = "preferred"} is used with \code{type = "out"} or
  \code{"in"}.
}
}
\section{Validation}{
The package includes tests for:
\itemize{
  \item unweighted undirected graphs
  \item weighted denominator handling
  \item preferred in-linchpin and out-linchpin calculations
  \item agreement between the old and new weighted second-order formulas on
  demo directed cases
}
}
\examples{
library(igraph)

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

linchpin_score(g, attr = "spec", specs = "medonc")
}
\seealso{
\code{\link{linchpin_score}}
}
\docType{package}
