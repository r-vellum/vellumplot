# vellumplot MCP server

A [Model Context Protocol](https://modelcontextprotocol.io) server that lets an
agent generate **validated** vellumplot charts from data. It is pure R (no Node,
no SDK) — newline-delimited JSON-RPC 2.0 over stdio — and delegates entirely to
the package's serializer, so a generated chart is *data* (a spec) whose few
expressions are checked against an allowlist before they run.

## Tools

| tool | purpose |
|---|---|
| `get_schema` | Return the JSON Schema a spec must satisfy. |
| `list_fields` | List a CSV's columns with inferred encoding types + examples — call first to ground field names. |
| `render_spec` | Validate a spec against the data and render it; on failure returns structured diagnostics (unknown field, compile error) to repair and retry. |

## Run it

```sh
Rscript -e 'vellumplot::mcp_serve()'
```

`render_spec` writes only inside the server's output directory, by default the
R session's temporary directory, and the tools read CSV files only inside its
data directory, by default the working directory. To keep the files, pass a
folder that exists:

```sh
Rscript -e 'vellumplot::mcp_serve(out_dir = "figures", data_dir = "data")'
```

## Security

The agent driving the server may have been steered by text it read (prompt
injection), so the server treats every request as untrusted:

- A spec's channel expressions, facet variables, formulas, function names and
  options are checked against allowlists, and unknown keys are refused (see
  `?vellumplot::from_spec`), before anything runs. A spec that would call
  anything else comes back as a diagnostic with the class
  `vellumplot_unsafe_spec`, and none of it runs. The server never reads a spec
  with `trusted = TRUE`, and `spec` must be the JSON itself, not a file path.
- `out_path` must name a `.png`, `.svg`, `.pdf` or `.pptx` file inside the
  output directory: a relative path is resolved against it, and an absolute
  path outside it, a `..` escape, a symbolic link out of it, or an existing
  file the server did not write in this session is refused.
- `data_path` must name a `.csv` file inside the data directory
  (`mcp_serve(data_dir = )`, by default the working directory), with at most a
  million rows.
- A tool call is stopped after 30 seconds, and a request line over ten million
  characters is refused.

These checks are about a steered agent, not another user on the same machine:
give the server directories only you can write to.

## Configure a client

Point your MCP client at the launcher. For example, in Claude Code:

```sh
claude mcp add vellumplot -- Rscript -e 'vellumplot::mcp_serve()'
```

Or reference the bundled launcher path:

```r
system.file("mcp/server.R", package = "vellumplot")
```

## Typical agent loop

1. `list_fields(data_path=…)` → learn the real column names and types.
2. Generate a spec that validates against `get_schema`.
3. `render_spec(spec=…, data_path=…, out_path=…)` → an image, or diagnostics to
   fix and retry.

The spec is a portable document: it round-trips through
`vellumplot::spec_from_json()` and can be re-rendered identically later.
