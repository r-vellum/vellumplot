#!/usr/bin/env Rscript
# Layout corpus: render every documented scene to SVG plus a
# viewport-name tree, and diff two such renders.
#
#   Rscript tools/layout-corpus.R render OUT [--lib DIR] [--src DIR]
#                                 [--gallery DIR] [--only REGEX]
#   Rscript tools/layout-corpus.R diff A B
#
# `render` runs the chunks of vignettes/articles/*.qmd, inst/examples/*.R,
# the examples of man/*.Rd and the vellumgallery gallery/*.qmd, and writes for
# each scene they draw `<scene>.svg` (random id prefixes normalised) and
# `<scene>.tree` (the font-free structure of test-layout-matrix.R: named
# viewports with their nesting and grob ids, pannable panels, non-tick text,
# key prefixes, the vl_scene_model() panel scales and meta counts, and the
# warnings and messages the render raised). Each source also gets a `<source>.log` with
# its errors and warnings. A scene is every plot a source shows, prints,
# saves, or assigns (the last value of each name per top-level expression),
# counted once: an object as_vellum_scene() draws (a plot, composition,
# table or free() cell) or an animation, but not a plot without layers that
# is only assigned (a base later plots add layers to). A document that reads
# a chunk's code through `knitr::knit_code$get()` finds it, as when knitted.
#
# Examples and Rd examples run in a fresh temporary directory; articles in
# their own directory, where `dir.create()` is a no-op so nothing is written
# into the source tree. Gallery pages save their figures in more ways than
# the stubs below catch (pdf_pages(), pptx_pages(), graphics devices, an MCP
# server subprocess), so they run in a temporary copy of the gallery
# directory and the vellumgallery checkout is never written. Rd examples inside `\dontrun{}`
# run for the topics in `rd_run_dontrun` (safe offline) and stay commented
# out for the rest, which the header lists.
#
#   --lib DIR      load vellumplot (and anything else found there first) from
#                  this library, e.g. one holding origin/main and one holding
#                  a branch. R subprocesses the documents start get it too,
#                  through R_LIBS.
#   --src DIR      the vellumplot source tree whose documents are run
#                  (default: the checkout holding this script). Use the same
#                  --src for both renders so only the package differs.
#   --gallery DIR  the vellumgallery checkout (default: the VELLUMGALLERY
#                  environment variable, else ../vellumgallery next to
#                  --src). A render stops when it is not found, so a
#                  worktree's render cannot silently leave the gallery out;
#                  `--gallery none` (or VELLUMGALLERY=none) skips it.
#   --only REGEX   render only the sources whose name matches.
#
# A render ends by listing the sources that stopped with an error at top
# level and the scenes that failed to render, and then exits with status 1.
#
# `diff` lists every scene that was added, removed, or changed (SVG bytes,
# tree, or source log) and prints the tree differences. It exits with status
# 1 when anything changed, 0 when the two renders are identical, and 2 when a
# directory is missing.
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
      cat("no corpus render at ", d, "\n", sep = "")
      quit(status = 2)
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
skip_gallery <- identical(gallery, "none")
gallery <- file.path(gallery, "gallery")
if (!skip_gallery && !dir.exists(gallery)) {
  cat(
    "no vellumgallery at ",
    gallery,
    ": pass --gallery DIR (or set ",
    "VELLUMGALLERY), or --gallery none to render without it\n",
    sep = ""
  )
  quit(status = 2)
}
only <- opt("only")

if (!is.null(lib)) {
  lib <- normalizePath(lib)
  .libPaths(c(lib, .libPaths()))
  # Gallery pages start R subprocesses (agent-specs runs `Rscript -e
  # vellumplot::mcp_serve()`); they read their library from R_LIBS, so without
  # it they would load the default library's vellumplot and a main-vs-branch
  # diff would compare main with main for those scenes.
  old_libs <- Sys.getenv("R_LIBS")
  Sys.setenv(
    R_LIBS = paste(
      c(lib, if (nzchar(old_libs)) old_libs),
      collapse = .Platform$path.sep
    )
  )
}
suppressMessages({
  library(vellumplot, lib.loc = lib)
  library(vellum)
})
dir.create(out, showWarnings = FALSE, recursive = TRUE)
out <- normalizePath(out)
work <- file.path(out, "_purl")
dir.create(work, showWarnings = FALSE)
for (pkg in c("vellumplot", "vellum")) {
  cat(
    pkg,
    " ",
    format(utils::packageVersion(pkg)),
    " from ",
    dirname(system.file(package = pkg)),
    "\n",
    sep = ""
  )
}

