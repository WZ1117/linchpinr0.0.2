if (!requireNamespace("testthat", quietly = TRUE)) {
  quit(status = 0)
}

library(testthat)
library(linchpinr)

test_check("linchpinr")
