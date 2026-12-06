#!/bin/sh
# Run jarl at the version vellum's CI pins (0.7.1, the `lint.yaml` jobs of
# vellum and vellumwidget), so a local count matches CI's: a newer or older
# jarl has other rules (0.5.0 knows no `undesirable_operator`, for one).
#
#   sh tools/jarl.sh                 # jarl check R --statistics
#   sh tools/jarl.sh check R --fix   # any other jarl arguments
#
# The pinned binary is installed once, unmanaged (your PATH and shell
# profile are left alone), into $JARL_HOME (default:
# ~/.cache/vellum-tools/jarl-<version>).
set -eu
version="0.7.1"
home="${JARL_HOME:-${HOME}/.cache/vellum-tools/jarl-${version}}"
bin="${home}/jarl"
if [ ! -x "${bin}" ] || ! "${bin}" --version 2>/dev/null | grep -q " ${version}$"; then
  mkdir -p "${home}"
  curl --proto '=https' --tlsv1.2 -LsSf \
    "https://github.com/etiennebacher/jarl/releases/download/${version}/jarl-installer.sh" |
    JARL_UNMANAGED_INSTALL="${home}" sh -s -- --quiet
fi
if [ "$#" -eq 0 ]; then
  set -- check R --statistics
fi
exec "${bin}" "$@"
