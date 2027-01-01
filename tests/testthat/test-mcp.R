# MCP adapter: the pure dispatch core (`.mcp_dispatch`, a function of a request
# list) plus the stdio `mcp_serve()` loop. Most of this needs no process.

test_that(".mcp_tools advertises the three tools", {
  tools <- vellumplot:::.mcp_tools()
  expect_length(tools, 3L)
  expect_setequal(
    vapply(tools, function(t) t$name, character(1)),
    c("get_schema", "list_fields", "render_spec")
  )
})

test_that("initialize returns the protocol version and server info", {
  resp <- vellumplot:::.mcp_dispatch(
    list(jsonrpc = "2.0", id = 1, method = "initialize")
  )
  expect_equal(resp$id, 1)
  expect_identical(resp$result$protocolVersion, vellumplot:::.MCP_PROTOCOL)
  expect_identical(resp$result$serverInfo$name, "vellumplot")
})

test_that("initialize echoes a protocol version the server supports", {
  for (version in vellumplot:::.MCP_PROTOCOLS) {
    resp <- vellumplot:::.mcp_dispatch(list(
      id = 1,
      method = "initialize",
      params = list(protocolVersion = version)
    ))
    expect_identical(resp$result$protocolVersion, version)
  }
})

test_that("initialize offers the latest version for one it does not support", {
  for (version in list(
    "1999-01-01",
    "2025-03-26",
    42,
    c("2024-11-05", "2025-06-18")
  )) {
    resp <- vellumplot:::.mcp_dispatch(list(
      id = 1,
      method = "initialize",
      params = list(protocolVersion = version)
    ))
    expect_identical(resp$result$protocolVersion, vellumplot:::.MCP_PROTOCOL)
  }
  expect_identical(vellumplot:::.MCP_PROTOCOL, vellumplot:::.MCP_PROTOCOLS[[1]])
})

test_that("tools/list echoes the tool definitions", {
  resp <- vellumplot:::.mcp_dispatch(list(id = 2, method = "tools/list"))
  expect_length(resp$result$tools, 3L)
})

test_that("ping returns an empty result", {
  resp <- vellumplot:::.mcp_dispatch(list(id = 3, method = "ping"))
  expect_length(resp$result, 0L)
})

test_that("a notification (no id) gets no reply", {
  expect_null(
    vellumplot:::.mcp_dispatch(list(method = "notifications/initialized"))
  )
})

test_that("an unknown method returns -32601", {
  resp <- vellumplot:::.mcp_dispatch(list(id = 4, method = "no/such"))
  expect_equal(resp$error$code, -32601)
})

test_that("a malformed request (missing method) returns -32600, not a crash", {
  resp <- vellumplot:::.mcp_dispatch(list(jsonrpc = "2.0", id = 5))
  expect_equal(resp$error$code, -32600)
})

test_that("a non-list request is dropped rather than erroring", {
  expect_null(vellumplot:::.mcp_dispatch(42))
  expect_null(vellumplot:::.mcp_dispatch("garbage"))
})

test_that("get_schema returns the schema as text content", {
  skip_if_not_installed("jsonlite")
  resp <- vellumplot:::.mcp_dispatch(list(
    id = 6,
    method = "tools/call",
    params = list(name = "get_schema", arguments = list())
  ))
  res <- resp$result
  expect_false(isTRUE(res$isError))
  expect_identical(res$content[[1]]$type, "text")
  expect_true(nzchar(res$content[[1]]$text))
})

test_that("list_fields without a data_path returns a tool error", {
  resp <- vellumplot:::.mcp_dispatch(list(
    id = 7,
    method = "tools/call",
    params = list(name = "list_fields", arguments = list())
  ))
  expect_true(resp$result$isError)
})

test_that("an unknown tool name returns a tool error", {
  resp <- vellumplot:::.mcp_dispatch(list(
    id = 8,
    method = "tools/call",
    params = list(name = "nope", arguments = list())
  ))
  expect_true(resp$result$isError)
  expect_match(resp$result$content[[1]]$text, "Unknown tool")
})

