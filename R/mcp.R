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

# The protocol versions the server speaks, latest first. `initialize` echoes
# the client's requested version when it is one of these and offers the latest
# otherwise, as the MCP lifecycle asks. 2025-03-26 is left out: it requires
# accepting JSON-RPC batches, which this server answers as invalid requests.
.MCP_PROTOCOLS <- c("2025-06-18", "2024-11-05")
.MCP_PROTOCOL <- .MCP_PROTOCOLS[[1L]]

# The protocol version to answer an `initialize` request with.
.mcp_protocol_version <- function(requested) {
  if (
    is.character(requested) &&
      length(requested) == 1L &&
      !is.na(requested) &&
      requested %in% .MCP_PROTOCOLS
  ) {
    return(requested)
  }
  .MCP_PROTOCOL
}

# A JSON-RPC error reply to a line that has no usable request id, as one line
# of JSON.
.mcp_error_line <- function(code, message) {
  jsonlite::toJSON(
    list(
      jsonrpc = "2.0",
      id = NULL,
      error = list(code = code, message = message)
    ),
    auto_unbox = TRUE,
    null = "null"
  )
}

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
          data_path = list(
            type = "string",
            description = "Path to a .csv file inside the server's data directory (relative paths are resolved against it)."
          )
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
            description = "The vellumplot spec itself, as a JSON object string (not a file path)."
          ),
          data_path = list(
            type = "string",
            description = "Path to a .csv file inside the server's data directory, if the spec does not inline data."
          ),
          out_path = list(
            type = "string",
            description = paste(
              "Output file name or path inside the server's output directory;",
              "a relative path is resolved against that directory, and a path",
              "outside it, or an existing file the server did not write, is",
              "refused. The extension picks png/svg/pdf/pptx.",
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

# Limits that keep one request from tying up the server: the seconds a tool
# call may run, the characters of one request line, and the rows of a CSV.
.MCP_TIME_LIMIT <- 30
.MCP_MAX_REQUEST <- 1e7
.MCP_MAX_ROWS <- 1e6

# The file types `render_spec` writes.
.MCP_OUT_TYPES <- c("png", "svg", "pdf", "pptx")

# The state of one server session: the directory it reads data from, the one
# it writes to (both normalised), and the files it has written.
.mcp_context <- function(out_dir = tempdir(), data_dir = getwd()) {
  ctx <- new.env(parent = emptyenv())
  ctx$out_dir <- normalizePath(out_dir, winslash = "/", mustWork = TRUE)
  ctx$data_dir <- normalizePath(data_dir, winslash = "/", mustWork = TRUE)
  ctx$written <- character()
  ctx
}

# Is `path` absolute (POSIX, home-relative, a drive or a UNC path)?
.is_absolute_path <- function(path) {
  grepl("^(/|~|[A-Za-z]:[/\\\\]|[/\\\\]{2})", path)
}

# Is the normalised `path` `root` itself or under it?
.path_inside <- function(path, root) {
  !is.na(path) && (identical(path, root) || startsWith(path, paste0(root, "/")))
}

# Read the CSV a `data_path` argument names, or NULL when there is none. The
# path is resolved against the data directory, and the file it reaches after
# `..` and symbolic links must be a `.csv` file inside that directory, so an
# agent cannot read other files the server process can read.
.mcp_read_data <- function(args, data_dir) {
  path <- args[["data_path"]]
  if (is.null(path)) {
    return(NULL)
  }
  if (
    !is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)
  ) {
    stop("'data_path' must be a file path.", call. = FALSE)
  }
  full <- if (.is_absolute_path(path)) {
    path.expand(path)
  } else {
    file.path(data_dir, path)
  }
  real <- tryCatch(
    normalizePath(full, winslash = "/", mustWork = TRUE),
    error = function(e) NA_character_
  )
  if (
    !.path_inside(real, data_dir) ||
      dir.exists(real) ||
      !grepl("\\.csv$", real, ignore.case = TRUE)
  ) {
    stop(
      "'data_path' must name an existing .csv file inside the data directory ",
      data_dir,
      ".",
      call. = FALSE
    )
  }
  data <- utils::read.csv(
    real,
    stringsAsFactors = FALSE,
    check.names = TRUE,
    nrows = .MCP_MAX_ROWS + 1
  )
  if (nrow(data) > .MCP_MAX_ROWS) {
    stop(
      "'data_path' has more than ",
      format(.MCP_MAX_ROWS, big.mark = ",", scientific = FALSE),
      " rows.",
      call. = FALSE
    )
  }
  data
}

# The file `render_spec` writes: `path` resolved inside the output directory,
# or a new PNG there when `path` is NULL. An agent's request may have been
# written by injected text, so the server never writes outside the directory
# it was given: a relative path is taken against it (not the working
# directory), and the resolved folder, after `..` and symbolic links, must be
# the output directory or a folder under it. The file must have one of the
# types the server writes, and must not exist yet unless this session wrote
# it, so a request cannot overwrite a file it did not make (a symbolic link
# included).
.mcp_out_path <- function(path, ctx) {
  root <- ctx$out_dir
  if (is.null(path)) {
    return(tempfile("vellumplot-", tmpdir = root, fileext = ".png"))
  }
  if (
    !is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)
  ) {
    stop("'out_path' must be a file path.", call. = FALSE)
  }
  full <- if (.is_absolute_path(path)) {
    path.expand(path)
  } else {
    file.path(root, path)
  }
  base <- basename(full)
  parent <- tryCatch(
    normalizePath(dirname(full), winslash = "/", mustWork = TRUE),
    error = function(e) NA_character_
  )
  if (!.path_inside(parent, root) || base %in% c("", ".", "..")) {
    stop(
      "'out_path' must name a file inside the output directory ",
      root,
      " (an existing folder there, no '..' escapes).",
      call. = FALSE
    )
  }
  ext <- if (grepl(".", base, fixed = TRUE)) {
    tolower(sub("^.*\\.", "", base))
  } else {
    ""
  }
  if (!ext %in% .MCP_OUT_TYPES) {
    stop(
      "'out_path' must end in ",
      paste0(".", .MCP_OUT_TYPES, collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  out <- file.path(parent, base)
  link <- Sys.readlink(out)
  if (!is.na(link) && nzchar(link)) {
    stop("'out_path' must not be a symbolic link.", call. = FALSE)
  }
  if (file.exists(out) && !out %in% ctx$written) {
    stop(
      "'out_path' names an existing file this server did not write; ",
      "choose a new file name.",
      call. = FALSE
    )
  }
  out
}

# The `spec` argument of `render_spec`: inline JSON text only. A string that
# is not a JSON object would be read as a file path, and its parse error would
# echo the file's contents back to the agent.
.mcp_spec_arg <- function(spec) {
  if (
    !is.character(spec) ||
      length(spec) != 1L ||
      is.na(spec) ||
      !startsWith(trimws(spec), "{")
  ) {
    stop(
      "'spec' must be the spec itself, as a JSON object string.",
      call. = FALSE
    )
  }
  spec
}

# Execute one tool call; returns an MCP tool-result list. `ctx` (from
# `.mcp_context()`) holds the directories the tools read from and write to.
.mcp_call_tool <- function(name, args, ctx = .mcp_context()) {
  # A `tools/call` without a `params.name` would make `switch(name, ...)` throw
  # an internal "EXPR must be a length 1 vector" error; return a clean tool error.
  if (!is.character(name) || length(name) != 1L) {
    return(.mcp_text("Missing tool 'name'.", is_error = TRUE))
  }
  # One call may not hold the server for longer than the time limit.
  setTimeLimit(elapsed = .MCP_TIME_LIMIT, transient = TRUE)
  on.exit(setTimeLimit(elapsed = Inf), add = TRUE)
  tryCatch(
    switch(
      name,
      get_schema = .mcp_text(spec_schema(as = "string")),
      list_fields = {
        data <- .mcp_read_data(args, ctx$data_dir)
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
        spec <- .mcp_spec_arg(args[["spec"]])
        data <- .mcp_read_data(args, ctx$data_dir)
        # One render scope over the check and the write, so a warning the
        # compile raises (a missing font) shows once for this call.
        vellum::vl_render_scope({
          # The spec comes from an agent, so it is always read as untrusted.
          diag <- .spec_diagnose(
            spec,
            data = data,
            trusted = FALSE,
            keep_scene = TRUE
          )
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
          out <- .mcp_out_path(args[["out_path"]], ctx)
          # The diagnosis compiled the plot to check it; writing that scene
          # spares a second compile. The server writes only formats that
          # render_plot() would hand to vl_render() unchanged.
          scene <- attr(diag, "scene")
          if (is.null(scene)) {
            render_plot(diag$plot, out)
          } else {
            vellum::vl_render(scene, out)
          }
        })
        ctx$written <- union(ctx$written, out)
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
.mcp_dispatch <- function(req, ctx = .mcp_context()) {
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
      protocolVersion = .mcp_protocol_version(req$params$protocolVersion),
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
      ctx = ctx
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
#'   formula, function name and option in the spec is checked against an
#'   allowlist, and keys a spec record does not have are refused (see
#'   Security in [from_spec()]), before anything is evaluated. A spec that
#'   would run other code, such as `system()`, `writeLines()` or `{`, comes
#'   back as an error diagnostic and nothing of it runs. The `spec` argument
#'   must be the JSON itself; a file path is refused.
#' * `render_spec` writes only inside `out_dir`. A relative `out_path` is
#'   resolved against `out_dir`, not the working directory. Refused: an
#'   absolute path outside it, a `..` escape, a folder that does not exist, a
#'   symbolic link (as the file, or a folder pointing outside), a file type
#'   other than `.png`, `.svg`, `.pdf` and `.pptx`, and an existing file this
#'   server did not write in this session.
#' * `list_fields` and `render_spec` read `data_path` only inside `data_dir`,
#'   in the same way, and only a `.csv` file of at most a million rows.
#' * A tool call that runs longer than 30 seconds is stopped, and a request
#'   line longer than ten million bytes is refused before it is parsed. The
#'   line is still read whole first, so this caps parsing, not memory. The
#'   time limit belongs to the server: [spec_from_json()] and the other
#'   readers called directly check and cap a spec the same way, but do not
#'   stop a slow one.
#'
#' These checks guard against a steered agent, not against another user of
#' the same machine: a file swapped for a link between the check and the
#' write, or a hard link to a file elsewhere that the server is allowed to
#' overwrite, can still redirect a write. Give the server directories that
#' only you can write to.
#'
#' @param input,output Connections to read requests from / write responses to
#'   (defaults: standard input / output).
#' @param out_dir The directory `render_spec` writes its output files to, and
#'   the only one it writes to. Defaults to the R session's temporary
#'   directory ([tempdir()]), which is private to the server process, is
#'   removed when it exits, and holds none of the user's files that a
#'   steered agent could overwrite. Pass a project folder (for example
#'   `out_dir = "figures"`) to keep the files; it must exist.
#' @param data_dir The directory the tools may read CSV files from (a
#'   `data_path` is resolved against it). Defaults to the working directory,
#'   where an agent working on a project finds its data; only `.csv` files
#'   inside it are read. It must exist.
#' @return Invisibly `NULL`, when the input stream closes.
#' @seealso [spec_schema()], [spec_fields()], [vplot_from_spec()]
#' @export
mcp_serve <- function(
  input = "stdin",
  output = stdout(),
  out_dir = tempdir(),
  data_dir = getwd()
) {
  .need_pkg("jsonlite", "mcp_serve()")
  for (arg in c("out_dir", "data_dir")) {
    dir <- get(arg)
    if (
      !is.character(dir) || length(dir) != 1L || is.na(dir) || !dir.exists(dir)
    ) {
      cli::cli_abort("{.arg {arg}} must be the path of an existing directory.")
    }
  }
  ctx <- .mcp_context(out_dir = out_dir, data_dir = data_dir)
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
    if (nchar(line, type = "bytes") > .MCP_MAX_REQUEST) {
      writeLines(.mcp_error_line(-32600, "Request too large."), output)
      flush(output)
      next
    }
    # JSON-RPC 2.0 answers a line that does not parse with -32700 and one that
    # parses to anything but an object with -32600, both with a null id; a
    # client waiting on that request would otherwise hang until its timeout.
    parse_failed <- FALSE
    req <- tryCatch(
      jsonlite::fromJSON(line, simplifyVector = FALSE),
      error = function(e) {
        parse_failed <<- TRUE
        NULL
      }
    )
    if (parse_failed) {
      writeLines(.mcp_error_line(-32700, "Parse error"), output)
      flush(output)
      next
    }
    if (!is.list(req) || is.null(names(req))) {
      writeLines(
        .mcp_error_line(-32600, "Invalid Request: not a JSON object."),
        output
      )
      flush(output)
      next
    }
    # Never let one request kill the session: any unexpected dispatch error
    # becomes an internal-error reply (or is dropped when there is no id).
    resp <- tryCatch(
      .mcp_dispatch(req, ctx = ctx),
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
        # all digits, so a fractional request id echoes exactly
        jsonlite::toJSON(resp, auto_unbox = TRUE, null = "null", digits = NA),
        output
      )
      flush(output)
    }
  }
  invisible(NULL)
}
