#' @include spec-fields.R
NULL

# ---------------------------------------------------------------------------
# MCP adapter.
#
# A thin, pure-R Model Context Protocol server so an agent (Claude Code, an SDK
# client, ...) can generate *validated* vellumplot specs. It speaks newline-
# delimited JSON-RPC 2.0 over stdio and holds NO logic of its own: the three
# tools delegate to spec_fields() / spec_schema() / spec_diagnose() + render.
#
# The dispatch core (`.mcp_dispatch`) is a pure function of a request list, so it
# is unit-testable without spawning a process; `mcp_serve()` is the stdio loop.
# Run it via:  Rscript -e 'vellumplot::mcp_serve()'  (see inst/mcp/server.R).
# ---------------------------------------------------------------------------

.MCP_PROTOCOL <- "2024-11-05"

# The three tool definitions advertised to the client.
.mcp_tools <- function() {
  list(
    list(
      name = "get_schema",
      description = "Return the JSON Schema for a vellumplot spec. Generate specs that validate against it, then render with render_spec.",
      inputSchema = list(
        type = "object",
        properties = structure(list(), names = character(0))
      )
    ),
    list(
      name = "list_fields",
      description = "List the columns of a CSV dataset with inferred encoding types (quantitative/nominal/ordinal/temporal) and examples. Call this first to ground a spec in the real field names.",
      inputSchema = list(
        type = "object",
        properties = list(
          data_path = list(type = "string", description = "Path to a CSV file.")
        ),
        required = list("data_path")
      )
    ),
    list(
      name = "render_spec",
      description = "Validate a vellumplot spec against the data and render it. Returns the output file path on success, or structured diagnostics (unknown field, compile error) to repair and retry.",
      inputSchema = list(
        type = "object",
        properties = list(
          spec = list(
            type = "string",
            description = "The vellumplot spec as a JSON string."
          ),
          data_path = list(
            type = "string",
            description = "Path to a CSV file (if the spec does not inline data)."
          ),
          out_path = list(
            type = "string",
            description = paste(
              "Output file name or path inside the server's output directory;",
              "a relative path is resolved against that directory, and a path",
              "outside it is refused. The extension picks png/svg/pdf.",
              "Defaults to a new PNG in the output directory."
            )
          )
        ),
        required = list("spec")
      )
    )
  )
}

.mcp_text <- function(text, is_error = FALSE) {
  list(content = list(list(type = "text", text = text)), isError = is_error)
}

# Read a CSV data path argument, or NULL. Errors surface as a tool error result.
.mcp_read_data <- function(args) {
  path <- args$data_path
  if (is.null(path)) {
    return(NULL)
  }
  utils::read.csv(path, stringsAsFactors = FALSE, check.names = TRUE)
}

# The file `render_spec` writes: `path` resolved inside `out_dir`, or a new
# PNG there when `path` is NULL. An agent's request may have been written by
# injected text, so the server never writes outside the directory it was
# given: a relative path is taken against `out_dir` (not the working
# directory), and the resolved folder, after `..` and symbolic links, must be
# `out_dir` or a folder under it. An existing symbolic link as the file
# itself is refused too, as writing through it could land anywhere.
.mcp_out_path <- function(path, out_dir) {
  root <- normalizePath(out_dir, winslash = "/", mustWork = TRUE)
  if (is.null(path)) {
    return(tempfile("vellumplot-", tmpdir = root, fileext = ".png"))
  }
  if (
    !is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)
  ) {
    stop("'out_path' must be a file path.", call. = FALSE)
  }
  absolute <- grepl("^(/|~|[A-Za-z]:[/\\\\]|[/\\\\]{2})", path)
  full <- if (absolute) path.expand(path) else file.path(root, path)
  base <- basename(full)
  parent <- tryCatch(
    normalizePath(dirname(full), winslash = "/", mustWork = TRUE),
    error = function(e) NA_character_
  )
  inside <- !is.na(parent) &&
    (identical(parent, root) || startsWith(parent, paste0(root, "/")))
  if (!inside || base %in% c("", ".", "..")) {
    stop(
      "'out_path' must name a file inside the output directory ",
      root,
      " (an existing folder there, no '..' escapes).",
      call. = FALSE
    )
  }
  out <- file.path(parent, base)
  link <- Sys.readlink(out)
  if (!is.na(link) && nzchar(link)) {
    stop("'out_path' must not be a symbolic link.", call. = FALSE)
  }
  out
}