test_that("render_spec validates and renders an inlined spec", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars[1:10, ]) |> mark_point(x = wt, y = mpg)
  json <- spec_to_json(p)
  out <- local_tempfile(fileext = ".png")
  resp <- vellumplot:::.mcp_dispatch(list(
    id = 9,
    method = "tools/call",
    params = list(
      name = "render_spec",
      arguments = list(spec = json, out_path = out)
    )
  ))
  res <- resp$result
  expect_false(isTRUE(res$isError))
  parsed <- jsonlite::fromJSON(res$content[[1]]$text)
  expect_true(parsed$ok)
  expect_true(file.exists(out))
})

test_that("render_spec compiles the plot once and writes the checked scene", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars[1:10, ]) |> mark_point(x = wt, y = mpg)
  json <- spec_to_json(p)
  out <- local_tempfile(fileext = ".svg")
  compiles <- 0L
  compile <- vellumplot:::.compile_plot
  local_mocked_bindings(
    .compile_plot = function(...) {
      compiles <<- compiles + 1L
      compile(...)
    }
  )
  resp <- vellumplot:::.mcp_dispatch(list(
    id = 9,
    method = "tools/call",
    params = list(
      name = "render_spec",
      arguments = list(spec = json, out_path = out)
    )
  ))
  expect_false(isTRUE(resp$result$isError))
  expect_identical(compiles, 1L)
  expect_true(file.exists(out))
  expect_identical(readLines(out), strsplit(plot_svg(p), "\n")[[1]])
})

test_that("render_spec surfaces a bad spec as a tool error, not a crash", {
  skip_if_not_installed("jsonlite")
  resp <- vellumplot:::.mcp_dispatch(list(
    id = 10,
    method = "tools/call",
    params = list(name = "render_spec", arguments = list(spec = "{ not json"))
  ))
  expect_true(resp$result$isError)
})

test_that("mcp_serve survives a malformed request and keeps serving", {
  skip_if_not_installed("jsonlite")
  lines <- c(
    '{"jsonrpc":"2.0","id":1,"method":"initialize"}',
    "this is not json at all",
    '{"jsonrpc":"2.0","id":2}', # a request with no method
    '{"jsonrpc":"2.0","id":3,"method":"ping"}'
  )
  input <- textConnection(lines)
  on.exit(try(close(input), silent = TRUE), add = TRUE)
  outcon <- textConnection("captured", open = "w", local = TRUE)
  on.exit(try(close(outcon), silent = TRUE), add = TRUE)

  expect_no_error(mcp_serve(input = input, output = outcon))
  close(outcon)

  # Four replies in order: initialize, a -32700 for the non-JSON line, the
  # -32600 for the missing-method line, and ping; nothing kills the loop.
  resps <- lapply(captured, function(l) jsonlite::fromJSON(l))
  expect_length(resps, 4L)
  expect_equal(resps[[1]]$id, 1)
  expect_null(resps[[2]]$id)
  expect_equal(resps[[2]]$error$code, -32700)
  expect_equal(resps[[3]]$id, 2)
  expect_equal(resps[[3]]$error$code, -32600)
  expect_equal(resps[[4]]$id, 3)
})

test_that("mcp_serve() answers an unparsable line with a parse error and a null id", {
  skip_if_not_installed("jsonlite")
  input <- textConnection(c(
    "{bad json",
    '{"jsonrpc":"2.0","id":1,"method":"ping"}'
  ))
  on.exit(try(close(input), silent = TRUE), add = TRUE)
  outcon <- textConnection("captured", open = "w", local = TRUE)
  on.exit(try(close(outcon), silent = TRUE), add = TRUE)
  mcp_serve(input = input, output = outcon)
  close(outcon)
  expect_length(captured, 2L)
  expect_match(captured[[1]], '"id":null', fixed = TRUE)
  first <- jsonlite::fromJSON(captured[[1]])
  expect_identical(first$jsonrpc, "2.0")
  expect_equal(first$error$code, -32700)
  expect_identical(first$error$message, "Parse error")
  expect_equal(jsonlite::fromJSON(captured[[2]])$id, 1)
})

