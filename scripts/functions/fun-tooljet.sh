#!/usr/bin/env bash

# ToolJet for the Webship Workspace: build a site of the low-code app builder (its Community Edition, from the
# official image), make its default accounts and its test app through its own API, run commands in its container, and
# wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install tooljet` in core/scripts/plugins/tooljet/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers (DDEV by default), never on the host: the official image
# `tooljet/tooljet-ce` runs as a service of the project (its server and editor, with the cache it bundles, capped at
# 3 GB) with the REST layer of its built-in database beside it; its data is in the project's PostgreSQL, and the
# project's web server passes every request on to it. The check for updates and the telemetry are off, its mail goes
# to the project's mail catcher. No public domain, no hosted service, no account anywhere, no licence key.
#
# DDEV has no project type for ToolJet, so a site of this plugin is a generic project that the plugin claims with a
# file of its own (.ddev/config.tooljet.yaml, written by the builder: the address of the service for the web
# container, the release, whether it was installed), and four names are the ones the core's tools look for:
#   set_tooljet_users          the default accounts                              (cmd-tools-add-users.sh <project> tooljet)
#   add_tooljet_users          make them through the site's own API              (the same tool, and --add-users of the builder)
#   cancel_tooljet_users       archive them in the workspace again               (cmd-tools-cancel-users.sh <project> tooljet)
#   testing_configure_tooljet  the step pack in the testing stack                (cmd-tools-testing.sh <project>)

# The step pack a ToolJet site is tested with, and the release line it is required at.
readonly TOOLJET_STEPS_PACKAGE='@webship-js/tooljet-steps';
readonly TOOLJET_STEPS_VERSION='^2.0.0';

# The release of the official image the builder makes a site at when none is asked for (the current long-term one),
# where the project lives in the web container, the address of the site's service for the web container, and the
# memory cap of that service.
readonly TOOLJET_DEFAULT_VERSION='v4.0.13-lts';
readonly TOOLJET_ROOT='/var/www/html';
readonly TOOLJET_SERVICE='http://tooljet';
readonly TOOLJET_MEMORY='3g';

# The default accounts, the ones a scenario logs in as: each signs in with its email address. Accounts are
# configuration: administrator is the site's first account (Admin of the workspace "Webship"); builder and enduser
# are invited into the workspace in the role below and activated with the invitation the site mails. A test suite
# never creates or deletes one.
function set_tooljet_users() {
  users=(administrator builder enduser);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Admin' ;
  user_builder_role='Builder' ;
  user_enduser_role='End-user' ;
}

