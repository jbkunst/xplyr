# xplyr

`xplyr` prints a short message as each `dplyr` verb runs and returns the usual data frame. Assign the result to see just the feedback in the console.

```r
library(dplyr)
library(xplyr)

capped <- mtcars |>
  mutate(hp = pmin(hp, 200))
```

**Console**

```text
── mutate() ──

Notable changes:
• "hp" changed in 7 of 32 rows.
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

**Console**

```text
── filter() ──

Rows:
150 -> 46 (-69.3%)
Notable changes:
• "setosa" disappeared from "Species".
• "versicolor" in "Species" retained 4.0% of its observations (overall: 30.7%).

── mutate() ──

Notable changes:
• "Petal.Length" changed in 46 of 46 rows (median 5.6 -> 56).
```

### Count gear options by cylinder count

```r
gear_options <- mtcars |>
  select(cyl, gear) |>
  distinct() |>
  group_by(cyl) |>
  summarise(n_gears = n()) |>
  arrange(n_gears)
```

**Console**

```text
── select() ──

Columns: 11 -> 2.
Names removed: mpg, disp, hp, +6 more.

── distinct() ──

Rows:
32 -> 8 (-75.0%)

── group_by() ──

Grouping: cyl.
Groups: 3.
Rows per group: 2 to 3.

── summarise() ──

Rows:
8 -> 3 (-62.5%)
Result: ungrouped.

── arrange() ──

3 of 3 row positions now contain different values.
```

### Inspect a database pipeline

```r
cars <- dbplyr::lazy_frame(cyl = 1L, gear = 1L)

cars |>
  group_by(cyl) |>
  summarise(n_gears = n_distinct(gear)) |>
  arrange(n_gears) |>
  show_query()
```

**Console**

```text
── group_by() ──

Grouping: cyl.

── summarise() ──

Result: ungrouped.

<SQL>
SELECT `cyl`, COUNT(DISTINCT `gear`) AS `n_gears`
FROM `df`
GROUP BY `cyl`
ORDER BY `n_gears`
```

On a lazy table, `xplyr` reports column names and grouping changes from the query plan. `show_query()` displays the SQL. Neither step collects rows or runs a profiling query.
