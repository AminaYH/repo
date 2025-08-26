#!/bin/bash
cd /app || exit

# Prevent "it looks like Overmind is already running"
# after a container crash or express kill
[ -n "${OVERMIND_SOCKET}" ] && [ -e "${OVERMIND_SOCKET}" ] && rm -f "${OVERMIND_SOCKET}"

function dev_setup() {
  bundle config unset without
  bundle config --global frozen 0
  bundle install
  bundle exec rails yarn:install
  i18n export
  rails assets:precompile
}

function db_setup() {
  if [ -n "$POSTGRES_HOST" ]; then
    echo "$(date) Waiting for $POSTGRES_HOST ..."
    until nc -z "$POSTGRES_HOST" ${POSTGRES_PORT:-5432}; do
      echo "$(date) Waiting for $POSTGRES_HOST ..."
      sleep 1
    done
  fi
  rails db:create db:migrate
  # Reload classes
  rails db:seed
}

function move_assets_to_volume() {
  if [ -d "${ASSETS_TEMP_PATH}" ]; then
    rm -rf /app/public/*
    yes | cp -rf "${ASSETS_TEMP_PATH}"/* /app/public

    if [ $? -ne 0 ]; then
      echo "Error while moving assets to volume"
      exit 1
    fi
  fi
}

case "$RAILS_ENV" in
"production")
  # move_assets_to_volume
  # db_setup
  overmind s -f Procfile.prod -s /tmp/overmind.pid
  ;;
"development")
  dev_setup
  db_setup
  overmind s -f Procfile.dev -s /tmp/overmind.pid
  ;;
"test")
  dev_setup
  db_setup
  move_assets_to_volume
  bundle exec guard --no-notify --no-interactions --clear
  ;;
*)
  echo "Invalid RAILS_ENV: $RAILS_ENV"
  exit 1
  ;;
esac
