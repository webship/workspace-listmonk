#!/usr/bin/env bash

# workspace-name: listmonk (newsletters and mailing lists, with its sample data)

# Installed by the listmonk plugin (plugins.sh --install listmonk); __WORKSPACE__ is the workspace it was installed into.
#
# Build a listmonk site, the open-source newsletter and mailing list manager, in containers: the official release,
# checked against the release's checksums, served from a generic project at https://<name>.ddev.site with a PostgreSQL
# database, its mail sent to the project's mail catcher. With --install its sample data, the first account and the
# settings the step pack needs; with --add-users the accounts editor and viewer in their roles.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="listmonk";
distribution_title="listmonk";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/listmonk/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/listmonk/args/arg-listmonk.sh || exit 1 ;

shift $#;

listmonk_build ;