test_that("mcp_serve() answers valid JSON that is not an object with -32600", {
  skip_if_not_installed("jsonlite")
  input <- textConnection(c("[1,2]", "[]", '"text"', "42", "null"))
  on.exit(try(close(input), silent = TRUE), add = TRUE)
  outcon <- textConnection("captured", open = "w", local = TRUE)
  on.exit(try(close(outcon), silent = TRUE), add = TRUE)
  mcp_serve(input = input, output = outcon)
  close(outcon)
  expect_length(captured, 5L)
  for (line in captured) {
    expect_match(line, '"id":null', fixed = TRUE)
    expect_equal(jsonlite::fromJSON(line)$error$code, -32600)
  }
})

test_that("mcp_serve() handles more than one request per stream (unopened connection)", {
  # An unopened connection is opened once, not reopened by each readLines()
  # (the loop would see EOF after line 1 and end the client after `initialize`).
  reqs <- c(
    '{"jsonrpc":"2.0","id":1,"method":"initialize"}',
    '{"jsonrpc":"2.0","id":2,"method":"ping"}',
    '{"jsonrpc":"2.0","id":3,"method":"tools/list"}'
  )
  inf <- withr::local_tempfile()
  writeLines(reqs, inf)
  outf <- withr::local_tempfile()
  out <- file(outf, open = "w+")
  on.exit(close(out), add = TRUE)
  # pass an UNOPENED file connection as input -> exercises the open-once path
  mcp_serve(input = file(inf), output = out)
  responses <- readLines(outf)
  ids <- vapply(responses, function(l) jsonlite::fromJSON(l)$id, numeric(1))
  expect_setequal(ids, c(1, 2, 3))
})

test_that("an MCP tools/call with no tool name returns a clean error", {
  res <- vellumplot:::.mcp_call_tool(NULL, list())
  expect_true(isTRUE(res$isError))
})

# A tools/call request for `tool`, dispatched in a server session `ctx`
# (by default one writing to `out_dir` and reading from `data_dir`).
mcp_tool_call <- function(
  tool,
  arguments,
  out_dir = tempdir(),
  data_dir = tempdir(),
  ctx = vellumplot:::.mcp_context(out_dir, data_dir)
) {
  vellumplot:::.mcp_dispatch(
    list(
      id = 20,
      method = "tools/call",
      params = list(name = tool, arguments = arguments)
    ),
    ctx = ctx
  )$result
}

render_spec_call <- function(arguments, ...) {
  mcp_tool_call("render_spec", arguments, ...)
}

test_that("render_spec refuses a spec whose expression would write a file", {
  skip_if_not_installed("jsonlite")
  target <- withr::local_tempfile(fileext = ".txt")
  spec <- as_spec(vplot(mtcars[1:5, ]) |> mark_point(x = wt, y = mpg))
  spec$layers[[1]]$encoding$x <- list(
    expr = sprintf('{writeLines("pwned", "%s"); wt}', target)
  )
  json <- jsonlite::toJSON(spec, auto_unbox = TRUE, null = "null", digits = NA)
  res <- render_spec_call(list(spec = json))
  expect_true(res$isError)
  expect_false(file.exists(target))
  parsed <- jsonlite::fromJSON(res$content[[1]]$text, simplifyVector = FALSE)
  expect_false(parsed$ok)
  d <- parsed$diagnostics[[1]]
  expect_equal(d$field, "layers[[1]]$encoding$x")
  expect_match(d$hint, "vellumplot_unsafe_spec", fixed = TRUE)
  expect_match(d$message, "writeLines|\\{", perl = TRUE)
})

test_that("render_spec writes a relative out_path inside the output directory", {
  skip_if_not_installed("jsonlite")
  dir <- withr::local_tempdir()
  json <- spec_to_json(vplot(mtcars[1:5, ]) |> mark_point(x = wt, y = mpg))
  res <- render_spec_call(list(spec = json, out_path = "plot.svg"), dir)
  expect_false(isTRUE(res$isError))
  expect_true(file.exists(file.path(dir, "plot.svg")))
  # with no out_path, a new PNG in the output directory
  res <- render_spec_call(list(spec = json), dir)
  path <- jsonlite::fromJSON(res$content[[1]]$text)$path
  expect_equal(
    normalizePath(dirname(path)),
    normalizePath(dir)
  )
  expect_true(file.exists(path))
})

