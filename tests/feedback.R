library(xplyr)

options(cli.num_colors = 1, cli.width = 120, cli.unicode = FALSE)

messages <- capture.output({
  petals <- iris |>
    filter(Petal.Length >= 5) |>
    mutate(Petal.Length = Petal.Length * 10)
}, type = "message")
expected <- iris |>
  dplyr::filter(Petal.Length >= 5) |>
  dplyr::mutate(Petal.Length = Petal.Length * 10)
stopifnot(
  identical(petals, expected),
  any(grepl('"setosa" disappeared', messages, fixed = TRUE)),
  any(grepl("retained 4.0%", messages, fixed = TRUE)),
  any(grepl("46 of 46 rows (median 5.6 -> 56)", messages, fixed = TRUE))
)

messages <- capture.output(capped <- mutate(mtcars, hp = pmin(hp, 200)), type = "message")
stopifnot(
  identical(capped, dplyr::mutate(mtcars, hp = pmin(hp, 200))),
  any(grepl('"hp" changed in 7 of 32 rows.', messages, fixed = TRUE))
)

# A missing value moving between rows leaves the missing rate unchanged.
d <- data.frame(label = c(NA, "a", "b", NA))
messages <- capture.output(moved <- mutate(d, label = c("a", NA, "c", NA)), type = "message")
stopifnot(any(grepl("3 of 4 rows", messages, fixed = TRUE)))
unchanged <- capture.output(same <- mutate(d, label = label), type = "message")
stopifnot(identical(same, d), length(unchanged) == 0L)

# Braces in data are literal text in the console.
labels <- data.frame(group = c("A {site}", "B"))
messages <- capture.output(kept <- filter(labels, group == "B"), type = "message")
stopifnot(
  identical(kept, dplyr::filter(labels, group == "B")),
  any(grepl('"A {site}" disappeared', messages, fixed = TRUE))
)
