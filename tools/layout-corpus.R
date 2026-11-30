#!/usr/bin/env Rscript
# Layout corpus (R-15): render every documented scene to SVG plus a
# viewport-name tree, and diff two such renders.
#
#   Rscript tools/layout-corpus.R render OUT [--lib DIR] [--src DIR]
#                                 [--gallery DIR] [--only REGEX]
#   Rscript tools/layout-corpus.R diff A B
#
# `render` runs the chunks of vignettes/articles/*.qmd, inst/examples/*.R,
# the examples of man/*.Rd and the vellumgallery gallery/*.qmd, and writes for
# each scene they draw `<scene>.svg` (random id prefixes normalised) and
# `<scene>.tree` (named viewports with their nesting, grob ids, key prefixes,
# and the warnings the render raised). Each source also gets a `<source>.log`
# with its errors and warnings.
#
#   --lib DIR      load vellumplot (and anything else found there first) from
#                  this library, e.g. one holding origin/main and one holding
#                  a branch.
#   --src DIR      the vellumplot source tree whose documents are run
#                  (default: the checkout holding this script). Use the same
#                  --src for both renders so only the package differs.
#   --gallery DIR  the vellumgallery checkout (default: ../vellumgallery next
#                  to --src, or the VELLUMGALLERY environment variable);
#                  skipped when missing.
#   --only REGEX   render only the sources whose name matches.
#
# `diff` lists every scene that was added, removed, or changed (SVG bytes,
# tree, or source log) and prints the tree differences. It exits with status
# 1 when anything changed, 0 when the two renders are identical.
#
# Scene names are `<source>-<k>`, where source is art_<article>,
# ex_<example>, rd_<topic> or gal_<page>, and k counts the scenes the source
# drew. An animation gives its first and last frame (`-f1`, `-fN`).
#
# The tree and hash read-outs live in tests/testthat/helper-layout-matrix.R,
# shared with the combination matrix test (test-layout-matrix.R).

args <- commandArgs(trailingOnly = TRUE)
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])
here <- normalizePath(file.path(dirname(script), ".."))

opt <- function(name, default = NULL) {
  i <- match(paste0("--", name), args)
  if (is.na(i)) default else args[[i + 1L]]
}

usage <- function() {
  cat(
    "Usage:\n",
    "  Rscript tools/layout-corpus.R render OUT [--lib DIR] [--src DIR] [--gallery DIR] [--only REGEX]\n",
    "  Rscript tools/layout-corpus.R diff A B\n",
    sep = ""
  )
  quit(status = 2)
}

if (length(args) < 2L) {
  usage()
}
source(file.path(here, "tests", "testthat", "helper-layout-matrix.R"))

# --- diff --------------------------------------------------------------------

corpus_diff <- function(a, b) {
  for (d in c(a, b)) {
    if (!dir.exists(d)) {
      stop("no corpus render at ", d, call. = FALSE)
    }
  }
  files <- function(d) {
    sort(list.files(d, "\\.(svg|tree|log)$"))
  }
  fa <- files(a)
  fb <- files(b)
  scene <- function(f) sub("\\.(svg|tree|log)$", "", f)
  # a source's log is not a scene
  scenes <- function(f) unique(scene(f[!grepl("\\.log$", f)]))
  added <- setdiff(fb, fa)
  removed <- setdiff(fa, fb)
  changed <- character()
  for (f in intersect(fa, fb)) {
    ra <- readBin(file.path(a, f), "raw", file.size(file.path(a, f)))
    rb <- readBin(file.path(b, f), "raw", file.size(file.path(b, f)))
    if (!identical(ra, rb)) changed <- c(changed, f)
  }
  report <- function(label, x) {
    if (length(x)) {
      cat(label, " (", length(x), "):\n", sep = "")
      cat(paste0("  ", x), sep = "\n")
    }
  }
  report("added", added)
  report("removed", removed)
  ch_scene <- unique(scene(changed))
  report("changed scenes", ch_scene)
  for (f in changed[grepl("\\.(tree|log)$", changed)]) {
    cat("\n--- ", f, "\n", sep = "")
    out <- suppressWarnings(system2(
      "diff",
      c("-u", shQuote(file.path(a, f)), shQuote(file.path(b, f))),
      stdout = TRUE
    ))
    cat(utils::head(out[-(1:2)], 60), sep = "\n")
  }
  n <- length(added) + length(removed) + length(changed)
  cat(
    "\n",
    length(scenes(c(fa, fb))),
    " scenes compared, ",
    length(unique(scene(c(added, removed, changed)))),
    " scenes or source logs differ\n",
    sep = ""
  )
  quit(status = if (n) 1L else 0L)
}