test_that("render_spec refuses an out_path outside the output directory", {
  skip_if_not_installed("jsonlite")
  root <- withr::local_tempdir()
  dir <- file.path(root, "out")
  dir.create(dir)
  json <- spec_to_json(vplot(mtcars[1:5, ]) |> mark_point(x = wt, y = mpg))
  outside <- file.path(root, "escaped.png")
  for (p in list(outside, "../escaped.png", "sub/../../escaped.png")) {
    res <- render_spec_call(list(spec = json, out_path = p), dir)
    expect_true(res$isError, info = p)
    expect_match(res$content[[1]]$text, "output directory", info = p)
  }
  expect_false(file.exists(outside))
})

test_that("render_spec refuses to write through a symbolic link out of the output directory", {
  skip_on_os("windows")
  skip_if_not_installed("jsonlite")
  root <- withr::local_tempdir()
  dir <- file.path(root, "out")
  dir.create(dir)
  dir.create(file.path(root, "elsewhere"))
  file.symlink(file.path(root, "elsewhere"), file.path(dir, "link"))
  json <- spec_to_json(vplot(mtcars[1:5, ]) |> mark_point(x = wt, y = mpg))
  res <- render_spec_call(list(spec = json, out_path = "link/escaped.png"), dir)
  expect_true(res$isError)
  expect_false(file.exists(file.path(root, "elsewhere", "escaped.png")))
  file.symlink(file.path(root, "target.png"), file.path(dir, "file.png"))
  res <- render_spec_call(list(spec = json, out_path = "file.png"), dir)
  expect_true(res$isError)
  expect_false(file.exists(file.path(root, "target.png")))
})

test_that("mcp_serve() needs an existing output directory", {
  expect_error(
    mcp_serve(input = textConnection(character()), out_dir = tempfile()),
    "existing directory"
  )
  expect_error(
    mcp_serve(input = textConnection(character()), data_dir = tempfile()),
    "existing directory"
  )
})

test_that("render_spec takes the spec as JSON text, not as a file path", {
  skip_if_not_installed("jsonlite")
  dir <- withr::local_tempdir()
  secret <- file.path(dir, "notes.txt")
  writeLines("SECRET-LINE-123", secret)
  res <- render_spec_call(list(spec = secret), dir, dir)
  expect_true(res$isError)
  expect_match(res$content[[1]]$text, "JSON object")
  expect_no_match(res$content[[1]]$text, "SECRET-LINE-123")
})

test_that("render_spec writes only the file types it supports", {
  skip_if_not_installed("jsonlite")
  dir <- withr::local_tempdir()
  json <- spec_to_json(vplot(mtcars[1:5, ]) |> mark_point(x = wt, y = mpg))
  for (p in c("a.R", ".Rprofile", "plot")) {
    res <- render_spec_call(list(spec = json, out_path = p), dir)
    expect_true(res$isError, info = p)
    expect_false(file.exists(file.path(dir, p)), info = p)
  }
})

test_that("render_spec overwrites only files its own session wrote", {
  skip_if_not_installed("jsonlite")
  dir <- withr::local_tempdir()
  writeLines("keep", file.path(dir, "existing.png"))
  json <- spec_to_json(vplot(mtcars[1:5, ]) |> mark_point(x = wt, y = mpg))
  ctx <- vellumplot:::.mcp_context(dir, dir)
  res <- render_spec_call(
    list(spec = json, out_path = "existing.png"),
    ctx = ctx
  )
  expect_true(res$isError)
  expect_identical(readLines(file.path(dir, "existing.png")), "keep")
  # a file it wrote itself can be drawn again
  res <- render_spec_call(list(spec = json, out_path = "mine.svg"), ctx = ctx)
  expect_false(isTRUE(res$isError))
  res <- render_spec_call(list(spec = json, out_path = "mine.svg"), ctx = ctx)
  expect_false(isTRUE(res$isError))
  # another session cannot
  res <- render_spec_call(list(spec = json, out_path = "mine.svg"), dir, dir)
  expect_true(res$isError)
})

