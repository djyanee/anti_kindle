#!/bin/bash
#
# Runs once, when Postgres first initialises its data directory. Creates the role the
# app connects as and the database that role owns. The role is not a superuser: it can
# do anything inside its own database and nothing outside it.

set -e

password_file=/run/secrets/app_database_password

# Postgres would accept an empty password and create a role nobody can log in as, and
# this script never runs a second time. Stop the first start instead.
if [ ! -s "$password_file" ]; then
  echo "create-app-role: $password_file is missing or empty" >&2
  exit 1
fi

# psql reads the password from the file itself, so it never appears in a process list.
psql --set ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres \
  --set role="$DATABASE_USER" \
  --set database="$DATABASE_NAME" \
  --set password_file="$password_file" <<'SQL'
\set password `cat :password_file`
CREATE ROLE :"role" LOGIN PASSWORD :'password';
CREATE DATABASE :"database" OWNER :"role";
SQL