if (args[[1]] == "diff") {
  if (length(args) < 3L) {
    usage()
  }
  corpus_diff(args[[2]], args[[3]])
}
if (args[[1]] != "render") {
  usage()
}

# --- render ------------------------------------------------------------------

out <- args[[2]]
lib <- opt("lib")
src <- normalizePath(opt("src", here))
gallery <- opt(
  "gallery",
  Sys.getenv(
    "VELLUMGALLERY",
    file.path(dirname(src), "vellumgallery")
  )
)
gallery <- file.path(gallery, "gallery")
only <- opt("only")

if (!is.null(lib)) {
  .libPaths(c(normalizePath(lib), .libPaths()))
}
suppressMessages({
  library(vellumplot, lib.loc = lib)
  library(vellum)
})
dir.create(out, showWarnings = FALSE, recursive = TRUE)
out <- normalizePath(out)
work <- file.path(out, "_purl")
dir.create(work, showWarnings = FALSE)
cat(
  "vellumplot ",
  format(utils::packageVersion("vellumplot")),
  " from ",
  dirname(system.file(package = "vellumplot")),
  "\n",
  sep = ""
)

# Chunk options of the articles refer to these (`#| eval: !expr have_sf`);
# knitr::purl() evaluates them.
have_sf <- requireNamespace("sf", quietly = TRUE)
have_net <- requireNamespace("igraph", quietly = TRUE)
have_bundle <- have_net && requireNamespace("edgebundle", quietly = TRUE)

# Collect the sources as R scripts: name -> list(file, wd).
sources <- list()
add_source <- function(name, file, wd) {
  sources[[name]] <<- list(file = file, wd = wd)
}
ex <- list.files(file.path(src, "inst", "examples"), "\\.R$", full.names = TRUE)
for (f in ex[!grepl("19-datashader", ex)]) {
  add_source(paste0("ex_", sub("\\.R$", "", basename(f))), f, dirname(f))
}
art_dir <- file.path(src, "vignettes", "articles")
for (q in list.files(art_dir, "\\.qmd$", full.names = TRUE)) {
  name <- paste0("art_", sub("\\.qmd$", "", basename(q)))
  o <- file.path(work, paste0(name, ".R"))
  suppressMessages(knitr::purl(q, output = o, documentation = 0, quiet = TRUE))
  add_source(name, o, art_dir)
}
for (r in sort(list.files(
  file.path(src, "man"),
  "\\.Rd$",
  full.names = TRUE
))) {
  name <- paste0("rd_", sub("\\.Rd$", "", basename(r)))
  o <- file.path(work, paste0(name, ".R"))
  tools::Rd2ex(r, o, commentDontrun = TRUE, commentDonttest = FALSE)
  if (file.exists(o)) add_source(name, o, tempdir())
}
if (dir.exists(gallery)) {
  for (q in list.files(gallery, "\\.qmd$", full.names = TRUE)) {
    name <- paste0("gal_", sub("\\.qmd$", "", basename(q)))
    o <- file.path(work, paste0(name, ".R"))
    suppressMessages(knitr::purl(
      q,
      output = o,
      documentation = 0,
      quiet = TRUE
    ))
    add_source(name, o, gallery)
  }
} else {
  cat("no vellumgallery at ", gallery, ": skipped\n", sep = "")
}
if (!is.null(only)) {
  sources <- sources[grepl(only, names(sources))]
}

`%||%` <- function(x, y) if (is.null(x)) y else x

is_vp <- function(v) any(grepl("^vellumplot", class(v)))
is_anim <- function(v) inherits(v, "vellumplot::vellum_animation")
clean <- function(x) {
  x <- cli::ansi_strip(x)
  # temporary paths differ between runs
  gsub("[^ '\"]*Rtmp[A-Za-z0-9]+[^ '\"]*", "<tmp>", x)
}

