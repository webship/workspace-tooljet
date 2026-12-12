#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site: make its first account, administrator@example.com, Admin of the workspace Webship. Without it the site comes as it is, and the browser shows its setup page.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the other default accounts (builder, enduser) to the workspace Webship in their roles (Builder, End-user), and the test app Webship Orders, released at /applications/webship-orders: what the test scenarios log in as and use.')
parser.add_argument('-v', '--tooljet-version',
                    default="",
                    help='The release tag of the official image tooljet/tooljet-ce, v4.0.13-lts (the current long-term one) by default. Example: --tooljet-version v4.0.13-lts')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
