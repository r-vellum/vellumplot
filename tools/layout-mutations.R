#!/usr/bin/env Rscript
# Layout mutations: check that the layout safety net catches typical
# refactor slips.
#
#   Rscript tools/layout-mutations.R [--only M01,M07] [--shared-only]
#                                    [--corpus BASE --lib LIB]
#
# Each mutation in tools/layout-mutations.txt is a perl substitution on R/
# files. For each one this copies the package to a temporary directory,
# applies the patch (and fails loudly if it no longer applies), runs
# test-layout-matrix.R there, and reports how many structure snapshots
# (`structure`) and other matrix tests (`relation`: relations between
# drawn boxes that hold with any fonts) fail, and whether the macOS ink
# snapshot fails. The checkout is never touched.
#
#   --only IDS     run just these mutations (comma-separated).
#   --shared-only  run the matrix as the CI runner checks it with fonts of
#                  its own: no per-system snapshot and no ink
#                  (VELLUMPLOT_LM_SHARED_ONLY). A slip caught then is caught
#                  on Linux CI whatever its fonts.
#   --corpus BASE  also install each mutant into a temporary library and
#                  diff its corpus render (tools/layout-corpus.R) against
#                  BASE, a render of the unmutated package made on this
#                  machine. Adds about three minutes per mutation.
#   --lib LIB      library holding vellum and the other dependencies, put
#                  first on the library path of every child R process.
#   --gallery DIR  passed on to the corpus render (see layout-corpus.R).
#
# Run it on macOS outside CI to see the ink column; elsewhere it shows "-".
# Every slip should fail at least one structure snapshot or relation test; a
# slip that only changes a layout constant (M17) should fail the ink or the
# corpus, and one in a track model that no output shows yet (R03) the plan's
# and the compositions' unit tests (`unit`, test-plot-plan.R, test-compile-composition.R).

args <- commandArgs(trailingOnly = TRUE)
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])
here <- normalizePath(file.path(dirname(script), ".."))
opt <- function(name, default = NULL) {
  i <- match(paste0("--", name), args)
  if (is.na(i)) default else args[[i + 1L]]
}
only <- opt("only")
corpus_base <- opt("corpus")
deplib <- opt("lib")
gallery <- opt("gallery")
shared_only <- "--shared-only" %in% args

lines <- readLines(file.path(here, "tools", "layout-mutations.txt"))
lines <- lines[nzchar(lines) & !startsWith(lines, "#")]
muts <- do.call(
  rbind,
  lapply(strsplit(lines, "|", fixed = TRUE), function(x) {
    data.frame(
      id = x[1],
      desc = x[2],
      files = x[3],
      expr = paste(x[-(1:3)], collapse = "|"),
      stringsAsFactors = FALSE
    )
  })
)
if (!is.null(only)) {
  muts <- muts[muts$id %in% strsplit(only, ",")[[1]], ]
}

libpath <- paste(c(deplib, .libPaths()), collapse = .Platform$path.sep)
rscript <- file.path(R.home("bin"), "Rscript")
run_r <- function(code, ...) {
  f <- tempfile(fileext = ".R")
  writeLines(code, f)
  suppressWarnings(system2(
    rscript,
    f,
    stdout = TRUE,
    stderr = TRUE,
    env = c(
      paste0("R_LIBS=", libpath),
      "CI=",
      paste0("VELLUMPLOT_LM_SHARED_ONLY=", if (shared_only) "true" else ""),
      ...
    )
  ))
}

# A copy of the package with only what building and testing need.
copy_pkg <- function() {
  dst <- tempfile("vp-mut-")
  dir.create(dst)
  for (f in c(
    "DESCRIPTION",
    "NAMESPACE",
    "R",
    "tests",
    "inst",
    "man",
    ".Rbuildignore"
  )) {
    file.copy(file.path(here, f), dst, recursive = TRUE)
  }
  dst
}

# Apply a mutation; TRUE if it changed any file.
apply_mut <- function(dir, files, expr) {
  changed <- FALSE
  for (f in strsplit(files, " ", fixed = TRUE)[[1]]) {
    path <- file.path(dir, f)
    before <- readLines(path)
    status <- system2("perl", c("-0pi", "-e", shQuote(expr), shQuote(path)))
    if (status != 0) {
      stop("perl failed on ", f)
    }
    changed <- changed || !identical(before, readLines(path))
  }
  changed
}

