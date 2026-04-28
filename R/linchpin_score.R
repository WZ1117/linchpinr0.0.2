#' Compute Linchpin scores for each vertex in a graph
#'
#' Linchpin score measures how locally unique a focal node is with respect to a
#' categorical attribute (for example, physician specialty). A node receives a
#' higher score when its neighbors are less likely to be connected to another
#' node with the same attribute as the focal node.
#'
#' @param g An `igraph` graph.
#' @param id Vertex attribute containing unique identifiers. Defaults to `"name"`.
#' @param attr Vertex attribute used to compare local uniqueness, such as a
#'   specialty column.
#' @param specs Optional character vector. If supplied, nodes whose `attr` value
#'   is not in `specs` return `NA`.
#' @param method Scoring logic to use. `"default"` keeps the original package
#'   behavior. `"directed_reference"` applies the directed in/out weighted
#'   formulation based on first-order and second-order ties.
#' @param focal_mode Direction used to define the focal node's immediate
#'   neighbors in a directed graph. Use values such as `"in"`, `"out"`, or
#'   `"all"`. Required for directed graphs.
#' @param neighbor_mode Direction used when checking each neighbor's other ties
#'   in a directed graph. Use values such as `"in"`, `"out"`, or `"all"`.
#'   Required for directed graphs.
#' @param type Optional alias for directed mode when
#'   `method = "directed_reference"`. Use `"out"` or `"in"`.
#' @param isolates Either `"na"` or `"zero"`. If a node has no eligible first-
#'   order ties, return `NA` or `0`.
#'
#' @return A named numeric vector of Linchpin scores.
#' @export
linchpin_score <- function(
  g,
  id = "name",
  attr = "spec",
  specs = NULL,
  method = c("default", "directed_reference"),
  focal_mode = NULL,
  neighbor_mode = NULL,
  type = NULL,
  isolates = c("na", "zero")
) {
  method <- match.arg(method)
  isolates <- match.arg(isolates)

  if (!igraph::is_igraph(g)) {
    stop("`g` must be an igraph object.", call. = FALSE)
  }

  vertex_attrs <- igraph::vertex_attr_names(g)

  if (!id %in% vertex_attrs) {
    stop("Vertex attribute `", id, "` was not found in the graph.", call. = FALSE)
  }

  if (!attr %in% vertex_attrs) {
    stop("Vertex attribute `", attr, "` was not found in the graph.", call. = FALSE)
  }

  ids <- igraph::vertex_attr(g, id)
  attrs <- igraph::vertex_attr(g, attr)

  if (anyDuplicated(ids) > 0) {
    stop("Vertex identifiers in `id` must be unique.", call. = FALSE)
  }

  directed <- igraph::is_directed(g)

  if (identical(method, "directed_reference")) {
    if (!directed) {
      stop(
        "`method = \"directed_reference\"` requires a directed graph.",
        call. = FALSE
      )
    }

    direction <- resolve_directed_type(type = type, focal_mode = focal_mode)
    return(
      linchpin_score_directed_reference(
        g = g,
        ids = ids,
        attrs = attrs,
        specs = specs,
        direction = direction,
        isolates = isolates
      )
    )
  }

  if (directed) {
    if (is.null(focal_mode) || is.null(neighbor_mode)) {
      stop(
        "Directed graphs require both `focal_mode` and `neighbor_mode`.",
        call. = FALSE
      )
    }
  } else {
    focal_mode <- "all"
    neighbor_mode <- "all"
  }

  weights <- NULL
  if ("weight" %in% igraph::edge_attr_names(g)) {
    weights <- igraph::E(g)$weight
  }

  denominator <- if (is.null(weights)) {
    igraph::degree(g, mode = focal_mode)
  } else {
    igraph::strength(g, mode = focal_mode, weights = weights)
  }

  scores <- rep(NA_real_, length(ids))

  for (i in seq_along(ids)) {
    focal_spec <- attrs[[i]]

    if (is.na(focal_spec)) {
      next
    }

    if (!is.null(specs) && !focal_spec %in% specs) {
      next
    }

    denom_value <- as.numeric(denominator[[i]])

    if (is.na(denom_value) || denom_value == 0) {
      scores[[i]] <- if (identical(isolates, "zero")) 0 else NA_real_
      next
    }

    neighbor_vertices <- igraph::neighbors(g, i, mode = focal_mode)
    neighbor_idx <- as.integer(neighbor_vertices)

    if (length(neighbor_idx) == 0) {
      scores[[i]] <- if (identical(isolates, "zero")) 0 else NA_real_
      next
    }

    numerator <- 0

    for (j in unique(neighbor_idx)) {
      second_order_vertices <- igraph::neighbors(g, j, mode = neighbor_mode)
      second_order_idx <- setdiff(unique(as.integer(second_order_vertices)), i)

      other_specs <- attrs[second_order_idx]

      if (!(focal_spec %in% other_specs)) {
        numerator <- numerator + edge_contribution(g, i, j, focal_mode, weights)
      }
    }

    scores[[i]] <- numerator / denom_value
  }

  stats::setNames(scores, ids)
}

