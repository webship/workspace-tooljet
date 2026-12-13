#!/usr/bin/env bash

# workspace-name: ToolJet (the Community Edition, with its test app)

# Installed by the ToolJet plugin (plugins.sh --install tooljet); __WORKSPACE__ is the workspace it was installed into.
#
# Build a site of the low-code app builder ToolJet in a container: its Community Edition from the official image, at
# the current long-term release, as a service of the project at https://<name>.ddev.site, capped at 3 GB, with its data
# in the project's PostgreSQL. With --install the site
# gets its first account (Admin of the workspace Webship); with --add-users also the other default accounts (builder,
# enduser) in their roles, and the test app Webship Orders, released.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="tooljet";
distribution_title="ToolJet";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build an ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/tooljet/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/tooljet/args/arg-tooljet.sh || exit 1 ;

shift $#;

tooljet_build ;
