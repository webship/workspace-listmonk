#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The listmonk project in this workspace.')
parser.add_argument('-m', '--listmonk',
                    default="_none_",
                    help='Flags of the server\'s own binary, run in the web container. A value that starts with a dash is joined to the flag with =. Example: --listmonk="--version"')
parser.add_argument('-r', '--restart',
                    action='store_true',
                    default=False,
                    help='Start the server again.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the web container\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (lists, subscribers, campaigns, templates, users, roles), to compare test runs.')
ARGEOF
