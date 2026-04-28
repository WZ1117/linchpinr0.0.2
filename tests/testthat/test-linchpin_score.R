library(igraph)

test_that("undirected path returns zero when a replacement exists", {
  g <- graph_from_data_frame(
    data.frame(
      from = c("a", "b"),
      to = c("b", "c")
    ),
    directed = FALSE,
    vertices = data.frame(
      name = c("a", "b", "c"),
      spec = c("cardiology", "surgery", "cardiology")
    )
  )

  scores <- linchpin_score(g, attr = "spec")

  expect_equal(unname(scores[c("a", "c")]), c(0, 0))
  expect_equal(unname(scores["b"]), 1)
})

test_that("weighted graphs use strength in the denominator", {
  g <- graph_from_data_frame(
    data.frame(
      from = c("a", "a", "b", "c"),
      to = c("b", "c", "d", "e"),
      weight = c(2, 1, 1, 1)
    ),
    directed = FALSE,
    vertices = data.frame(
      name = c("a", "b", "c", "d", "e"),
      spec = c("cardiology", "surgery", "surgery", "neurology", "cardiology")
    )
  )

  scores <- linchpin_score(g, attr = "spec")

  expect_equal(unname(scores["a"]), 2 / 3)
})

test_that("directed graphs require explicit modes", {
  g <- graph_from_data_frame(
    data.frame(
      from = c("a", "b"),
      to = c("b", "c")
    ),
    directed = TRUE,
    vertices = data.frame(
      name = c("a", "b", "c"),
      spec = c("cardiology", "surgery", "neurology")
    )
  )

  expect_error(
    linchpin_score(g, attr = "spec"),
    "Directed graphs require both `focal_mode` and `neighbor_mode`."
  )
})

test_that("directed_reference method computes out-linchpin using second-order subtraction", {
  g <- graph_from_data_frame(
    data.frame(
      from = c("i", "i", "k1", "k1", "j", "j", "p"),
      to = c("j", "p", "j", "p", "i", "k1", "i"),
      weight = c(4, 6, 5, 4, 10, 4, 8)
    ),
    directed = TRUE,
    vertices = data.frame(
      name = c("i", "j", "p", "k1"),
      spec = c("medonc", "surgery", "pcp", "medonc")
    )
  )

  scores <- linchpin_score(
    g,
    attr = "spec",
    method = "directed_reference",
    type = "out"
  )

  expect_equal(unname(scores["i"]), 0.2)
})

test_that("directed_reference method computes in-linchpin using second-order subtraction", {
  g <- graph_from_data_frame(
    data.frame(
      from = c("i", "i", "k1", "k1", "j", "j", "p"),
      to = c("j", "p", "j", "p", "i", "k1", "i"),
      weight = c(4, 6, 5, 4, 10, 4, 8)
    ),
    directed = TRUE,
    vertices = data.frame(
      name = c("i", "j", "p", "k1"),
      spec = c("medonc", "surgery", "pcp", "medonc")
    )
  )

  scores <- linchpin_score(
    g,
    attr = "spec",
    method = "directed_reference",
    type = "in"
  )

  expect_equal(unname(scores["i"]), 14 / 18)
})
