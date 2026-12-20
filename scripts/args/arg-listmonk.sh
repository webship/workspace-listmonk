#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site with its sample data and the first account (administrator, the workspace\'s shared test password), and set it up the way the step pack needs: the site\'s address and the project\'s mail catcher in its settings. Without it the site asks for its first administrator on its first page.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the user roles "Webship editor" and "Webship viewer" and the accounts editor and viewer.')
parser.add_argument('-v', '--server-version',
                    default="",
                    help='The release of the server, 6.2.0 (the current one) by default. Example: --server-version 6.2.0')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site when it is ready.')
ARGEOF
