#!/usr/bin/env bash

# listmonk for the Webship Workspace: run the open-source newsletter and mailing list manager (its official release,
# checked against the release's checksums) in a container with a PostgreSQL database, set it up the way its step pack
# was proven (the site's address and the project's mail catcher in its settings, accounts by role), run its own tools,
# and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install listmonk` in core/scripts/plugins/listmonk/functions/, where bootstrap sources it
# after the core's own functions. Everything runs in the project's containers (DDEV by default), never on the host:
# the server is bin/listmonk, run by the web container as a daemon on port 9000 (the router sends the project's address
# to it), its data in the project's PostgreSQL database, its mail sent to the mail catcher every DDEV web container has
# (SMTP on 127.0.0.1:1025, the inbox at port 8026 of the project's address).
#
# DDEV has no project type for listmonk, so a listmonk project is recognised by a file (.ddev/config.listmonk.yaml,
# written by the builder), and four names are the ones the core's tools look for:
#   set_listmonk_users          the default accounts                (cmd-tools-add-users.sh <project> listmonk)
#   add_listmonk_users          makes them (roles and accounts)     (the same tool, and --add-users of the builder)
#   cancel_listmonk_users       deletes editor and viewer           (cmd-tools-cancel-users.sh <project> listmonk)
#   testing_configure_listmonk  the step pack in the testing stack  (cmd-tools-testing.sh <project>)

# The step pack a listmonk project is tested with, the release line it is required at, and where the site script comes
# from: the pack's site/ folder, from npm, or from the tarball or folder LISTMONK_STEPS_SOURCE names.
readonly LISTMONK_STEPS_PACKAGE='@webship-js/listmonk-steps';
readonly LISTMONK_STEPS_VERSION='^2.0.0';
# The email pack the step pack loads beside itself, for the mails in the mail catcher.
readonly LISTMONK_MAIL_PACKAGE='@webship-js/mailpit-steps';

# The release of the server a project is made with (the release the step pack was proven on).
readonly LISTMONK_DEFAULT_RELEASE='6.2.0';

# The port the server listens on in the web container.
readonly LISTMONK_PORT='9000';

# The default accounts: the first account (made by the installer, Super Admin) and one account in each of the two user
# roles the build makes. The password is the workspace's shared test password.
function set_listmonk_users() {
  users=(administrator editor viewer);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Super Admin' ;
  user_editor_role='Webship editor' ;
  user_viewer_role='Webship viewer' ;
}

# Is this folder a listmonk project? The builder leaves .ddev/config.listmonk.yaml in it.
function listmonk_is_project() {
  [ -f "${1}/.ddev/config.listmonk.yaml" ] ;
}

# Was the site installed with the workspace's first account (built with --install)? It then has the site script.
function listmonk_is_installed() {
  [ -f "${1:-.}/bin/site.mjs" ] && grep -q '^  - LISTMONK_INSTALLED=yes$' "${1:-.}/.ddev/config.listmonk.yaml" 2>/dev/null ;
}

