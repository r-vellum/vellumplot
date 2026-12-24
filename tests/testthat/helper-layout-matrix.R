# Layout safety net: helpers for test-layout-matrix.R and for
# tools/layout-corpus.R, which sources this file from the repository checkout.
#
# Read-outs of a rendered scene:
#
# * `lm_svg_structure()`, from the SVG string: the tree of named viewports
#   (`data-vellum-panel` groups, with their nesting) and the grob ids
#   (`data-vellum-id`) each one holds directly; the pannable panels
#   (`data-vellum-pan`); the text of every viewport except tick labels
#   (titles, subtitle, caption, tags, legends, strips, axis titles); and the
#   prefixes of the element keys (`data-key`) the widget matches on.
# * `lm_model_structure()`, from `vellum::vl_scene_model()`: what the widget
#   reads besides the SVG. Per panel its name, composition cell, and per
#   axis the scale type, transform, aesthetic, levels, data range and grid
#   flags; per key prefix how many elements carry each meta column
#   (tooltip, legend_for, ...).
#
#   Neither read-out has a pixel position, a tick break or a tick label in
#   it, because those follow from text measurements, which depend on the
#   system fonts. (Which rows an overrun drops depends on them too; the test
#   keeps those cases per system.)
# * `lm_svg_hash()`: an md5 of the whole SVG (every coordinate, every glyph),
#   after replacing the per-render random id prefix. This one is
#   font-dependent and only compared on macOS (see the test file).
#
# The functions below use only base R, vellum (an Import) and xml2 (a
# Suggest: `lm_svg_structure()` skips without it), never vellumplot
# internals, so the corpus script can run them against any installed
# vellumplot.

# Replace the random per-render prefix of SVG ids ("vl75427f1d-c0") so the
# same scene always gives the same bytes.
lm_svg_normalise <- function(svg) {
  gsub("vl[0-9a-f]{8}-", "vl-", svg)
}

lm_svg_hash <- function(svg) {
  f <- tempfile(fileext = ".svg")
  on.exit(unlink(f))
  writeLines(lm_svg_normalise(svg), f, useBytes = TRUE)
  unname(tools::md5sum(f))
}

# Key prefix: a key is "<scope>:<row>" ("cell-1:p1-1:l1:7",
# "legend:color:4"); the prefix drops the last segment. A key without a colon
# (a single plot's `data_id`) has no scope and reports as "<bare>".
lm_key_prefix <- function(keys) {
  ifelse(grepl(":", keys, fixed = TRUE), sub(":[^:]*$", "", keys), "<bare>")
}

# Tick-label viewports ("axis-x-3", "cell-2-axis-y2-4"): their text is thinned
# and wrapped by measured width, so it stays out of the structure.
lm_tick_vp <- "(^|-)axis-[xy]2?-[0-9]+$"

