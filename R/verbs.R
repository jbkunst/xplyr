#' See the effects of common dplyr verbs
#'
#' Each wrapper calls the matching dplyr verb once and returns its result.
#' On local data, the feedback can use row counts, group sizes and row order.
#' On dbplyr lazy tables, only column names and grouping keys are inspected.
#'
#' @param .data,x The input to the corresponding dplyr verb.
#' @param ... Arguments forwarded to that verb, including tidy selections and
#'   named options such as `.by`, `.groups`, `.keep_all` and `.by_group`.
#' @return The result of the corresponding dplyr verb, including its grouping.
#' @examples
#' models <- mtcars |>
#'   select(cyl, gear) |>
#'   distinct() |>
#'   group_by(cyl) |>
#'   summarise(n_gears = dplyr::n()) |>
#'   arrange(n_gears)
#' @name pipeline_verbs
NULL

has_schema <- function(x) is.data.frame(x) || inherits(x, "tbl_lazy")

format_fields <- function(fields) {
  shown <- utils::head(fields, min(length(fields), xplyr_max_changes()))
  omitted <- length(fields) - length(shown)
  if (omitted > 0) shown <- c(shown, paste0("+", omitted, " more"))
  paste(shown, collapse = ", ")
}

group_description <- function(x) {
  if (inherits(x, "rowwise_df")) return("rowwise")
  keys <- dplyr::group_vars(x)
  if (length(keys)) format_fields(keys) else "ungrouped"
}

#' @rdname pipeline_verbs
#' @export
select <- function(.data, ...) {
  result <- dplyr::select(.data, ...)
  if (!has_schema(.data)) return(result)
  old <- colnames(.data)
  new <- colnames(result)
  if (identical(old, new)) return(result)

  print_header("select")
  dropped <- setdiff(old, new)
  added <- setdiff(new, old)
  if (!length(dropped) && !length(added)) {
    cli::cli_text("Column order: {format_fields(new)}.")
  } else {
    cli::cli_text("Columns: {length(old)} -> {length(new)}.")
    if (length(dropped)) cli::cli_text("Names removed: {format_fields(dropped)}.")
    if (length(added)) cli::cli_text("Names added: {format_fields(added)}.")
  }
  result
}

#' @rdname pipeline_verbs
#' @export
rename <- function(.data, ...) {
  result <- dplyr::rename(.data, ...)
  if (!has_schema(.data)) return(result)
  old <- colnames(.data)
  new <- colnames(result)
  changed <- which(old != new)
  if (length(changed)) {
    print_header("rename")
    pairs <- paste(old[changed], new[changed], sep = " -> ")
    cli::cli_text("Renamed: {format_fields(pairs)}.")
  }
  result
}

#' @rdname pipeline_verbs
#' @export
distinct <- function(.data, ...) {
  result <- dplyr::distinct(.data, ...)
  if (is.data.frame(.data)) {
    print_header("distinct")
    print_rows(nrow(.data), nrow(result))
  }
  result
}

#' @rdname pipeline_verbs
#' @export
arrange <- function(.data, ...) {
  result <- dplyr::arrange(.data, ...)
  if (is.data.frame(.data) && nrow(.data) > 1L) {
    # Compare visible values by position. Equal duplicate rows are indistinguishable.
    # Some extension columns support sorting but have no equality proxy.
    equal <- tryCatch(vctrs::vec_equal(.data, result, na_equal = TRUE),
                      error = function(e) NULL)
    if (!is.null(equal) && any(!equal)) {
      print_header("arrange")
      cli::cli_text("{sum(!equal)} of {length(equal)} row positions now contain different values.")
    }
  }
  result
}

#' @rdname pipeline_verbs
#' @export
group_by <- function(.data, ...) {
  result <- dplyr::group_by(.data, ...)
  if (has_schema(.data)) {
    print_header("group_by")
    cli::cli_text("Grouping: {group_description(result)}.")
    if (inherits(result, "grouped_df")) {
      sizes <- dplyr::group_size(result)
      cli::cli_text("Groups: {length(sizes)}.")
      if (length(sizes)) cli::cli_text("Rows per group: {min(sizes)} to {max(sizes)}.")
    }
  }
  result
}

#' @rdname pipeline_verbs
#' @export
ungroup <- function(x, ...) {
  result <- dplyr::ungroup(x, ...)
  if (has_schema(x) && (!identical(dplyr::group_vars(x), dplyr::group_vars(result)) ||
                        inherits(x, "rowwise_df"))) {
    print_header("ungroup")
    cli::cli_text("Grouping: {group_description(x)} -> {group_description(result)}.")
  }
  result
}

#' @rdname pipeline_verbs
#' @export
summarise <- function(.data, ...) {
  result <- dplyr::summarise(.data, ...)
  if (has_schema(.data)) {
    print_header("summarise")
    if (is.data.frame(.data)) print_rows(nrow(.data), nrow(result))
    cli::cli_text("Result: {group_description(result)}.")
  }
  result
}

#' @rdname pipeline_verbs
#' @export
summarize <- summarise
