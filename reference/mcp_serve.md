# Run the vellumplot MCP server

Starts a Model Context Protocol server on stdio so an agent can generate
validated vellumplot specs. It exposes three tools — `get_schema`,
`list_fields`, and `render_spec` — that delegate to
[`spec_schema()`](https://r-vellum.github.io/vellumplot/reference/spec_schema.md),
[`spec_fields()`](https://r-vellum.github.io/vellumplot/reference/spec_fields.md),
and
[`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md) +
[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md).
A `render_spec` failure returns structured diagnostics (unknown field,
compile error) so the agent can repair and retry, rather than a
traceback.

## Usage

``` r
mcp_serve(
  input = "stdin",
  output = stdout(),
  out_dir = tempdir(),
  data_dir = getwd()
)
```

## Arguments

- input, output:

  Connections to read requests from / write responses to (defaults:
  standard input / output).

- out_dir:

  The directory `render_spec` writes its output files to, and the only
  one it writes to. Defaults to the R session's temporary directory
  ([`tempdir()`](https://rdrr.io/r/base/tempfile.html)), which is
  private to the server process, is removed when it exits, and holds
  none of the user's files that a steered agent could overwrite. Pass a
  project folder (for example `out_dir = "figures"`) to keep the files;
  it must exist.

- data_dir:

  The directory the tools may read CSV files from (a `data_path` is
  resolved against it). Defaults to the working directory, where an
  agent working on a project finds its data; only `.csv` files inside it
  are read. It must exist.

## Value

Invisibly `NULL`, when the input stream closes.

## Details

The server is pure R (newline-delimited JSON-RPC 2.0 over stdio) and
needs no Node or SDK. Point an MCP client at it with:
`Rscript -e 'vellumplot::mcp_serve()'`, or the bundled launcher
`system.file("mcp/server.R", package = "vellumplot")`.

## Security

The client is an LLM agent, and an agent can be steered by text it read
(prompt injection), so the server treats every request as untrusted:

- `render_spec` reads the spec with
  [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)'s
  untrusted default and never with `trusted = TRUE`. Each channel
  expression, facet variable, formula, function name and option in the
  spec is checked against an allowlist, and keys a spec record does not
  have are refused (see Security in
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)),
  before anything is evaluated. A spec that would run other code, such
  as [`system()`](https://rdrr.io/r/base/system.html),
  [`writeLines()`](https://rdrr.io/r/base/writeLines.html) or `{`, comes
  back as an error diagnostic and nothing of it runs. The `spec`
  argument must be the JSON itself; a file path is refused.

- `render_spec` writes only inside `out_dir`. A relative `out_path` is
  resolved against `out_dir`, not the working directory. Refused: an
  absolute path outside it, a `..` escape, a folder that does not exist,
  a symbolic link (as the file, or a folder pointing outside), a file
  type other than `.png`, `.svg`, `.pdf` and `.pptx`, and an existing
  file this server did not write in this session.

- `list_fields` and `render_spec` read `data_path` only inside
  `data_dir`, in the same way, and only a `.csv` file of at most a
  million rows.

- A tool call that runs longer than 30 seconds is stopped, and a request
  line longer than ten million bytes is refused before it is parsed. The
  line is still read whole first, so this caps parsing, not memory. The
  time limit belongs to the server:
  [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and the other readers called directly check and cap a spec the same
  way, but do not stop a slow one.

These checks guard against a steered agent, not against another user of
the same machine: a file swapped for a link between the check and the
write, or a hard link to a file elsewhere that the server is allowed to
overwrite, can still redirect a write. Give the server directories that
only you can write to.

## See also

[`spec_schema()`](https://r-vellum.github.io/vellumplot/reference/spec_schema.md),
[`spec_fields()`](https://r-vellum.github.io/vellumplot/reference/spec_fields.md),
[`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