# Render one scene (a plot, composition, table or animation) to
# `<scene>.svg` + `<scene>.tree`.
snap_one <- function(obj, scene) {
  warns <- character()
  svgs <- withCallingHandlers(
    tryCatch(
      if (is_anim(obj)) {
        fr <- list(f1 = 1L, fN = NULL)
        lapply(fr, function(k) {
          f <- tempfile(fileext = ".svg")
          on.exit(unlink(f))
          anim_frame(f, obj, frame = k)
          paste(readLines(f, warn = FALSE), collapse = "\n")
        })
      } else {
        list(plot_svg(obj))
      },
      error = function(e) structure(conditionMessage(e), class = "corpus_error")
    ),
    warning = function(w) {
      warns[[length(warns) + 1L]] <<- conditionMessage(w)
      invokeRestart("muffleWarning")
    },
    message = function(m) invokeRestart("muffleMessage")
  )
  hdr <- if (length(warns)) paste("warning:", clean(unique(warns)))
  if (inherits(svgs, "corpus_error")) {
    writeLines(
      c(hdr, paste("RENDER ERROR:", clean(unclass(svgs)))),
      file.path(out, paste0(scene, ".tree"))
    )
    return(invisible())
  }
  for (k in names(svgs) %||% "") {
    nm <- if (nzchar(k)) paste0(scene, "-", k) else scene
    s <- if (nzchar(k)) svgs[[k]] else svgs[[1]]
    writeLines(
      lm_svg_normalise(s),
      file.path(out, paste0(nm, ".svg")),
      useBytes = TRUE
    )
    writeLines(c(hdr, lm_svg_structure(s)), file.path(out, paste0(nm, ".tree")))
  }
}

t_all <- Sys.time()
for (name in names(sources)) {
  t0 <- Sys.time()
  s <- sources[[name]]
  exprs <- tryCatch(parse(s$file, keep.source = FALSE), error = function(e) {
    NULL
  })
  log <- character()
  k <- 0L
  snap <- function(obj) {
    k <<- k + 1L
    snap_one(obj, sprintf("%s-%03d", name, k))
  }
  env <- new.env(parent = globalenv())
  # write nothing, but render what the document would have saved
  env$render_plot <- function(plot, path, ...) {
    snap(plot)
    # a document that reads its file back writes it to a temporary path;
    # write that one, nothing else
    tmp <- normalizePath(tempdir())
    if (startsWith(normalizePath(dirname(path), mustWork = FALSE), tmp)) {
      vellumplot::render_plot(plot, path, ...)
    }
    invisible(plot)
  }
  env$anim_save <- function(filename, animation, ...) {
    snap(animation)
    invisible(filename)
  }
  env$vg <- function(p, name, ...) {
    snap(p)
    invisible(NULL)
  }
  env$vg_anim <- function(a, name, ...) {
    snap(a)
    invisible(NULL)
  }
  env$render_all <- function(...) invisible()
  env$anim_frame <- function(filename, animation, ...) {
    snap(animation)
    f <- tempfile(fileext = paste0(".", tools::file_ext(filename)))
    vellumplot::anim_frame(f, animation, ...)
  }
  env$pdf_pages <- function(...) invisible()
  env$ggsave <- function(...) invisible()
  env$dir.create <- function(...) invisible()
  set.seed(20261118)
  owd <- setwd(s$wd)
  for (i in seq_along(exprs)) {
    e <- exprs[[i]]
    if (grepl("source\\(\"_helper", paste(deparse(e), collapse = ""))) {
      next
    }
    w <- character()
    # what a chunk prints goes to a sink, not the console
    utils::capture.output(
      v <- withCallingHandlers(
        tryCatch(withVisible(eval(e, env)), error = function(c) {
          log <<- c(
            log,
            sprintf("[%d] ERROR %s", i, clean(conditionMessage(c)))
          )
          NULL
        }),
        warning = function(c) {
          w <<- c(w, conditionMessage(c))
          invokeRestart("muffleWarning")
        },
        message = function(c) invokeRestart("muffleMessage")
      )
    )
    if (length(w)) {
      log <- c(log, sprintf("[%d] WARN %s", i, clean(w)))
    }
    if (!is.null(v) && v$visible && is_vp(v$value)) snap(v$value)
  }
  setwd(owd)
  writeLines(log, file.path(out, paste0(name, ".log")))
  cat(sprintf(
    "%-45s %3d scenes %6.1fs\n",
    name,
    k,
    as.numeric(Sys.time() - t0, units = "secs")
  ))
}
cat(sprintf(
  "%d sources, %d scenes in %.0fs\n",
  length(sources),
  length(list.files(out, "\\.tree$")),
  as.numeric(Sys.time() - t_all, units = "secs")
))