# \dontrun{} Rd examples that are safe to run offline (with the writers
# stubbed below). The rest stay commented out: clip (uses undefined objects),
# gt_vsparkline (a gt table, not a scene), mark_image (reads local PNGs).
rd_run_dontrun <- c(
  "anim_frame",
  "anim_save",
  "animate",
  "annotate",
  "coord_sf",
  "map_decorations",
  "mark_graph",
  "mark_sf",
  "scale_edge",
  "scale_edge_width",
  "scale_fill_binned",
  "select_neighbours",
  "vgraph"
)

# Chunk options of the articles refer to these (`#| eval: !expr have_sf`);
# knitr::purl() evaluates them.
have_sf <- requireNamespace("sf", quietly = TRUE)
have_net <- requireNamespace("igraph", quietly = TRUE)
have_bundle <- have_net && requireNamespace("edgebundle", quietly = TRUE)

# Collect the sources as R scripts: name -> list(file, wd, chunks).
sources <- list()
add_source <- function(name, file, wd, chunks = NULL) {
  sources[[name]] <<- list(file = file, wd = wd, chunks = chunks)
}
# knitr::purl() document `q` to `o`, returning the code of its chunks by
# label: a page may evaluate a chunk it shows with `eval: false` through
# `knitr::knit_code$get(label)`, which knitr fills only while it processes
# the document.
purl_chunks <- function(q, o) {
  code <- list()
  old <- knitr::knit_hooks$get("document")
  on.exit(knitr::knit_hooks$set(document = old))
  knitr::knit_hooks$set(document = function(x) {
    code <<- knitr::knit_code$get()
    x
  })
  suppressMessages(knitr::purl(q, output = o, documentation = 0, quiet = TRUE))
  code
}
ex <- list.files(file.path(src, "inst", "examples"), "\\.R$", full.names = TRUE)
for (f in ex[!grepl("19-datashader", ex)]) {
  add_source(paste0("ex_", sub("\\.R$", "", basename(f))), f, NULL)
}
art_dir <- file.path(src, "vignettes", "articles")
for (q in list.files(art_dir, "\\.qmd$", full.names = TRUE)) {
  name <- paste0("art_", sub("\\.qmd$", "", basename(q)))
  o <- file.path(work, paste0(name, ".R"))
  add_source(name, o, art_dir, purl_chunks(q, o))
}
for (r in sort(list.files(
  file.path(src, "man"),
  "\\.Rd$",
  full.names = TRUE
))) {
  topic <- sub("\\.Rd$", "", basename(r))
  name <- paste0("rd_", topic)
  o <- file.path(work, paste0(name, ".R"))
  tools::Rd2ex(
    r,
    o,
    commentDontrun = !topic %in% rd_run_dontrun,
    commentDonttest = FALSE
  )
  if (file.exists(o)) {
    if (!topic %in% rd_run_dontrun && any(grepl("dontrun", readLines(r)))) {
      cat("Rd \\dontrun{} not run: ", topic, "\n", sep = "")
    }
    add_source(name, o, NULL)
  }
}
gallery_copy <- NULL
if (!skip_gallery) {
  gallery_copy <- file.path(tempfile("corpus-gallery"), "gallery")
  dir.create(dirname(gallery_copy))
  if (
    !file.copy(gallery, dirname(gallery_copy), recursive = TRUE) ||
      !dir.exists(gallery_copy)
  ) {
    cat("could not copy ", gallery, " to a temporary directory\n", sep = "")
    quit(status = 2)
  }
  gallery_copy <- normalizePath(gallery_copy)
  for (q in list.files(gallery, "\\.qmd$", full.names = TRUE)) {
    name <- paste0("gal_", sub("\\.qmd$", "", basename(q)))
    o <- file.path(work, paste0(name, ".R"))
    add_source(name, o, gallery_copy, purl_chunks(q, o))
  }
} else {
  cat("--gallery none: the vellumgallery pages are not rendered\n")
}
if (!is.null(only)) {
  sources <- sources[grepl(only, names(sources))]
}