linchpin_score_directed_reference <- function(
  g,
  ids,
  attrs,
  specs,
  direction,
  isolates
) {
  edges <- igraph::ends(g, es = igraph::E(g), names = FALSE)
  weights <- igraph::E(g)$weight

  if (is.null(weights)) {
    weights <- rep(1, nrow(edges))
  }

  edge_df <- data.frame(
    from = edges[, 1],
    to = edges[, 2],
    weight = as.numeric(weights),
    stringsAsFactors = FALSE
  )

  scores <- rep(NA_real_, length(ids))

  for (i in seq_along(ids)) {
    focal_spec <- attrs[[i]]

    if (is.na(focal_spec)) {
      next
    }

    if (!is.null(specs) && !focal_spec %in% specs) {
      next
    }

    if (identical(direction, "out")) {
      first_order <- edge_df[edge_df$from == i, , drop = FALSE]
      denominator <- sum(first_order$weight)
      first_neighbors <- unique(first_order$to)
    } else {
      first_order <- edge_df[edge_df$to == i, , drop = FALSE]
      denominator <- sum(first_order$weight)
      first_neighbors <- unique(first_order$from)
    }

    if (is.na(denominator) || denominator == 0 || length(first_neighbors) == 0) {
      scores[[i]] <- if (identical(isolates, "zero")) 0 else NA_real_
      next
    }

    numerator <- 0

    for (j in first_neighbors) {
      if (identical(direction, "out")) {
        w_focal_neighbor <- sum(edge_df$weight[edge_df$from == i & edge_df$to == j])

        second_order <- edge_df[edge_df$to == j & edge_df$from != i, , drop = FALSE]
        same_attr <- attrs[second_order$from] == focal_spec
        alt_strength <- sum(second_order$weight[same_attr], na.rm = TRUE)
      } else {
        w_focal_neighbor <- sum(edge_df$weight[edge_df$from == j & edge_df$to == i])

        second_order <- edge_df[edge_df$from == j & edge_df$to != i, , drop = FALSE]
        same_attr <- attrs[second_order$to] == focal_spec
        alt_strength <- sum(second_order$weight[same_attr], na.rm = TRUE)
      }

      numerator <- numerator + max(w_focal_neighbor - alt_strength, 0)
    }

    scores[[i]] <- numerator / denominator
  }

  stats::setNames(scores, ids)
}

resolve_directed_type <- function(type, focal_mode) {
  if (!is.null(type)) {
    return(match.arg(type, c("out", "in")))
  }

  if (!is.null(focal_mode) && focal_mode %in% c("out", "in")) {
    return(focal_mode)
  }

  stop(
    "For `method = \"directed_reference\"`, provide `type` (`\"out\"` or `\"in\"`) ",
    "or set `focal_mode` to `\"out\"`/`\"in\"`.",
    call. = FALSE
  )
}

edge_contribution <- function(g, from_idx, to_idx, focal_mode, weights) {
  if (is.null(weights)) {
    return(1)
  }

  if (!igraph::is_directed(g)) {
    edge_id <- igraph::get_edge_ids(g, vp = c(from_idx, to_idx), directed = FALSE)
    return(as.numeric(weights[[edge_id]]))
  }

  incident_edges <- igraph::incident(g, from_idx, mode = focal_mode)
  if (length(incident_edges) == 0) {
    return(0)
  }

  endpoints <- igraph::ends(g, es = incident_edges, names = FALSE)

  if (identical(focal_mode, "out")) {
    keep <- endpoints[, 2] == to_idx
  } else if (identical(focal_mode, "in")) {
    keep <- endpoints[, 1] == to_idx
  } else {
    keep <- endpoints[, 1] == to_idx | endpoints[, 2] == to_idx
  }

  matched_edges <- incident_edges[keep]

  if (length(matched_edges) == 0) {
    return(0)
  }

  sum(as.numeric(weights[matched_edges]))
}