# The matrix, and the unit tests of the plot plan and of the compositions'
# merged track models (`unit`): a slip in a track model that the output does
# not show fails those.
test_code <- function(dir) {
  sprintf(
    'r <- as.data.frame(devtools::test(%s, filter = "layout-matrix|plot-plan|compile-composition", reporter = "silent", stop_on_failure = FALSE))
    bad <- r$failed > 0 | r$error
    mx <- grepl("layout-matrix", r$file)
    ink <- mx & grepl("^ink", r$test)
    case <- mx & grepl("^case [0-9]+:", r$test)
    cat(sprintf("RESULT %%d %%s %%d %%d %%d\\n", sum(bad & case),
      if (!any(ink & !r$skipped)) "-" else if (any(bad & ink)) "FAIL" else "pass", sum(r$skipped),
      sum(bad & !mx), sum(bad & mx & !case & !ink)))',
    deparse(dir)
  )
}

out <- data.frame()
for (i in seq_len(nrow(muts))) {
  m <- muts[i, ]
  dir <- copy_pkg()
  if (!apply_mut(dir, m$files, m$expr)) {
    cat(m$id, "DOES NOT APPLY: update tools/layout-mutations.txt\n")
    out <- rbind(
      out,
      data.frame(
        id = m$id,
        desc = m$desc,
        structure = NA,
        relation = NA,
        ink = "n/a",
        unit = NA,
        corpus = "n/a"
      )
    )
    next
  }
  res <- run_r(test_code(dir))
  r <- grep("^RESULT", res, value = TRUE)
  if (!length(r)) {
    cat(res, sep = "\n")
    stop("test run for ", m$id, " gave no result")
  }
  r <- strsplit(r, " ")[[1]]
  corpus <- "-"
  if (!is.null(corpus_base)) {
    lib <- tempfile("vp-mutlib-")
    dir.create(lib)
    system2(
      file.path(R.home("bin"), "R"),
      c(
        "CMD",
        "INSTALL",
        "--no-docs",
        "--no-test-load",
        "-l",
        shQuote(lib),
        shQuote(dir)
      ),
      stdout = FALSE,
      stderr = FALSE,
      env = paste0("R_LIBS=", libpath)
    )
    cdir <- tempfile("vp-mutcorpus-")
    corpus_r <- file.path(here, "tools", "layout-corpus.R")
    system2(
      rscript,
      c(
        shQuote(corpus_r),
        "render",
        shQuote(cdir),
        "--lib",
        shQuote(lib),
        "--src",
        shQuote(here),
        if (!is.null(gallery)) c("--gallery", shQuote(gallery))
      ),
      stdout = FALSE,
      stderr = FALSE,
      env = paste0("R_LIBS=", libpath)
    )
    d <- suppressWarnings(system2(
      rscript,
      c(shQuote(corpus_r), "diff", shQuote(corpus_base), shQuote(cdir)),
      stdout = TRUE
    ))
    corpus <- sub(
      " scenes or source logs differ",
      "",
      sub(".*compared, ", "", utils::tail(d, 1))
    )
    unlink(c(lib, cdir), recursive = TRUE)
  }
  unlink(dir, recursive = TRUE)
  row <- data.frame(
    id = m$id,
    desc = m$desc,
    structure = as.integer(r[2]),
    relation = as.integer(r[6]),
    ink = r[3],
    unit = as.integer(r[5]),
    corpus = corpus
  )
  cat(sprintf(
    "%s structure=%d relation=%d ink=%s unit=%d corpus=%s  %s\n",
    m$id,
    row$structure,
    row$relation,
    row$ink,
    row$unit,
    row$corpus,
    m$desc
  ))
  out <- rbind(out, row)
}

cat("\n")
options(width = 200)
print(out, row.names = FALSE, right = FALSE)
# A unit test alone catches only the slips listed here: slips in a track model
# that no output shows. Any other slip must show in the output.
unit_only <- c("R03")
missed <- out$id[
  !is.na(out$structure) &
    out$structure == 0 &
    out$relation == 0 &
    out$ink != "FAIL" &
    !(out$unit > 0 & out$id %in% unit_only) &
    !(out$corpus != "-" & out$corpus != "0")
]
if (length(missed)) {
  cat("\nnot caught:", paste(missed, collapse = ", "), "\n")
  quit(status = 1)
}
cat("\nall caught\n")
