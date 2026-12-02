library(xplyr)
options(cli.num_colors = 1, cli.width = 160, cli.unicode = FALSE)

# Use the same calls for xplyr and dplyr, including tidy selection and options.
pipeline <- function(data, pkg, keep_all = TRUE) {
  data |>
    pkg$select(cyl, gear, mpg) |>
    pkg$rename(cylinders = cyl) |>
    pkg$distinct(cylinders, gear, .keep_all = keep_all) |>
    pkg$group_by(cylinders, gear) |>
    pkg$ungroup(gear) |>
    pkg$summarise(n_gears = dplyr::n(), .groups = "drop") |>
    pkg$arrange(n_gears, cylinders)
}
xp <- asNamespace("xplyr")
dp <- asNamespace("dplyr")
messages <- capture.output(result <- pipeline(mtcars, xp), type = "message")
stopifnot(
  identical(result, pipeline(mtcars, dp)),
  any(grepl("cyl -> cylinders", messages, fixed = TRUE)),
  any(grepl("32 -> 8", messages, fixed = TRUE)),
  any(grepl("Grouping: cylinders, gear -> cylinders.", messages, fixed = TRUE)),
  any(grepl("8 -> 3", messages, fixed = TRUE)),
  any(grepl("3 of 3 row positions", messages, fixed = TRUE)),
  identical(summarise, summarize)
)

# Ties and missing values: compare the content at each position.
tied <- data.frame(x = c(2, 1, 1, NA))
messages <- capture.output(sorted <- arrange(tied, x), type = "message")
stopifnot(identical(sorted, dplyr::arrange(tied, x)),
          any(grepl("2 of 4 row positions", messages, fixed = TRUE)))
quiet <- capture.output(same <- arrange(sorted, x), type = "message")
stopifnot(!length(quiet), identical(same, sorted))

empty <- data.frame(key = factor(character(), levels = c("A", "B")))
messages <- capture.output(groups <- group_by(empty, key, .drop = FALSE), type = "message")
stopifnot(identical(groups, dplyr::group_by(empty, key, .drop = FALSE)),
          any(grepl("Groups: 2.", messages, fixed = TRUE)))
messages <- capture.output(agg <- summarise(groups, total = dplyr::n(), .groups = "keep"), type = "message")
stopifnot(identical(dplyr::group_vars(agg), "key"),
          any(grepl("Result: key.", messages, fixed = TRUE)))

# A simulated connection can render SQL but cannot return data for profiling.
if (requireNamespace("dbplyr", quietly = TRUE)) {
  remote <- dbplyr::lazy_frame(cyl = 1L, gear = 1L, mpg = 1)
  messages <- capture.output(query <- pipeline(remote, xp, keep_all = FALSE), type = "message")
  stopifnot(
    inherits(query, "tbl_lazy"),
    identical(dbplyr::sql_render(query), dbplyr::sql_render(pipeline(remote, dp, keep_all = FALSE))),
    any(grepl("cyl -> cylinders", messages, fixed = TRUE)),
    any(grepl("Grouping: cylinders, gear.", messages, fixed = TRUE)),
    !any(grepl("Rows:|row positions|Rows per group:", messages))
  )
}