`%||%` <- function(x, y) if (is.null(x)) y else x

# A scene: a vellumplot object that as_vellum_scene() draws, or an
# animation. Other vellumplot objects (a selection, a spec diagnosis) are
# not scenes, and printing one prints it.
is_vp <- function(v) {
  if (!any(grepl("^vellumplot", class(v)))) {
    return(FALSE)
  }
  is_anim(v) ||
    !is.null(tryCatch(
      S7::method(vellum::as_vellum_scene, object = v),
      error = function(e) NULL
    ))
}
# A plot without layers, assigned to add layers to later
# (`gp <- vgraph(g)`), is not a scene of its own.
is_base <- function(v) inherits(v, "vellumplot::PlotSpec") && !length(v@layers)
is_anim <- function(v) inherits(v, "vellumplot::vellum_animation")
clean <- function(x) {
  x <- cli::ansi_strip(x)
  # the gallery pages run in a temporary copy; report the checkout's paths
  if (!is.null(gallery_copy)) {
    x <- gsub(gallery_copy, gallery, x, fixed = TRUE)
  }
  # temporary paths differ between runs, checkouts between machines
  x <- gsub("[^ '\"]*Rtmp[A-Za-z0-9]+[^ '\"]*", "<tmp>", x)
  x <- gsub(src, "<src>", x, fixed = TRUE)
  gsub(dirname(gallery), "<gallery>", x, fixed = TRUE)
}

# Render one scene (a plot, composition, table or animation) to
# `<scene>.svg` + `<scene>.tree`.
snap_one <- function(obj, scene) {
  warns <- character()
  msgs <- character()
  scenes <- list()
  svgs <- withCallingHandlers(
    tryCatch(
      if (is_anim(obj)) {
        # the frames' SVG; the first and last keyframe's scene model
        ks <- obj@scenes
        scenes <- list(ks[[1]], ks[[length(ks)]])
        fr <- list(f1 = 1L, fN = NULL)
        lapply(fr, function(k) {
          f <- tempfile(fileext = ".svg")
          on.exit(unlink(f))
          vellumplot::anim_frame(f, obj, frame = k)
          paste(readLines(f, warn = FALSE), collapse = "\n")
        })
      } else {
        # as plot_svg(obj), keeping the scene
        sc <- vellum::as_vellum_scene(obj)
        scenes <- list(sc)
        list(vellum::vl_scene_svg(sc))
      },
      error = function(e) structure(conditionMessage(e), class = "corpus_error")
    ),
    warning = function(w) {
      warns[[length(warns) + 1L]] <<- conditionMessage(w)
      invokeRestart("muffleWarning")
    },
    # messages and informs too (the per-panel legends collected), so
    # a render that changes them shows in the diff
    message = function(m) {
      msgs[[length(msgs) + 1L]] <<- sub("\n$", "", conditionMessage(m))
      invokeRestart("muffleMessage")
    }
  )
  hdr <- c(
    if (length(warns)) paste("warning:", clean(unique(warns))),
    if (length(msgs)) paste("message:", clean(unique(msgs)))
  )
  if (inherits(svgs, "corpus_error")) {
    msg <- paste("RENDER ERROR:", clean(unclass(svgs)))
    writeLines(c(hdr, msg), file.path(out, paste0(scene, ".tree")))
    errors <<- c(errors, paste0(scene, ": ", msg))
    return(invisible())
  }
  for (j in seq_along(svgs)) {
    k <- names(svgs)[j] %||% ""
    nm <- if (nzchar(k)) paste0(scene, "-", k) else scene
    s <- svgs[[j]]
    model <- tryCatch(
      lm_model_structure(scenes[[j]]),
      error = function(e) paste("MODEL ERROR:", clean(conditionMessage(e)))
    )
    if (any(startsWith(model, "MODEL ERROR:"))) {
      errors <<- c(errors, paste0(nm, ": ", model[1]))
    }
    writeLines(
      lm_svg_normalise(s),
      file.path(out, paste0(nm, ".svg")),
      useBytes = TRUE
    )
    writeLines(
      c(hdr, lm_svg_structure(s), model),
      file.path(out, paste0(nm, ".tree"))
    )
  }
}

