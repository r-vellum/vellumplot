# Layout safety net (R-15): helpers for test-layout-matrix.R and for
# tools/layout-corpus.R, which sources this file from the repository checkout.
#
# Two read-outs of a rendered SVG string:
#
# * `lm_svg_structure()`: the tree of named viewports (`data-vellum-panel`
#   groups, with their nesting) and the grob ids (`data-vellum-id`) each one
#   holds directly, plus the prefixes of the element keys (`data-key`) the
#   widget matches on. Nothing in it depends on font metrics, so it is the
#   same on macOS and on the Linux CI runner.
# * `lm_svg_hash()`: an md5 of the whole SVG (every coordinate, every glyph),
#   after replacing the per-render random id prefix. Glyph advances and so
#   every position downstream of a text measurement depend on the system
#   fonts, so this hash is only compared on macOS (see the test file).
#
# The functions below use only base R and xml2 (an Import), never
# vellumplot internals, so the corpus script can run them against any
# installed vellumplot.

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

# One line per named viewport, indented by nesting depth, with the grob ids
# it holds directly ("{layer-1-point-g1}"); then one line per key prefix with
# its element count. All tree walking is XPath, so a scene with a million
# elements still reads in seconds.
lm_svg_structure <- function(svg) {
  # drop the default namespace so plain XPath matches (xml_ns_strip() walks
  # every node in R and takes minutes on a million-element scene)
  svg <- sub(' xmlns="http://www.w3.org/2000/svg"', "", svg, fixed = TRUE)
  doc <- xml2::read_xml(lm_svg_normalise(svg), options = "HUGE")
  panels <- xml2::xml_find_all(doc, "//*[@data-vellum-panel]")
  depth <- xml2::xml_find_num(panels, "count(ancestor::*[@data-vellum-panel])")
  nm <- xml2::xml_attr(panels, "data-vellum-panel")
  # each grob id's nearest named viewport, identified by its node path
  idn <- xml2::xml_find_all(doc, "//*[@data-vellum-id]")
  ids <- xml2::xml_attr(idn, "data-vellum-id")
  owner <- xml2::xml_path(
    xml2::xml_find_first(idn, "ancestor::*[@data-vellum-panel][1]")
  )
  by_owner <- split(ids[!is.na(owner)], owner[!is.na(owner)])
  held <- vapply(
    xml2::xml_path(panels),
    function(pp) {
      u <- unique(by_owner[[pp]])
      if (length(u)) paste0(" {", paste(u, collapse = ", "), "}") else ""
    },
    character(1)
  )
  lines <- paste0(strrep("  ", depth), nm, held)
  keys <- xml2::xml_text(xml2::xml_find_all(doc, "//@data-key"))
  pre <- table(lm_key_prefix(keys))
  c(
    lines,
    if (length(pre)) paste0("key ", names(pre), " (", as.integer(pre), ")")
  )
}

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
