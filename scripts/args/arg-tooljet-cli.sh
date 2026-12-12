#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The ToolJet project in this workspace.')
parser.add_argument('-e', '--exec',
                    default="_none_",
                    help='A command run in the site\'s container, in its server folder (/app/server). A value that starts with a dash is joined to the flag with =. Example: --exec "npm run db:migrate:prod" or --exec "node --version"')
parser.add_argument('--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project and wait for the site.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s log (its server and its migrations).')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the workspaces, their apps, the users of Webship), through its API.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run may leave: the apps named "Webship test ...".')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts (builder, enduser) through the site\'s invitation API, and put the test app Webship Orders back.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Archive the default accounts builder and enduser in the workspace Webship (the site has no way to delete an account; the administrator stays).')
ARGEOF