# Execute one tool call; returns an MCP tool-result list. `out_dir` is the
# only directory `render_spec` writes to.
.mcp_call_tool <- function(name, args, out_dir = tempdir()) {
  # A `tools/call` without a `params.name` would make `switch(name, ...)` throw
  # an internal "EXPR must be a length 1 vector" error; return a clean tool error.
  if (!is.character(name) || length(name) != 1L) {
    return(.mcp_text("Missing tool 'name'.", is_error = TRUE))
  }
  tryCatch(
    switch(
      name,
      get_schema = .mcp_text(spec_schema(as = "string")),
      list_fields = {
        data <- .mcp_read_data(args)
        if (is.null(data)) {
          return(.mcp_text(
            "Provide 'data_path' (a CSV file).",
            is_error = TRUE
          ))
        }
        .mcp_text(jsonlite::toJSON(
          spec_fields(data),
          dataframe = "rows",
          auto_unbox = TRUE,
          pretty = TRUE
        ))
      },
      render_spec = {
        data <- .mcp_read_data(args)
        # The spec comes from an agent, so it is always read as untrusted.
        diag <- spec_diagnose(args$spec, data = data, trusted = FALSE)
        if (!diag$ok) {
          return(.mcp_text(
            jsonlite::toJSON(
              list(ok = FALSE, diagnostics = diag$diagnostics),
              auto_unbox = TRUE,
              pretty = TRUE,
              null = "null"
            ),
            is_error = TRUE
          ))
        }
        out <- .mcp_out_path(args$out_path, out_dir)
        render_plot(diag$plot, out)
        .mcp_text(jsonlite::toJSON(
          list(ok = TRUE, path = out),
          auto_unbox = TRUE,
          pretty = TRUE
        ))
      },
      .mcp_text(paste0("Unknown tool: ", name), is_error = TRUE)
    ),
    error = function(e) .mcp_text(conditionMessage(e), is_error = TRUE)
  )
}

# Dispatch one JSON-RPC request list -> a response list, or NULL for a
# notification (no `id`, no reply). Pure function: no I/O.
.mcp_dispatch <- function(req, out_dir = tempdir()) {
  if (!is.list(req)) {
    return(NULL) # not a JSON object -- no id to reply to; drop it
  }
  id <- req$id
  method <- req$method
  reply <- function(result) list(jsonrpc = "2.0", id = id, result = result)
  err <- function(code, message) {
    list(jsonrpc = "2.0", id = id, error = list(code = code, message = message))
  }
  if (is.null(id)) {
    return(NULL) # a notification (e.g. notifications/initialized)
  }
  # A malformed request (no/blank/non-scalar `method`) must return a JSON-RPC
  # error, not throw -- `switch(NULL, ...)` would error and, unguarded, take the
  # whole `mcp_serve()` loop down with it.
  if (
    !is.character(method) ||
      length(method) != 1L ||
      is.na(method) ||
      !nzchar(method)
  ) {
    return(err(-32600, "Invalid Request: missing or malformed 'method'."))
  }
  switch(
    method,
    initialize = reply(list(
      protocolVersion = .MCP_PROTOCOL,
      capabilities = list(tools = structure(list(), names = character(0))),
      serverInfo = list(
        name = "vellumplot",
        version = as.character(utils::packageVersion("vellumplot"))
      )
    )),
    "tools/list" = reply(list(tools = .mcp_tools())),
    "tools/call" = reply(.mcp_call_tool(
      req$params$name,
      req$params$arguments %||% list(),
      out_dir = out_dir
    )),
    "ping" = reply(structure(list(), names = character(0))),
    err(-32601, paste0("Method not found: ", method))
  )
}