# Go to the project a tool was asked about, or say why not.
function listmonk_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! listmonk_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a listmonk project (it has no .ddev/config.listmonk.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the server: the router sends the project's address to the server on port
# 9000, which the web container runs as a daemon; its settings come from the environment (the project's PostgreSQL
# database). The web container is capped at 1 GB (the server takes about 50 MB), the database at 512 MB.
function listmonk_write_ddev_config() {
  local project_path="$1" release="$2" installed="$3";
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.listmonk.yaml" <<YAMLEOF
# listmonk in this project. Written by the listmonk builder of the workspace; build again rather than editing by hand.
# The web container serves no files of its own: the router sends ports 80 and 443 of the project's address to the
# server on port ${LISTMONK_PORT}, which the web container runs as a daemon. Its settings come from the environment: the
# database is the project's PostgreSQL.
web_extra_exposed_ports:
  - name: listmonk
    container_port: ${LISTMONK_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: listmonk
    command: "bash /var/www/html/.ddev/listmonk-serve.sh"
    directory: /var/www/html
web_environment:
  - LISTMONK_RELEASE=${release}
  - LISTMONK_INSTALLED=${installed}
  - LISTMONK_app__address=0.0.0.0:${LISTMONK_PORT}
  - LISTMONK_db__host=db
  - LISTMONK_db__port=5432
  - LISTMONK_db__user=db
  - LISTMONK_db__password=db
  - LISTMONK_db__database=db
  - LISTMONK_db__ssl_mode=disable
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.listmonk-memory.yaml" <<'YAMLEOF'
# Memory caps, so a build on a shared machine never takes more than its share.
# Written by the listmonk builder of the workspace.
services:
  web:
    mem_limit: 1g
  db:
    mem_limit: 512m
YAMLEOF
  cat > "${project_path}/.ddev/listmonk-serve.sh" <<'SHEOF'
#!/usr/bin/env bash
# Serves the newsletter manager on port 9000, its data in the project's PostgreSQL database. It waits for the binary
# rather than fail. Written by the listmonk builder of the workspace.
cd /var/www/html && [ -x bin/listmonk ] || { sleep 5; exit 1; }
exec bin/listmonk --config ''
SHEOF
  chmod +x "${project_path}/.ddev/listmonk-serve.sh" ;
}

# A command in the web container, with stdin closed: an open stdin pipe keeps some tools waiting for input when a
# builder runs in the background.
function listmonk_exec() {
  ddev exec "$*" < /dev/null ;
}

# The release of the server in the project.
function listmonk_release() {
  listmonk_exec 'cd /var/www/html && bin/listmonk --version 2>&1 | head -n 1' 2>/dev/null | awk '{print $1}' | tr -d '\r' ;
}

# Start the server again.
function listmonk_restart() {
  ddev exec "supervisorctl restart webextradaemons:listmonk >/dev/null 2>&1; true" < /dev/null ;
}

# Wait until the server answers its health check on its own port.
function listmonk_wait() {
  local attempt ;
  for attempt in $(seq 1 90) ; do
    if ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${LISTMONK_PORT}/health" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 2 ;
  done
  echo "The server did not answer; the last lines of the web container:" ;
  ddev logs -s web --tail 40 < /dev/null 2>&1 | tail -40 ;
  return 1 ;
}

# The release for the container's architecture, checked against the release's own checksums: only the server's binary
# is kept.
function listmonk_fetch_binary() {
  local release="$1" ;
  listmonk_exec "set -e; mkdir -p /var/www/html/bin; cd /var/www/html/bin; case \"\$(uname -m)\" in x86_64) arch=amd64 ;; aarch64) arch=arm64 ;; *) echo \"No release for \$(uname -m)\" >&2; exit 1 ;; esac; \
tgz=listmonk_${release}_linux_\${arch}.tar.gz; base=https://github.com/knadh/listmonk/releases/download/v${release}; \
curl -fsSL -o \"\$tgz\" \"\$base/\$tgz\"; curl -fsSL -o checksums.txt \"\$base/listmonk_${release}_checksums.txt\"; \
grep \" \$tgz\$\" checksums.txt | sha256sum -c - >/dev/null; tar -xzf \"\$tgz\" listmonk; rm -f \"\$tgz\" checksums.txt; chmod +x listmonk" ;
}

# The site script of the step pack (site/bin/site.mjs) into bin/ of the project: from the tarball or folder
# LISTMONK_STEPS_SOURCE names, else from npm at the release line of this plugin (npm runs in the web container).
function listmonk_fetch_site_script() {
  local project_path="$1" dir="$1/.webship-site-script" ;
  rm -rf "${dir}" && mkdir -p "${dir}" || return 1 ;
  if [ -n "${LISTMONK_STEPS_SOURCE:-}" ] && [ -d "${LISTMONK_STEPS_SOURCE}/site" ] ; then
    cp -a "${LISTMONK_STEPS_SOURCE}/site/." "${dir}/" || return 1 ;
  elif [ -n "${LISTMONK_STEPS_SOURCE:-}" ] && [ -f "${LISTMONK_STEPS_SOURCE}" ] ; then
    tar -xzf "${LISTMONK_STEPS_SOURCE}" -C "${dir}" --strip-components=2 package/site || return 1 ;
  else
    ddev exec "cd /tmp && rm -f webship-js-listmonk-steps-*.tgz && npm pack --silent '${LISTMONK_STEPS_PACKAGE}@${LISTMONK_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-listmonk-steps-*.tgz -C /var/www/html/.webship-site-script --strip-components=2 package/site && rm -f webship-js-listmonk-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -f "${dir}/bin/site.mjs" ] || { echo "The site script of ${LISTMONK_STEPS_PACKAGE} (site/bin/site.mjs) is missing." ; return 1 ; } ;
  mkdir -p "${project_path}/bin" && cp "${dir}/bin/site.mjs" "${project_path}/bin/site.mjs" || return 1 ;
  rm -rf "${dir}" ;
}

# The site script in the web container, with the shared password in a file only its owner reads (never on a command
# line). $1: settings, accounts, setup, cancel, counts or wait.
function listmonk_site() {
  local project_path="${2:-.}" ;
  local site_password="dD.123123ddd" ;
  if [ "$1" != "counts" ] && [ "$1" != "wait" ] && declare -p user_administrator_password > /dev/null 2>&1 ; then
    site_password="${user_administrator_password}" ;
  fi
  ( umask 077 ; printf '%s' "${site_password}" > "${project_path}/.site-password" ) || return 1 ;
  listmonk_exec "cd /var/www/html && SITE_URL='https://${PROJECT_NAME}.ddev.site' node --no-warnings bin/site.mjs $1" ;
}

# Build a listmonk project from nothing: the containers, the release, and with --install the installer (its tables,
# its sample data and the first account) and the settings the step pack needs; with --add-users the other accounts.
function listmonk_build() {
  trim_project_name ;
  local release="${SERVER_VERSION:-${LISTMONK_DEFAULT_RELEASE}}" ;
  if ! [[ "${release}" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z]+\.[0-9]+)?$ ]] ; then
    echo "--server-version takes a release of the server such as ${LISTMONK_DEFAULT_RELEASE}, not \"${release}\"." ;
    exit 1 ;
  fi
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the site." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the accounts are made with the first account, which the installer makes." ;
    exit 1 ;
  fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with a PostgreSQL database: the web container runs the server as a daemon.
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --database=postgres:16 --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  listmonk_write_ddev_config "${project_path}" "${release}" "${INSTALL}" || exit 1 ;
  mkdir -p bin ;
  ddev_up start -y || exit 1 ;

  echo "Fetching the server's release ${release} (checked against the release's checksums)." ;
  listmonk_fetch_binary "${release}" || { echo "The release ${release} could not be fetched." ; exit 1 ; } ;

  if [ "${INSTALL}" == 'yes' ] ; then
    set_listmonk_users ;
    listmonk_fetch_site_script "${project_path}" || exit 1 ;
    ( umask 077 ; printf '%s' "${user_administrator_password}" > "${project_path}/.site-password" ) || exit 1 ;
    listmonk_exec 'cd /var/www/html && LISTMONK_ADMIN_USER=administrator LISTMONK_ADMIN_PASSWORD="$(cat .site-password)" bin/listmonk --config "" --install --idempotent --yes' || exit 1 ;
    listmonk_restart ;
    listmonk_wait || exit 1 ;
    listmonk_site settings "${project_path}" || exit 1 ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      listmonk_site accounts "${project_path}" || exit 1 ;
    fi
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: listmonk $(listmonk_release), its sample data, the mail catcher as its mail server." ;
  else
    listmonk_exec 'cd /var/www/html && bin/listmonk --config "" --install --idempotent --yes' || exit 1 ;
    listmonk_restart ;
    listmonk_wait || exit 1 ;
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: listmonk $(listmonk_release), with no account yet: its first page asks for the first administrator." ;
  fi
  echo "Go to https://${PROJECT_NAME}.ddev.site/admin (its mail: https://${PROJECT_NAME}.ddev.site:8026)" ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's own API: the user roles "Webship editor" and "Webship viewer" and an
# account in each (an account that is there already stays). The first account is the installer's.
function add_listmonk_users() {
  listmonk_enter_project || return 1 ;
  if ! listmonk_is_installed . ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: the workspace's shared test password";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  { listmonk_wait > /dev/null && listmonk_site accounts ; } || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Delete the default accounts editor and viewer through the site's API; the first account and the roles stay.
function cancel_listmonk_users() {
  listmonk_enter_project || return 1 ;
  if ! listmonk_is_installed . ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    [ "${user}" == 'administrator' ] && continue ;
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  listmonk_site cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-listmonk-cli.sh does: the first of --listmonk, --restart, --logs, --counts that was asked for; with
# none of them, what the site is.
function listmonk_cli_tool() {
  trim_project_name ;
  listmonk_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${LISTMONK}" == '_none_' ] ; then
    # Unquoted on purpose: --listmonk "--version" is the binary's own flags.
    listmonk_exec "cd /var/www/html && bin/listmonk --config '' ${LISTMONK}" ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    listmonk_restart ;
    listmonk_wait || exit 1 ;
    echo "listmonk $(listmonk_release): served again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s web --tail 100 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    if ! listmonk_is_installed . ; then echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no first account to read it with." ; exit 1 ; fi
    listmonk_site counts || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: listmonk $(listmonk_release) at https://${PROJECT_NAME}.ddev.site/admin" ;
    echo "" ;
    echo "Mail: the project's mail catcher, https://${PROJECT_NAME}.ddev.site:8026" ;
    echo "Served: $(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${LISTMONK_PORT}/health" < /dev/null > /dev/null 2>&1 && echo 'yes' || echo 'no: serve it again with --restart')" ;
    if listmonk_is_installed . ; then
      echo "Holds:" ;
      listmonk_site counts ;
    else
      echo "Accounts: none yet (built without --install): its first page asks for the first administrator." ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a listmonk project. The core's testing_configure calls this in the project
# folder once webship-js is scaffolded and before the dependencies are installed; for a project that is not listmonk it
# changes nothing.
#
# It adds the pack to package.json, lists the email pack's and its step definitions in cucumber.js after webship-js's
# own, gives cucumber.js the tags that keep the pack's assertions that must fail out of a normal run, the users
# registry of the default accounts, the mail catcher, the one console line to ignore and the site's address, and
# writes a first feature when the project has none of its own. Every part is skipped when it is already there, so a
# second run adds what the first missed and never resets a suite.
function testing_configure_listmonk() {
  local project_path="$1";
  listmonk_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  listmonk: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the listmonk step pack (${LISTMONK_STEPS_PACKAGE} ${LISTMONK_STEPS_VERSION}).";
  set_listmonk_users ;
  local site_name rows="" user user_mail ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail" ;
    rows="${rows}${user}|${!user_mail}"$'\n' ;
  done

  python3 - "${project_path}" "${LISTMONK_STEPS_PACKAGE}" "${LISTMONK_STEPS_VERSION}" "${LISTMONK_MAIL_PACKAGE}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" "${rows}" <<'PYEOF' || return 1
import json, os, re, sys

project, pack, version, mail_pack, address, rows = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on (it brings the email pack).
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

def add_require(src, name):
    if ('node_modules/%s/' % name) in src:
        return src
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % name
    last = None
    for m in re.finditer(r"^([ \t]*)'node_modules/(?:webship-js|@webship-js/[^/']+)/tests/step-definitions/[^']*',.*$", src, re.M):
        last = m
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if last:
        src = src[:last.end()] + '\n' + last.group(1) + line + src[last.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  %s: the step definitions of %s' % (os.path.basename(cucumber_file), name))
    return src

src = add_require(src, mail_pack)
src = add_require(src, pack)

default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
if not re.search(r"^[ \t]*tags:", src, re.M) and default:
    pad = default.group(1) + '  '
    block = [
        pad + "// The pack's assertions that must fail are no part of a normal run.",
        pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
    ]
    src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
    print('  %s: the tags that keep the assertions that must fail out of a normal run' % os.path.basename(cucumber_file))

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
added = []
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    lines = [pad + "// The users registry: the default accounts of the site (cmd-tools-add-users.sh <project> listmonk),",
             pad + "// with the workspace's shared test password (SITE_PASSWORD overrides it).",
             pad + "users: {"]
    for row in [r for r in rows.split('\n') if r]:
        handle, mail = row.split('|')
        admin = ", isAdmin: true" if handle == 'administrator' else ""
        lines.append(pad + "  %s: { username: '%s', password: process.env.SITE_PASSWORD || 'dD.123123ddd', email: '%s'%s }," % (handle, handle, mail, admin))
    lines.append(pad + "},")
    added.append('\n'.join(lines))
    print('  %s: the users registry (administrator, editor, viewer)' % os.path.basename(cucumber_file))
if not re.search(r"^[ \t]*mail:[ \t]*\{", src, re.M):
    added.append(pad + "// The mail catcher of the project (port 8026 of its address), which the email pack reads.\n"
                 + pad + "mail: { url: process.env.MAIL_URL || '%s:8026', wait: 30, quiet: 5, since: 'scenario' }," % address)
    print('  %s: the mail catcher (%s:8026)' % (os.path.basename(cucumber_file), address))
if added:
    src = src[:world.end()] + '\n' + '\n'.join(added) + src[world.end():]

# The one console line that is not the test's fault: the admin asks for the server's error events every few seconds,
# also for an account whose role may not read them (a 403 each time).
ignore = "403 \\\\(Forbidden\\\\) @ \\\\S*/api/events\\\\?type=error"
if 'api/events' not in src:
    js = re.search(r"^([ \t]*)javascript:[ \t]*\{", src, re.M)
    if js:
        src = src[:js.end()] + " ignore: '%s'," % ignore + src[js.end():]
    else:
        world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
        pad = world.group(1) + '  '
        src = src[:world.end()] + '\n' + pad + "javascript: { mode: 'warn', levels: ['error'], ignore: '%s' }," % ignore + src[world.end():]
    print('  %s: the console line to ignore (the error events an editor may not read)' % os.path.basename(cucumber_file))

placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  %s: the address of the site (%s)' % (os.path.basename(cucumber_file), address))

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/listmonk/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the login, a list, a campaign test mail and the public form" ;
  fi
  if ! listmonk_is_installed "${project_path}" ; then
    echo "  the site was built without --install: it has no accounts yet, and site.feature needs them" ;
  fi
}
