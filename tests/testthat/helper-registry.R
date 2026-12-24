# The mark and stat registries hold the functions they were built with, built
# on first use. A test that mocks one of those functions resets the registries
# so they rebuild with the mock, and again when the test (or `env`) ends, so
# later tests get the real functions back. Call it before mocking, so its
# reset runs after the mock is gone.
local_fresh_registries <- function(env = parent.frame()) {
  reset <- function() {
    ns <- asNamespace("vellumplot")
    for (cache in c(".mark_registry_cache", ".stat_registry_cache")) {
      if (exists(cache, envir = ns, inherits = FALSE)) {
        rm(list = ls(get(cache, envir = ns)), envir = get(cache, envir = ns))
      }
    }
  }
  reset()
  withr::defer(reset(), envir = env)
  invisible()
}