#' Run the vellumplot MCP server
#'
#' Starts a Model Context Protocol server on stdio so an agent can generate
#' validated vellumplot specs. It exposes three tools — `get_schema`,
#' `list_fields`, and `render_spec` — that delegate to [spec_schema()],
#' [spec_fields()], and [spec_diagnose()] + [render_plot()]. A `render_spec`
#' failure returns structured diagnostics (unknown field, compile error) so the
#' agent can repair and retry, rather than a traceback.
#'
#' The server is pure R (newline-delimited JSON-RPC 2.0 over stdio) and needs no
#' Node or SDK. Point an MCP client at it with:
#' `Rscript -e 'vellumplot::mcp_serve()'`, or the bundled launcher
#' `system.file("mcp/server.R", package = "vellumplot")`.
#'
#' @section Security:
#' The client is an LLM agent, and an agent can be steered by text it read
#' (prompt injection), so the server treats every request as untrusted:
#'
#' * `render_spec` reads the spec with [spec_from_json()]'s untrusted default
#'   and never with `trusted = TRUE`. Each channel expression, facet variable,
#'   formula and function name in the spec is checked against an allowlist
#'   (data columns, constants, operators and a fixed set of pure functions;
#'   see Security in [from_spec()]) before anything is evaluated. A spec that
#'   would run other code, such as `system()`, `writeLines()` or `{`, comes
#'   back as an error diagnostic and nothing of it runs.
#' * `render_spec` writes only inside `out_dir`. A relative `out_path` is
#'   resolved against `out_dir`, not the working directory; an absolute path
#'   outside it, a `..` escape, a folder that does not exist, and a symbolic
#'   link (as the file, or a folder pointing outside) are refused.
#'
#' `data_path` is read as given: the tools read any CSV file the server
#' process can read, and `list_fields` returns its column names and example
#' values to the agent.
#'
#' @param input,output Connections to read requests from / write responses to
#'   (defaults: standard input / output).
#' @param out_dir The directory `render_spec` writes its output files to, and
#'   the only one it writes to. Defaults to the R session's temporary
#'   directory ([tempdir()]), which is private to the server process, is
#'   removed when it exits, and holds none of the user's files that a
#'   steered agent could overwrite. Pass a project folder (for example
#'   `out_dir = "figures"`) to keep the files; it must exist.
#' @return Invisibly `NULL`, when the input stream closes.
#' @seealso [spec_schema()], [spec_fields()], [vplot_from_spec()]
#' @export
mcp_serve <- function(input = "stdin", output = stdout(), out_dir = tempdir()) {
  .need_pkg("jsonlite", "mcp_serve()")
  if (
    !is.character(out_dir) ||
      length(out_dir) != 1L ||
      is.na(out_dir) ||
      !dir.exists(out_dir)
  ) {
    cli::cli_abort("{.arg out_dir} must be the path of an existing directory.")
  }
  out_dir <- normalizePath(out_dir, winslash = "/")
  con <- if (identical(input, "stdin")) file("stdin") else input
  # Open the connection ONCE and hold it across the loop. A connection left
  # unopened is opened-and-closed by each `readLines()`, which re-reads from the
  # top of the stream every pass -- so the server saw EOF after the first line and
  # a real MCP client died right after `initialize`. Close only a connection we
  # opened (an already-open one the caller passed is theirs to manage).
  if (inherits(con, "connection") && !isOpen(con)) {
    open(con, "r")
    on.exit(close(con), add = TRUE)
  }
  repeat {
    line <- readLines(con, n = 1L, warn = FALSE)
    if (!length(line)) {
      break # EOF
    }
    if (!nzchar(trimws(line))) {
      next
    }
    req <- tryCatch(
      jsonlite::fromJSON(line, simplifyVector = FALSE),
      error = function(e) NULL
    )
    if (is.null(req)) {
      next
    }
    # Never let one request kill the session: any unexpected dispatch error
    # becomes an internal-error reply (or is dropped when there is no id).
    resp <- tryCatch(
      .mcp_dispatch(req, out_dir = out_dir),
      error = function(e) {
        rid <- tryCatch(req$id, error = function(e2) NULL)
        if (is.null(rid)) {
          return(NULL)
        }
        list(
          jsonrpc = "2.0",
          id = rid,
          error = list(code = -32603, message = conditionMessage(e))
        )
      }
    )
    if (!is.null(resp)) {
      writeLines(
        jsonlite::toJSON(resp, auto_unbox = TRUE, null = "null"),
        output
      )
      flush(output)
    }
  }
  invisible(NULL)
}
