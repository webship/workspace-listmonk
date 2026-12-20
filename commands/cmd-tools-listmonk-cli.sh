#!/usr/bin/env bash

# Installed by the listmonk plugin (plugins.sh --install listmonk); __WORKSPACE__ is the workspace it was installed into.
#
# The tools of a listmonk site of this workspace, in its container: what the site is, the flags of its binary (such as
# --version or --upgrade), a restart, the log, and what it holds.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="listmonk";

ARGPARSE_DESCRIPTION="The tools of a listmonk site of __WORKSPACE__: status, its binary, the restart, the log, the counts"
source ${WORKSPACE_SCRIPTS}/plugins/listmonk/args/arg-listmonk-cli.sh || exit 1 ;

shift $#;

listmonk_cli_tool ;