# One line per named viewport, indented by nesting depth, with the grob ids
# it holds directly ("{layer-1-point-g1}"); the pannable panels; the text
# each viewport holds directly; then one line per key prefix with its element
# count. All tree walking is XPath, so a scene with a million elements still
# reads in seconds.
lm_svg_structure <- function(svg) {
  testthat::skip_if_not_installed("xml2")
  # drop the default namespace so plain XPath matches (xml_ns_strip() walks
  # every node in R and takes minutes on a million-element scene)
  svg <- sub(' xmlns="http://www.w3.org/2000/svg"', "", svg, fixed = TRUE)
  doc <- xml2::read_xml(lm_svg_normalise(svg), options = "HUGE")
  panels <- xml2::xml_find_all(doc, "//*[@data-vellum-panel]")
  depth <- xml2::xml_find_num(panels, "count(ancestor::*[@data-vellum-panel])")
  nm <- xml2::xml_attr(panels, "data-vellum-panel")
  ppath <- xml2::xml_path(panels)
  # the nearest named viewport of each node, identified by its node path
  owner_of <- function(nodes) {
    xml2::xml_path(
      xml2::xml_find_first(nodes, "ancestor::*[@data-vellum-panel][1]")
    )
  }
  idn <- xml2::xml_find_all(doc, "//*[@data-vellum-id]")
  ids <- xml2::xml_attr(idn, "data-vellum-id")
  owner <- owner_of(idn)
  by_owner <- split(ids[!is.na(owner)], owner[!is.na(owner)])
  held <- vapply(
    ppath,
    function(pp) {
      u <- unique(by_owner[[pp]])
      if (length(u)) paste0(" {", paste(u, collapse = ", "), "}") else ""
    },
    character(1)
  )
  lines <- paste0(strrep("  ", depth), nm, held)
  pan <- xml2::xml_attr(
    xml2::xml_find_all(doc, "//*[@data-vellum-pan]"),
    "data-vellum-pan"
  )
  if (length(pan)) {
    lines <- c(lines, paste("pan:", paste(pan, collapse = ", ")))
  }
  # text, by the viewport holding it ("<root>" outside any)
  tn <- xml2::xml_find_all(doc, "//text[not(ancestor::text)]")
  if (length(tn)) {
    town <- owner_of(tn)
    tname <- ifelse(is.na(town), "<root>", nm[match(town, ppath)])
    txt <- trimws(gsub("\\s+", " ", xml2::xml_text(tn)))
    keep <- !grepl(lm_tick_vp, tname) & nzchar(txt)
    if (any(keep)) {
      grp <- split(txt[keep], factor(tname[keep], levels = unique(tname[keep])))
      lines <- c(
        lines,
        paste0(
          "text ",
          names(grp),
          ": ",
          vapply(grp, paste, "", collapse = " | ")
        )
      )
    }
  }
  keys <- xml2::xml_text(xml2::xml_find_all(doc, "//@data-key"))
  pre <- table(lm_key_prefix(keys))
  c(
    lines,
    if (length(pre)) paste0("key ", names(pre), " (", as.integer(pre), ")")
  )
}

# What the widget reads from `vellum::vl_scene_model()`, without pixels, breaks
# or labels: per panel its cell and axis scales; per key prefix the number of
# keyed elements carrying each meta column.
lm_model_structure <- function(scene) {
  m <- vellum::vl_scene_model(scene, meta = "columns")
  pan <- m$panels
  num <- function(x) if (is.null(x)) "NA" else format(signif(x, 6))
  out <- character()
  for (i in seq_len(nrow(pan))) {
    meta <- pan$meta[[i]]
    nm <- pan$name[[i]]
    if (pan$instance[[i]] > 1L) {
      nm <- paste0(nm, "#", pan$instance[[i]])
    }
    sc <- meta$scales
    out <- c(
      out,
      paste0(
        "model ",
        nm,
        if (!is.null(meta$cell)) paste0(" cell=", meta$cell),
        if (!is.null(sc$cartesian)) paste0(" cartesian=", sc$cartesian),
        if (is.null(meta)) " (no meta)"
      )
    )
    for (ax in setdiff(names(sc), "cartesian")) {
      a <- sc[[ax]]
      lv <- a$levels
      lvs <- if (length(lv)) {
        paste0(
          " levels=[",
          paste(utils::head(lv, 20), collapse = ", "),
          if (length(lv) > 20) paste0(", ... ", length(lv), " in all"),
          "]"
        )
      }
      grid <- a$grid
      out <- c(
        out,
        paste0(
          "  ",
          ax,
          ": ",
          a$type %||% "NA",
          " ",
          a$transform %||% "NA",
          " aes=",
          a$aesthetic %||% "NA",
          lvs,
          " data=[",
          num(a$data_lo),
          ", ",
          num(a$data_hi),
          "]",
          if (!is.null(grid)) {
            paste0(" grid=", isTRUE(grid$major), "/", isTRUE(grid$minor))
          }
        )
      )
    }
  }
  el <- m$elements
  keyed <- !is.na(el$key)
  if (any(keyed) && length(el$meta)) {
    meta <- el$meta
    pre <- lm_key_prefix(el$key[keyed])
    has <- vapply(
      names(meta),
      function(col) {
        x <- meta[[col]]
        ok <- if (is.list(x)) {
          lengths(x) > 0L & !vapply(x, function(v) all(is.na(v)), logical(1))
        } else {
          !is.na(x)
        }
        vapply(split(ok[keyed], pre), sum, integer(1))
      },
      integer(length(unique(pre)))
    )
    has <- matrix(
      has,
      ncol = length(meta),
      dimnames = list(sort(unique(pre)), names(meta))
    )
    for (r in rownames(has)) {
      cnt <- has[r, , drop = TRUE]
      names(cnt) <- colnames(has)
      cnt <- cnt[cnt > 0]
      if (length(cnt)) {
        out <- c(
          out,
          paste0("meta ", r, ": ", paste0(names(cnt), "=", cnt, collapse = " "))
        )
      }
    }
    # the condition tags, which a shared tag takes its plot's scope in
    # front of
    if (!is.null(meta$cond)) {
      tags <- sort(unique(unlist(meta$cond)))
      tags <- tags[!is.na(tags)]
      if (length(tags)) {
        out <- c(out, paste0("cond: ", paste(tags, collapse = ", ")))
      }
    }
  }
  out
}

