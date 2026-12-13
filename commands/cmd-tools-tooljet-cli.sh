#!/usr/bin/env bash

# Installed by the ToolJet plugin (plugins.sh --install tooljet); __WORKSPACE__ is the workspace it was installed into.
#
# The run of one ToolJet site of this workspace, in its container: say what the site is, run a command in the site's
# container (its server's npm scripts, such as the migrations), restart it, show its log, say what it holds, remove
# what a stopped test run left, add or cancel the default accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="tooljet";

ARGPARSE_DESCRIPTION="Run a ToolJet site of __WORKSPACE__: status, a command in its container, a restart, its log, what it holds, a tidy-up, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/tooljet/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/tooljet/args/arg-tooljet-cli.sh || exit 1 ;

shift $#;

tooljet_cli_tool ;