# Is this folder a ToolJet site of this plugin? The builder leaves .ddev/config.tooljet.yaml in it.
function tooljet_is_project() {
  [ -f "$1/.ddev/config.tooljet.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function tooljet_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! tooljet_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a ToolJet site of this plugin (it has no .ddev/config.tooljet.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site of a project installed (built with --install: its first account made)?
function tooljet_is_installed() {
  grep -q '^  - TOOLJET_INSTALLED=true$' "${1:-.}/.ddev/config.tooljet.yaml" 2>/dev/null ;
}

# What the container tool is told about the site. The site runs as a service of the project from the official image,
# capped in memory, with the REST layer of its built-in database beside it, its data in the project's PostgreSQL, and
# its mail sent to the project's mail catcher; the project's web server passes every request on to it, with the
# upgrade its live connections need. Its keys are made once per build and kept in the project (.ddev/tooljet.env,
# readable by its owner only). .ddev/config.tooljet.yaml is also the plugin's claim on the project: it tells the web
# container where the service answers and which release it runs.
function tooljet_write_ddev_config() {
  local project_path="$1" version="$2" base_url="$3" install="$4" ;
  mkdir -p "${project_path}/.ddev/nginx_full" || return 1 ;
  cat > "${project_path}/.ddev/config.tooljet.yaml" <<YAMLEOF
# ToolJet in this project, and the claim of the workspace's ToolJet plugin on it. Written by the ToolJet builder of
# the workspace; build again rather than editing by hand. The site is the tooljet service
# (.ddev/docker-compose.tooljet.yaml); the web container passes every request on to it
# (.ddev/nginx_full/nginx-site.conf) and reads where it answers here.
web_environment:
  - TOOLJET_SERVICE=${TOOLJET_SERVICE}
  - TOOLJET_VERSION=${version}
  - TOOLJET_URL=${base_url}
  - TOOLJET_INSTALLED=${install}
YAMLEOF
  ( umask 077 ; cat > "${project_path}/.ddev/tooljet.env" <<ENVEOF
LOCKBOX_MASTER_KEY=$(openssl rand -hex 32)
SECRET_KEY_BASE=$(openssl rand -hex 64)
PGRST_JWT_SECRET=$(openssl rand -hex 32)
ENVEOF
  ) || return 1 ;
  cat > "${project_path}/.ddev/docker-compose.tooljet.yaml" <<YAMLEOF
## The app builder of this project (its Community Edition, ${version}), as a service, with the REST layer of its
## built-in database. The project's web server passes every request on to it. It keeps its data in the project's
## PostgreSQL (the databases tooljet and tooljet_db) and sends its mail to the project's mail catcher. Written by the
## ToolJet builder of the workspace; build again rather than editing by hand.
services:
  tooljet:
    container_name: ddev-\${DDEV_SITENAME}-tooljet
    image: tooljet/tooljet-ce:${version}
    restart: "no"
    mem_limit: ${TOOLJET_MEMORY}
    command: npm run start:prod
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    env_file:
      - tooljet.env
    environment:
      - NODE_OPTIONS=--max-old-space-size=2048
      - SERVE_CLIENT=true
      - PORT=80
      - TOOLJET_HOST=${base_url}
      - PG_HOST=db
      - PG_PORT=5432
      - PG_USER=db
      - PG_PASS=db
      - PG_DB=tooljet
      - TOOLJET_DB=tooljet_db
      - TOOLJET_DB_HOST=db
      - TOOLJET_DB_USER=db
      - TOOLJET_DB_PASS=db
      - PGRST_HOST=postgrest
      - PGRST_SERVER_PORT=80
      - PGRST_DB_PRE_CONFIG=postgrest.pre_config
      - CHECK_FOR_UPDATES=false
      - DISABLE_TOOLJET_TELEMETRY=true
      - DEFAULT_FROM_EMAIL=tooljet@example.com
      - SMTP_DOMAIN=web
      - SMTP_PORT=1025
    depends_on:
      - db
    expose:
      - "80"
  postgrest:
    container_name: ddev-\${DDEV_SITENAME}-postgrest
    image: postgrest/postgrest:v12.0.2
    restart: "no"
    mem_limit: 256m
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    env_file:
      - tooljet.env
    environment:
      - PGRST_DB_URI=postgres://db:db@db:5432/tooljet_db
      - PGRST_SERVER_PORT=80
      - PGRST_DB_PRE_CONFIG=postgrest.pre_config
    depends_on:
      - db
    expose:
      - "80"
YAMLEOF
  cat > "${project_path}/.ddev/nginx_full/nginx-site.conf" <<'NGINXEOF'
# The whole site is the app builder's container (the tooljet service); the web server only passes requests on, with
# the upgrade its live connections (websockets) need. Written by the ToolJet builder of the workspace.
map $http_upgrade $connection_upgrade {
    default upgrade;
    '' close;
}
server {
    listen 80 default_server;
    listen 443 ssl default_server;
    ssl_certificate /etc/ssl/certs/master.crt;
    ssl_certificate_key /etc/ssl/certs/master.key;
    client_max_body_size 150m;
    location / {
        proxy_pass http://tooljet:80;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $connection_upgrade;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Proto $http_x_forwarded_proto;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_read_timeout 300s;
        proxy_buffering off;
    }
}
NGINXEOF
}

# The site's own address, as the project's claim says it.
function tooljet_base_url() {
  sed -n 's/^  - TOOLJET_URL=//p' "${1:-.}/.ddev/config.tooljet.yaml" ;
}

# Wait until the site answers its health check (its databases made and its migrations run on the first start), from
# inside the web container.
function tooljet_wait() {
  local attempt ;
  for attempt in $(seq 1 200) ; do
    if ddev exec "curl -fsS -o /dev/null ${TOOLJET_SERVICE}/api/health" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 3 ;
  done
  echo "The site did not come up; the end of its log:" ;
  ddev logs -s tooljet --tail 60 < /dev/null 2>/dev/null ;
  return 1 ;
}

# The site's own API, by the site script run in the web container through the project's address (the web container
# answers it itself): `setup`, `accounts`, `cancel`, `counts` or `tidy`. The password goes on standard input, never on
# a command line. The test app's file goes beside the script. The invitations are read from the project's mail
# catcher, which the web container answers at localhost:8025.
function tooljet_site_api() {
  local command="$1" base_url password ;
  base_url="$(tooljet_base_url .)" ;
  local plugin="${WORKSPACE_SCRIPTS}/plugins/tooljet" ;
  if [ ! -f "${plugin}/tooljet-site.py" ] || [ ! -f "${plugin}/webship-orders.json" ] ; then
    echo "tooljet-site.py and webship-orders.json are not in ${plugin}: install the plugin (plugins.sh --install tooljet)." ;
    return 1 ;
  fi
  cp "${plugin}/tooljet-site.py" "${plugin}/webship-orders.json" .ddev/ || return 1 ;
  set_tooljet_users ;
  password="user_administrator_password" ;
  printf '%s\n' "${!password}" | ddev exec "MAILPIT_URL=http://localhost:8025 python3 ${TOOLJET_ROOT}/.ddev/tooljet-site.py ${command} ${base_url}" ;
}

# The release the site runs, as its health check says it.
function tooljet_versions() {
  local version ;
  version="$(ddev exec "curl -fsS ${TOOLJET_SERVICE}/api/health" < /dev/null 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("version",""))' 2>/dev/null)" ;
  echo "ToolJet Community Edition ${version:-$(sed -n 's/^  - TOOLJET_VERSION=//p' .ddev/config.tooljet.yaml)}" ;
}


# Build a ToolJet site from nothing: the project, the official image as its service; with --install the first account
# (the instance's administrator), with --add-users the other default accounts, the workspace "Webship" with each
# account in its role, and the test app "Webship Orders", released.
function tooljet_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${TOOLJET_VERSION:-${TOOLJET_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[a-z]+)?$ ]] ; then
    echo "--tooljet-version takes a release tag of the official image such as ${TOOLJET_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts are made once the site has its first account." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its container take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/public" ;
  cd "${project_path}" || exit 1 ;

  # A generic project whose web server passes every request on to the site's service, with PostgreSQL 16 as its
  # database (the site makes its two databases there on its first start), the Node.js of the workspace rule for a
  # test suite run in the web container.
  ddev config --project-type=generic --webserver-type=nginx-fpm --docroot=public --project-name=${PROJECT_NAME} \
    --database=postgres:16 --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  tooljet_write_ddev_config "${project_path}" "${version}" "${base_url}" "${install}" || exit 1 ;

  echo "Starting the project: the official image (tooljet/tooljet-ce:${version}) is about 6 GB on disk the first time." ;
  ddev_up start -y < /dev/null || exit 1 ;
  echo "Waiting for the site: it makes its databases and runs its migrations on the first start." ;
  tooljet_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "Making the first account (the Admin of the workspace Webship) through the site's setup API." ;
    tooljet_site_api setup || { echo "The first account could not be made." ; exit 1 ; } ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Making the default accounts and the test app through the site's API." ;
    tooljet_site_api accounts || { echo "The default accounts could not be made." ; exit 1 ; } ;
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(tooljet_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator (Admin of Webship), builder (Builder of Webship), enduser (End-user of Webship), each @example.com with the workspace's shared password; the test app: Webship Orders, at /applications/webship-orders." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "The first account: administrator@example.com with the workspace's shared password; add the others with cmd-tools-tooljet-cli.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The site as it comes (built without --install): open ${base_url} to make its first account in the browser." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's own invitation API (an account that is there already keeps its
# password; an archived one is brought back), and the test app "Webship Orders", released.
function add_tooljet_users() {
  tooljet_enter_project || return 1 ;
  if ! tooljet_is_installed ; then
    echo "${PROJECT_NAME} has no first account (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_password user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  tooljet_wait > /dev/null && tooljet_site_api accounts || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Archive the default accounts builder and enduser in the workspace "Webship" through the site's API. The site has no
# way to delete an account: they stay, archived; the first account stays the Admin.
function cancel_tooljet_users() {
  tooljet_enter_project || return 1 ;
  if ! tooljet_is_installed ; then
    echo "${PROJECT_NAME} has no first account (it was built without --install)." ;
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
  tooljet_site_api cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-tooljet-cli.sh does: the first of --exec, --restart, --logs, --counts, --tidy, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function tooljet_cli_tool() {
  trim_project_name ;
  tooljet_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${EXEC}" == '_none_' ] ; then
    ddev exec -s tooljet --dir /app/server "${EXEC}" < /dev/null ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    ddev restart < /dev/null > /dev/null && tooljet_wait || exit 1 ;
    echo "${PROJECT_NAME} is running again: $(tooljet_versions)." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s tooljet --tail 200 < /dev/null | grep -v 'http.log.access' ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    tooljet_site_api counts ;
  elif [ "${TIDY}" == 'yes' ] ; then
    tooljet_site_api tidy ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_tooljet_users ;
    add_tooljet_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_tooljet_users ;
    cancel_tooljet_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(tooljet_versions)" ;
    echo "  the site:  $(tooljet_base_url .)" ;
    echo "  its mail:  https://${PROJECT_NAME}.ddev.site:8026" ;
    if tooljet_is_installed ; then
      echo "Accounts (each @example.com, the workspace's shared password):" ;
      echo "  administrator (Admin of Webship), builder (Builder of Webship), enduser (End-user of Webship)" ;
      echo "  (cmd-tools-tooljet-cli.sh ${PROJECT_NAME} --counts says what the site holds)" ;
    else
      echo "  the site as it comes (built without --install): no default accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a ToolJet site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the manager account of the clean-up and
# the workspace of the test app, the browser messages that are not the app's fault, and the users registry of the default accounts (a handle a scenario reads, mapped to
# an account), and writes a first feature when the project has none of its own. Every part is skipped when it is
# already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_tooljet() {
  local project_path="$1";
  tooljet_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  ToolJet: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the ToolJet step pack (${TOOLJET_STEPS_PACKAGE} ${TOOLJET_STEPS_VERSION}).";
  set_tooljet_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${TOOLJET_STEPS_PACKAGE}" "${TOOLJET_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that removes what a scenario made (the apps it created), through the site's API.",
        pad + "manager: process.env.MANAGER || 'administrator',",
    ]
    print('  cucumber.js: the manager account of the clean-up')
if not re.search(r"^[ \t]*workspace:", src, re.M):
    additions += [
        pad + "// The workspace of the test app \"Webship Orders\" (cmd-tools-tooljet-cli.sh --add-users makes both).",
        pad + "workspace: process.env.WORKSPACE || 'Webship',",
    ]
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Not the app's fault, so left out: the Community Edition asks the site for features of the paid editions on every",
        pad + "// page (404, 451 and 403 answers the browser logs as failed loads), and a refused sign-in is a 401.",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'Failed to load resource: the server responded with a status of (401|403|404|451)', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-tooljet-cli.sh --add-users). Override one with %s_<HANDLE>_EMAIL and %s_<HANDLE>_PASSWORD." % (prefix, prefix),
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, mail, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/tooljet/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the accounts and the test app" ;
  fi

  # The scenarios log in as the default accounts and use the test app: make sure a site with its first account has
  # them, once it answers again (installing the webship-js add-on restarts the project, and the site with it).
  if tooljet_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && tooljet_wait > /dev/null 2>&1 && tooljet_site_api accounts > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]}), with the test app Webship Orders" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has no first account (built without --install): the scenarios of tests/features/site.feature do not apply." ;
  fi
}
