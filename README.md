# xplyr

`xplyr` shows what changed at each step of a `dplyr` pipeline. For example, capping horsepower at 200 changes seven cars in `mtcars` even though the median stays the same.

```r
library(dplyr)
library(xplyr)

capped <- mtcars |>
  mutate(hp = pmin(hp, 200))

# • "hp" changed in 7 of 32 rows.
```

Install from GitHub with `remotes::install_github("jbkunst/xplyr")`. Load `xplyr` after `dplyr` to use the same verb names and get feedback in the console.

## Supported verbs

| Verbs | What you see on a local data frame |
| --- | --- |
| `filter()`, `mutate()` | Rows retained, categories lost, changes in values or missingness |
| `select()`, `rename()` | Columns added, removed, reordered or renamed |
| `distinct()` | Row counts before and after removing duplicates |
| `group_by()`, `ungroup()` | Grouping keys and, when grouping, the number and sizes of groups |
| `summarise()` / `summarize()` | Row counts before and after aggregation and the remaining grouping keys |
| `arrange()` | Number of row positions that now contain different values |

Set `options(xplyr.max_changes = Inf)` to show all detected changes.

## Examples

### See which species a filter leaves out

```r
long_petals <- iris |>
  filter(Petal.Length >= 5) |>
  mutate(Petal.Length = Petal.Length * 10)
```

The filter keeps 46 of 150 flowers. All 50 setosa observations drop out, and only two versicolor remain. Converting centimeters to millimeters then changes all 46 measurements, taking the median from 5.6 to 56.

### Count gear options by cylinder count

```r
gear_options <- mtcars |>
  select(cyl, gear) |>
  distinct() |>
  group_by(cyl) |>
  summarise(n_gears = n()) |>
  arrange(n_gears)
```

The 32 cars yield eight distinct cylinder/gear combinations. Eight-cylinder cars have two gear options in this sample. Four- and six-cylinder cars each have three.

### Inspect a database pipeline

```r
cars <- dbplyr::lazy_frame(cyl = 1L, gear = 1L)

cars |>
  group_by(cyl) |>
  summarise(n_gears = n_distinct(gear)) |>
  arrange(n_gears) |>
  show_query()
```

On a lazy table, `xplyr` reports column names and grouping changes from the query plan. `show_query()` displays the SQL. Neither step collects rows or runs a profiling query.
