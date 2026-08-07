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
#'   behavior. `"preferred"` applies the weighted preferred-linchpin
#'   formulation based on first-order and second-order ties.
#' @param focal_mode Direction used to define the focal node's immediate
#'   neighbors in a directed graph. Use values such as `"in"`, `"out"`, or
#'   `"all"`. Required for directed graphs.
#' @param neighbor_mode Direction used when checking each neighbor's other ties
#'   in a directed graph. Use values such as `"in"`, `"out"`, or `"all"`.
#'   Required for directed graphs.
#' @param type Optional alias for directed mode when
#'   `method = "preferred"`. Use `"out"` or `"in"`.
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
  method = c("default", "preferred"),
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

  if (identical(method, "preferred")) {
    if (!directed) {
      stop(
        "`method = \"preferred\"` requires a directed graph.",
        call. = FALSE
      )
    }

    direction <- resolve_directed_type(type = type, focal_mode = focal_mode)
    return(
      linchpin_score_preferred(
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

  linchpin_score_precomputed(
    g = g,
    ids = ids,
    attrs = attrs,
    specs = specs,
    focal_mode = focal_mode,
    neighbor_mode = neighbor_mode,
    isolates = isolates
  )
}

linchpin_score_preferred <- function(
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

  preferred_lookup <- build_preferred_lookup(
    edges = edges,
    weights = as.numeric(weights),
    attrs = as.character(attrs),
    direction = direction
  )

  scores <- rep(NA_real_, length(ids))
  attrs_chr <- as.character(attrs)

  for (i in seq_along(ids)) {
    focal_spec <- attrs_chr[[i]]

    if (is.na(focal_spec)) {
      next
    }

    if (!is.null(specs) && !focal_spec %in% specs) {
      next
    }

    denominator <- preferred_lookup$denominators[[i]]
    first_order <- preferred_lookup$pair_weights[[i]]
    first_neighbors <- names(first_order)

    if (is.na(denominator) || denominator == 0 || length(first_neighbors) == 0) {
      scores[[i]] <- if (identical(isolates, "zero")) 0 else NA_real_
      next
    }

    numerator <- 0

    for (j in first_neighbors) {
      w_focal_neighbor <- first_order[[j]]
      same_spec_total <- preferred_lookup$second_order_spec_weights[[as.integer(j)]][[focal_spec]] %||% 0
      alt_strength <- max(same_spec_total - w_focal_neighbor, 0)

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
    "For `method = \"preferred\"`, provide `type` (`\"out\"` or `\"in\"`) ",
    "or set `focal_mode` to `\"out\"`/`\"in\"`.",
    call. = FALSE
  )
}

build_preferred_lookup <- function(edges, weights, attrs, direction) {
  n_vertices <- length(attrs)
  denominators <- numeric(n_vertices)
  pair_weights <- replicate(n_vertices, list(), simplify = FALSE)
  second_order_spec_weights <- replicate(n_vertices, list(), simplify = FALSE)

  if (nrow(edges) == 0) {
    return(list(
      denominators = denominators,
      pair_weights = pair_weights,
      second_order_spec_weights = second_order_spec_weights
    ))
  }

  for (e in seq_len(nrow(edges))) {
    from_idx <- edges[e, 1]
    to_idx <- edges[e, 2]
    weight_value <- weights[[e]]

    if (identical(direction, "out")) {
      denominators[[from_idx]] <- denominators[[from_idx]] + weight_value
      pair_weights[[from_idx]][[as.character(to_idx)]] <-
        (pair_weights[[from_idx]][[as.character(to_idx)]] %||% 0) + weight_value

      spec_key <- attrs[[from_idx]]
      if (!is.na(spec_key)) {
        second_order_spec_weights[[to_idx]][[spec_key]] <-
          (second_order_spec_weights[[to_idx]][[spec_key]] %||% 0) + weight_value
      }
    } else {
      denominators[[to_idx]] <- denominators[[to_idx]] + weight_value
      pair_weights[[to_idx]][[as.character(from_idx)]] <-
        (pair_weights[[to_idx]][[as.character(from_idx)]] %||% 0) + weight_value

      spec_key <- attrs[[to_idx]]
      if (!is.na(spec_key)) {
        second_order_spec_weights[[from_idx]][[spec_key]] <-
          (second_order_spec_weights[[from_idx]][[spec_key]] %||% 0) + weight_value
      }
    }
  }

  list(
    denominators = denominators,
    pair_weights = pair_weights,
    second_order_spec_weights = second_order_spec_weights
  )
}

linchpin_score_precomputed <- function(
  g,
  ids,
  attrs,
  specs,
  focal_mode,
  neighbor_mode,
  isolates
) {
  weights <- NULL
  if ("weight" %in% igraph::edge_attr_names(g)) {
    weights <- igraph::E(g)$weight
  }

  denominator <- if (is.null(weights)) {
    igraph::degree(g, mode = focal_mode)
  } else {
    igraph::strength(g, mode = focal_mode, weights = weights)
  }

  n_vertices <- length(ids)
  attrs_chr <- as.character(attrs)

  neighbors_focal <- lapply(
    seq_len(n_vertices),
    function(v) unique(as.integer(igraph::neighbors(g, v, mode = focal_mode)))
  )

  neighbors_second <- if (identical(focal_mode, neighbor_mode)) {
    neighbors_focal
  } else {
    lapply(
      seq_len(n_vertices),
      function(v) unique(as.integer(igraph::neighbors(g, v, mode = neighbor_mode)))
    )
  }

  neighbor_spec_tables <- lapply(
    neighbors_second,
    function(idx) {
      if (length(idx) == 0) {
        return(integer(0))
      }

      table(attrs_chr[idx], useNA = "no")
    }
  )

  edge_weights <- build_edge_weight_lookup(g = g, focal_mode = focal_mode, weights = weights)
  scores <- rep(NA_real_, n_vertices)

  for (i in seq_len(n_vertices)) {
    focal_spec <- attrs_chr[[i]]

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

    neighbor_idx <- neighbors_focal[[i]]

    if (length(neighbor_idx) == 0) {
      scores[[i]] <- if (identical(isolates, "zero")) 0 else NA_real_
      next
    }

    numerator <- 0

    for (j in neighbor_idx) {
      focal_count <- unname(neighbor_spec_tables[[j]][focal_spec])

      if (is.na(focal_count) || length(focal_count) == 0) {
        focal_count <- 0L
      }

      if (i %in% neighbors_second[[j]] && identical(attrs_chr[[i]], focal_spec)) {
        focal_count <- focal_count - 1L
      }

      if (focal_count <= 0) {
        numerator <- numerator + get_edge_weight(edge_weights, i, j)
      }
    }

    scores[[i]] <- numerator / denom_value
  }

  stats::setNames(scores, ids)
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

build_edge_weight_lookup <- function(g, focal_mode, weights) {
  edges <- igraph::ends(g, es = igraph::E(g), names = FALSE)
  lookup <- list()

  if (is.null(weights)) {
    if (nrow(edges) == 0) {
      return(lookup)
    }

    edge_weights <- rep(1, nrow(edges))
  } else {
    edge_weights <- as.numeric(weights)
  }

  directed <- igraph::is_directed(g)

  for (e in seq_len(nrow(edges))) {
    from_idx <- edges[e, 1]
    to_idx <- edges[e, 2]
    weight_value <- edge_weights[[e]]

    if (!directed) {
      key_forward <- edge_key(from_idx, to_idx)
      key_reverse <- edge_key(to_idx, from_idx)
      lookup[[key_forward]] <- (lookup[[key_forward]] %||% 0) + weight_value
      lookup[[key_reverse]] <- (lookup[[key_reverse]] %||% 0) + weight_value
      next
    }

    if (identical(focal_mode, "in")) {
      key <- edge_key(to_idx, from_idx)
    } else if (identical(focal_mode, "out")) {
      key <- edge_key(from_idx, to_idx)
    } else {
      key_forward <- edge_key(from_idx, to_idx)
      key_reverse <- edge_key(to_idx, from_idx)
      lookup[[key_forward]] <- (lookup[[key_forward]] %||% 0) + weight_value
      lookup[[key_reverse]] <- (lookup[[key_reverse]] %||% 0) + weight_value
      next
    }

    lookup[[key]] <- (lookup[[key]] %||% 0) + weight_value
  }

  lookup
}

edge_key <- function(from_idx, to_idx) {
  paste0(from_idx, "_", to_idx)
}

get_edge_weight <- function(edge_weights, from_idx, to_idx) {
  edge_weights[[edge_key(from_idx, to_idx)]] %||% 0
}

`%||%` <- function(x, y) {
  if (is.null(x)) {
    y
  } else {
    x
  }
}
