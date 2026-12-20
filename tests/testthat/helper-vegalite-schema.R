# A validator for the Vega-Lite 5.23.0 schema, as
# https://vega.github.io/schema/vega-lite/v5.json serves it, kept in
# fixtures/ so the tests run offline. It skips the calling test when
# jsonvalidate is not installed. The schema is large, so the validator
# compiles it once per session and hands the same one to every test.
vegalite_validator <- local({
  cached <- NULL
  function() {
    testthat::skip_if_not_installed("jsonvalidate")
    if (is.null(cached)) {
      schema <- withr::local_tempfile(fileext = ".json")
      writeLines(
        readLines(gzfile(testthat::test_path(
          "fixtures",
          "vega-lite-v5.json.gz"
        ))),
        schema
      )
      json_validator <- getExportedValue("jsonvalidate", "json_validator")
      cached <<- suppressWarnings(json_validator(schema, engine = "ajv"))
    }
    cached
  }
})
