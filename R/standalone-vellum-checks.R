# ---
# source: r-vellum/vellum
# files: R/render.R
# vellum: 0.23.0.9007 (7224bdbd)
# md5: 3678671935baccf70300389e9a47d185
# ---
#
# Argument validators vendored verbatim from vellum, so the vellum packages
# share one set of argument names, defaults and messages. Do not edit them
# here: change vellum, then run `Rscript tools/vendor-vellum-checks.R
# <vellum checkout>`, which rewrites this file and its md5 line.

# A JPEG quality: one whole number from 1 to 100. Every value outside that
# (a fraction, 0, 101, NA, a string, a vector) gets the same message.
.check_quality <- function(quality, call = parent.frame()) {
  ok <- is.numeric(quality) &&
    length(quality) == 1L &&
    is.finite(quality) &&
    quality >= 1 &&
    quality <= 100 &&
    quality == round(quality)
  if (!ok) {
    shown <- if (is.atomic(quality) && length(quality) == 1L) {
      "{.val {quality}}"
    } else {
      "{.obj_type_friendly {quality}}"
    }
    cli::cli_abort(
      paste0(
        "{.arg quality} must be a whole number from 1 to 100, not ",
        shown,
        "."
      ),
      call = call
    )
  }
  invisible(quality)
}