test_that("the tools read data only from .csv files inside the data directory", {
  skip_if_not_installed("jsonlite")
  root <- withr::local_tempdir()
  data_dir <- file.path(root, "data")
  dir.create(data_dir)
  utils::write.csv(
    mtcars[1:5, 1:3],
    file.path(data_dir, "cars.csv"),
    row.names = FALSE
  )
  utils::write.csv(
    mtcars[1:5, 1:3],
    file.path(root, "outside.csv"),
    row.names = FALSE
  )
  writeLines("SECRET=1", file.path(data_dir, ".Renviron"))
  res <- mcp_tool_call(
    "list_fields",
    list(data_path = "cars.csv"),
    data_dir = data_dir
  )
  expect_false(isTRUE(res$isError))
  expect_match(res$content[[1]]$text, "mpg")
  bad <- list(
    file.path(root, "outside.csv"),
    "../outside.csv",
    ".Renviron",
    "missing.csv"
  )
  for (p in bad) {
    res <- mcp_tool_call(
      "list_fields",
      list(data_path = p),
      data_dir = data_dir
    )
    expect_true(res$isError, info = p)
    expect_match(res$content[[1]]$text, "data directory", info = p)
    expect_no_match(res$content[[1]]$text, "SECRET", info = p)
  }
  json <- spec_to_json(vplot(mtcars[1:5, ]) |> mark_point(x = wt, y = mpg))
  res <- render_spec_call(
    list(spec = json, data_path = "../outside.csv"),
    data_dir = data_dir
  )
  expect_true(res$isError)
})

test_that("the tools refuse a symbolic link out of the data directory", {
  skip_on_os("windows")
  skip_if_not_installed("jsonlite")
  root <- withr::local_tempdir()
  data_dir <- file.path(root, "data")
  dir.create(data_dir)
  utils::write.csv(
    mtcars[1:5, 1:3],
    file.path(root, "outside.csv"),
    row.names = FALSE
  )
  file.symlink(file.path(root, "outside.csv"), file.path(data_dir, "link.csv"))
  res <- mcp_tool_call(
    "list_fields",
    list(data_path = "link.csv"),
    data_dir = data_dir
  )
  expect_true(res$isError)
})

test_that("mcp_serve() refuses an oversized request line and keeps serving", {
  skip_if_not_installed("jsonlite")
  local_mocked_bindings(.MCP_MAX_REQUEST = 200)
  big <- sprintf(
    '{"jsonrpc":"2.0","id":1,"method":"ping","pad":"%s"}',
    strrep("x", 300)
  )
  input <- textConnection(c(big, '{"jsonrpc":"2.0","id":2,"method":"ping"}'))
  on.exit(try(close(input), silent = TRUE), add = TRUE)
  outcon <- textConnection("captured", open = "w", local = TRUE)
  on.exit(try(close(outcon), silent = TRUE), add = TRUE)
  mcp_serve(input = input, output = outcon)
  close(outcon)
  resps <- lapply(captured, jsonlite::fromJSON)
  expect_length(resps, 2L)
  expect_equal(resps[[1]]$error$code, -32600)
  expect_equal(resps[[2]]$id, 2)
})

test_that("mcp_serve() echoes a fractional request id exactly", {
  skip_if_not_installed("jsonlite")
  input <- textConnection('{"jsonrpc":"2.0","id":1.123456789,"method":"ping"}')
  on.exit(try(close(input), silent = TRUE), add = TRUE)
  outcon <- textConnection("captured", open = "w", local = TRUE)
  on.exit(try(close(outcon), silent = TRUE), add = TRUE)
  mcp_serve(input = input, output = outcon)
  close(outcon)
  expect_match(captured[[1]], '"id":1.123456789', fixed = TRUE)
})
