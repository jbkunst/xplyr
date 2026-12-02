# xplyr

`xplyr` is a small experiment around a simple question:

**after I transform a data frame, what actually changed?**

Inspired by ideas from Bret Victor and Seymour Papert, `xplyr` explores whether computation can make the consequences of a transformation easier to see and reason about, instead of asking the user to reconstruct them mentally. This can be useful while exploring or debugging data, and also in teaching contexts.

```r
library(dplyr)
library(xplyr)

starwars |>
  filter(mass > 50) |>
  mutate(bmi = mass / (height / 100)^2)
```

`xplyr` keeps ordinary `dplyr` syntax and adds a small amount of contextual feedback. It does not try to judge whether code is right or wrong.

This experiment sits alongside projects such as [`tidylog`](https://github.com/elbersb/tidylog), [`skimr`](https://docs.ropensci.org/skimr/), and [`pointblank`](https://rstudio.github.io/pointblank/), which make data operations, profiles, or validation visible in different ways. `xplyr` is not intended to compete with them; it simply explores whether showing a few consequences at the moment a transformation happens can make data pipelines easier to understand.

The wrappers use the result of each verb to describe its consequences:

| Verb | Feedback on local data |
| --- | --- |
| `filter()`, `mutate()` | Changes in observations, values and missingness |
| `select()`, `rename()` | Column names added, removed, reordered or renamed |
| `distinct()` | Rows before and after keeping distinct combinations |
| `group_by()`, `ungroup()` | Grouping keys, with group counts and sizes when grouping |
| `summarise()` / `summarize()` | Rows before and after aggregation, and grouping of the result |
| `arrange()` | How many row positions now contain different values |

By default only a few notable changes are shown. To see everything detected:

```r
options(xplyr.max_changes = Inf)
```

## Examples

### Which species survive the filter?

Keep flowers with petals at least 5 cm long, then convert the retained lengths
to millimeters. Assigning the result lets you read the feedback on its own.

```r
long_petals <- iris |>
  filter(Petal.Length >= 5) |>
  mutate(Petal.Length = Petal.Length * 10)
```

The filter keeps 46 of 150 flowers. All 50 setosa observations drop out, and
only 2 of 50 versicolor observations survive. The second step preserves those
46 rows and changes the measurement in every one:

```text
• "Petal.Length" changed in 46 of 46 rows (median 5.6 -> 56).
```

### How many cars hit the cap?

```r
capped <- mtcars |>
  mutate(hp = pmin(hp, 200))
```

```text
• "hp" changed in 7 of 32 rows.
```

The median horsepower stays the same. Counting changes row by row reveals
exactly how many observations the cap affected.

For ordinary numeric, character and logical vectors, `mutate()` reports this
count when its type, missingness and distinct-value messages would otherwise
leave an edit unexplained. Numeric medians use finite values.

### How many gear counts occur for each cylinder count?

```r
gears <- mtcars |>
  select(cyl, gear) |>
  distinct() |>
  group_by(cyl) |>
  summarise(n_gears = n()) |>
  arrange(n_gears)
```

The 32 cars have eight distinct cylinder/gear combinations. Four- and
six-cylinder cars each have three gear counts represented in this sample.
Eight-cylinder cars have two. Sorting brings that group to the top.

## Database tables

For a dbplyr lazy table, `select()`, `rename()`, `group_by()`, `ungroup()`
and `summarise()` can describe column names or grouping keys from the query
plan. xplyr does not execute a profiling query or collect rows. Row counts,
changes in the distribution and the effect of sorting are reported only on
local data frames.

```r
# A simulated table lets you inspect the SQL without a database.
cars <- dbplyr::lazy_frame(cyl = 1L, gear = 1L)
cars |>
  group_by(cyl) |>
  summarise(n_gears = n_distinct(gear)) |>
  arrange(n_gears) |>
  show_query()
```