`%||%` <- function(x, y) if (is.null(x)) y else x

# --- Pairwise (all-pairs) design ------------------------------------------
#
# `factors` is a named list of level vectors. `valid(case)` gets a named list
# (unassigned factors are NULL) and returns FALSE if the assigned levels
# break a constraint. A pair counts only if some full case holding it is
# valid. Greedy and deterministic: seed each new case with the
# first uncovered pair, then give every other factor the level that covers
# the most still-uncovered pairs (ties go to the earlier level). Every valid
# pair of levels ends up in at least one case.
lm_pairwise <- function(factors, valid = function(case) TRUE) {
  nf <- names(factors)
  # Can a partial case be completed to a full valid one? (Depth-first; the
  # constraints are few, so this ends quickly.)
  feasible <- function(case) {
    if (!valid(case)) {
      return(FALSE)
    }
    open <- nf[vapply(case[nf], is.null, logical(1))]
    if (!length(open)) {
      return(TRUE)
    }
    for (lv in factors[[open[1]]]) {
      case[[open[1]]] <- lv
      if (feasible(case)) {
        return(TRUE)
      }
    }
    FALSE
  }
  pair_id <- function(i, a, j, b) paste0(nf[i], "=", a, "|", nf[j], "=", b)
  todo <- character()
  for (i in seq_along(nf)[-length(nf)]) {
    for (j in (i + 1L):length(nf)) {
      for (a in factors[[i]]) {
        for (b in factors[[j]]) {
          cs <- stats::setNames(vector("list", length(nf)), nf)
          cs[[nf[i]]] <- a
          cs[[nf[j]]] <- b
          if (feasible(cs)) todo <- c(todo, pair_id(i, a, j, b))
        }
      }
    }
  }
  pairs_of <- function(case) {
    idx <- which(!vapply(case, is.null, logical(1)))
    out <- character()
    for (x in seq_along(idx)[-length(idx)]) {
      for (y in (x + 1L):length(idx)) {
        i <- idx[x]
        j <- idx[y]
        out <- c(out, pair_id(i, case[[i]], j, case[[j]]))
      }
    }
    out
  }
  cases <- list()
  while (length(todo)) {
    seed <- strsplit(strsplit(todo[[1]], "|", fixed = TRUE)[[1]], "=")
    case <- stats::setNames(vector("list", length(nf)), nf)
    for (s in seed) {
      case[[s[1]]] <- s[2]
    }
    for (f in nf) {
      if (!is.null(case[[f]])) {
        next
      }
      best <- NULL
      best_n <- -1L
      for (lv in factors[[f]]) {
        trial <- case
        trial[[f]] <- lv
        if (!feasible(trial)) {
          next
        }
        n <- sum(pairs_of(trial) %in% todo)
        if (n > best_n) {
          best <- lv
          best_n <- n
        }
      }
      if (is.null(best)) {
        stop("lm_pairwise(): no valid level for factor ", f)
      }
      case[[f]] <- best
    }
    todo <- setdiff(todo, pairs_of(case))
    cases[[length(cases) + 1L]] <- unlist(case)
  }
  as.data.frame(do.call(rbind, cases), stringsAsFactors = FALSE)
}