# The errors of the render: "<source>: <error>" for a source that stopped
# at top level, "<scene>: <error>" for a scene that failed to render.
errors <- character()
t_all <- Sys.time()
for (name in names(sources)) {
  t0 <- Sys.time()
  s <- sources[[name]]
  log <- character()
  exprs <- tryCatch(parse(s$file, keep.source = FALSE), error = function(e) {
    msg <- clean(conditionMessage(e))
    cat("PARSE ERROR in ", name, ": ", msg, "\n", sep = "")
    log <<- c(log, paste("PARSE ERROR", msg))
    NULL
  })
  k <- 0L
  seen <- list()
  # render each distinct plot once, however the source reaches it
  snap <- function(obj) {
    for (o in seen) {
      if (identical(o, obj)) {
        return(invisible())
      }
    }
    seen[[length(seen) + 1L]] <<- obj
    k <<- k + 1L
    snap_one(obj, sprintf("%s-%03d", name, k))
  }
  env <- new.env(parent = globalenv())
  # write nothing, but render what the document would have saved
  env$render_plot <- function(plot, path, ...) {
    snap(plot)
    # a document that reads its file back writes it to a temporary path,
    # and a gallery page's own directory is one (the pages run in a
    # temporary copy): write there, nowhere else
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
  # the gallery's card thumbnail: a PNG of a plot the page also prints
  env$thumb <- function(p, name, ...) {
    snap(p)
    invisible(NULL)
  }
  env$vg_anim <- function(a, name, ...) {
    snap(a)
    invisible(NULL)
  }
  env$vl_render_all <- function(...) invisible()
  env$anim_frame <- function(filename, animation, ...) {
    snap(animation)
    f <- tempfile(fileext = paste0(".", tools::file_ext(filename)))
    vellumplot::anim_frame(f, animation, ...)
  }
  env$vl_pdf_pages <- function(...) invisible()
  env$ggsave <- function(...) invisible()
  env$print <- function(x, ...) {
    if (is_vp(x)) {
      snap(x)
      invisible(x)
    } else {
      base::print(x, ...)
    }
  }
  wd <- s$wd
  if (is.null(wd)) {
    # examples run in a fresh directory, where they may write
    wd <- file.path(tempdir(), "corpus-wd", name)
    dir.create(wd, recursive = TRUE, showWarnings = FALSE)
  } else {
    env$dir.create <- function(...) invisible()
  }
  last <- list()
  set.seed(20261118)
  owd <- setwd(wd)
  knitr::knit_code$set(s$chunks)
  for (i in seq_along(exprs)) {
    e <- exprs[[i]]
    if (grepl("source\\(\"_helper", paste(deparse(e), collapse = ""))) {
      next
    }
    w <- character()
    # what a chunk prints goes to a sink, not the console (errors are
    # caught inside, so the sink always closes)
    sink(nullfile())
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
    sink()
    if (length(w)) {
      log <- c(log, sprintf("[%d] WARN %s", i, clean(w)))
    }
    if (!is.null(v) && v$visible && is_vp(v$value)) {
      snap(v$value)
    }
    # plots assigned in this expression (in a block or loop too)
    for (nm in ls(env)) {
      val <- get(nm, envir = env)
      if (is_vp(val) && !is_base(val) && !identical(val, last[[nm]])) {
        last[[nm]] <- val
        snap(val)
      }
    }
  }
  setwd(owd)
  knitr::knit_code$restore()
  writeLines(log, file.path(out, paste0(name, ".log")))
  stopped <- grep("^(PARSE ERROR|\\[[0-9]+\\] ERROR)", log, value = TRUE)
  errors <- c(errors, if (length(stopped)) paste0(name, ": ", stopped))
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
# A document that stops, or a scene that fails, would leave its scenes out
# of the comparison without a word: name them, and fail.
if (length(errors)) {
  cat("\n", length(errors), " errors in the render:\n", sep = "")
  cat(paste0("  ", errors), sep = "\n")
  quit(status = 1)
}
