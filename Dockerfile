ARG BUNDLER_VERSION=2.3.11 \
    NODE_MAJOR_VERSION=20 \
    NODE_OPTIONS=--openssl-legacy-provider \
    TZ=Europe/Paris \
    RUBY_VERSION=3.3.0 \
    OVERMIND_VERSION="2.5.1"

#=================================
#
#           BASE IMAGE
#
#=================================
FROM ruby:${RUBY_VERSION}-slim AS base
ARG BUNDLER_VERSION \
  NODE_MAJOR_VERSION \
  NODE_OPTIONS \
  OVERMIND_VERSION \
  TZ
ENV BUNDLER_VERSION=${BUNDLER_VERSION} \
  NODE_MAJOR_VERSION=${NODE_MAJOR_VERSION} \
  PATH=$PATH::/app/.bin:/app/node_modules/.bin \
  EDITOR=vim \
  NODE_OPTIONS=${NODE_OPTIONS} \
  TZ=${TZ} \
  LANG=en_US.UTF-8 \
  PROJECTIONS_VERSION=1 \
  LANGUAGE=en_US:fr \
  LC_ALL=en_US.UTF-8 \
  COVERBAND_DISABLE_AUTO_START=true \
  OVERMIND_VERSION=${OVERMIND_VERSION} \
  OVERMIND_SOCKET=/tmp/overmind.pid \
  SUPERCRONIC_URL=https://github.com/aptible/supercronic/releases/download/v0.2.29/supercronic-linux-amd64 \
  SUPERCRONIC=supercronic-linux-amd64 \
  SUPERCRONIC_SHA1SUM=cd48d45c4b10f3f0bfdd3a57d054cd05ac96812b

RUN apt-get update && apt-get install -y \
  lsb-release \
  curl \
  wget \
  gnupg2 \
  ca-certificates \
  netcat-traditional \
  git && \
  mkdir -p /etc/apt/keyrings && \
  curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg && \
  echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_$NODE_MAJOR_VERSION.x nodistro main" | tee /etc/apt/sources.list.d/nodesource.list && \
  wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | apt-key add - && \
  echo "deb http://apt.postgresql.org/pub/repos/apt/ `lsb_release -cs`-pgdg main" | tee  /etc/apt/sources.list.d/pgdg.list && \
  apt-get update && apt-get install -y \
  unzip \
  postgresql-client-15 \
  graphviz \
  imagemagick \
  libgeos-dev \
  librsvg2-bin \
  locales \
  iproute2 \
  nodejs \  
  tmux \
  p7zip-full \
  cron && \
  apt-get upgrade -y \
  expat \
  libmagickcore-dev && \
  curl -sS https://dl.yarnpkg.com/debian/pubkey.gpg | apt-key add - && \
  echo "deb https://dl.yarnpkg.com/debian/ stable main" | tee /etc/apt/sources.list.d/yarn.list && \
  apt-get update && apt-get install -y yarn && \
  curl -fsSLO "$SUPERCRONIC_URL" \
  && echo "${SUPERCRONIC_SHA1SUM}  ${SUPERCRONIC}" | sha1sum -c - \
  && chmod +x "$SUPERCRONIC" \
  && mv "$SUPERCRONIC" "/usr/local/bin/${SUPERCRONIC}" \
  && ln -s "/usr/local/bin/${SUPERCRONIC}" /usr/local/bin/supercronic \
  && wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/bin/yq\
  && chmod +x /usr/bin/yq \
  && sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen \
  && locale-gen \
  && apt-get clean all \
  && gem install bundler:${BUNDLER_VERSION} \
  && wget https://github.com/DarthSim/overmind/releases/download/v${OVERMIND_VERSION}/overmind-v${OVERMIND_VERSION}-linux-amd64.gz \
  && gunzip overmind-v${OVERMIND_VERSION}-linux-amd64.gz \
  && chmod +x overmind-v${OVERMIND_VERSION}-linux-amd64 \
  && mv overmind-v${OVERMIND_VERSION}-linux-amd64 /usr/local/bin/overmind \
  && adduser --system --group keyros --shell /bin/sh && \
  usermod -aG crontab keyros
COPY etc/bash.bashrc /etc/bash.bashrc
COPY /etc/motd  /etc/motd
COPY /etc/keyros_warnings /etc/keyros_warnings

# ImageMagick support PDF
RUN sed -i 's|<policy domain="coder" rights="none" pattern="PDF" />|<policy domain="coder" rights="read\|write" pattern="PDF" />|' /etc/ImageMagick-6/policy.xml || true

WORKDIR /app

#=================================
#
#         BUILDER IMAGE
#
#=================================
FROM base AS builder
RUN apt-get update -qq && apt-get install -y \
  build-essential \
  libpq-dev \
  netcat-traditional \
  vim \
  cmake \
  git-core \
  libicu-dev \
  pkg-config && \
  apt-get upgrade -y \
  expat \
  libmagickcore-dev # CVE-2022-23990

#=================================
#
#           DEV IMAGE
#
#=================================
FROM builder AS dev
ENV RAILS_ENV=development \
  NODE_ENV=development \
  CLIENT_BUNDLE_ONLY="true" \
  PYTHON_VENV="/usr/local/python" \
  PATH="${PATH}:/usr/local/python/bin:/app/bin"

COPY --link Gemfile /app/Gemfile
COPY --link Gemfile.lock /app/Gemfile.lock
RUN bundle install

COPY --link package.json /app/package.json
COPY --link yarn.lock /app/yarn.lock
RUN yarn install --pure-lockfile

COPY --link . /app
RUN apt update && apt install python3-venv python-is-python3 -y && \
  python3 -m venv ${PYTHON_VENV} && \
  cd doc && ${PYTHON_VENV}/bin/pip install mkdocs mkdocs-material && cd .. && \
  mv docker-entrypoint.sh /docker-entrypoint.sh &&\
  mkdir -p tmp/pids && chmod 777 tmp -R && \
  touch tmp/restart.txt tmp/pids/server.pid

CMD ["/docker-entrypoint.sh"]

#=================================
#
#         PRODUCTION IMAGE
#
#=================================
FROM builder AS production-builder
ARG RAILS_MASTER_KEY
ENV BUNDLER_VERSION=2.2.14 \
  BUNDLE_JOBS=8 \
  BUNDLE_RETRY=5 \
  BUNDLE_WITHOUT=development:test \
  BUNDLE_CACHE_ALL=true \
  RAILS_ENV=production \
  RACK_ENV=production \
  NODE_ENV=production \
  # See https://github.com/toptal/database_validations
  SKIP_DB_UNIQUENESS_VALIDATOR_INDEX_CHECK=true \
  SECRET_KEY_BASE_DUMMY=1 \
  RAILS_MASTER_KEY=${RAILS_MASTER_KEY}

WORKDIR /app
RUN gem install bundler -v $BUNDLER_VERSION

# Gems installation
COPY --link Gemfile Gemfile.lock ./
RUN bundle install && \
  rm -rf /usr/local/bundle/cache/*.gem && \
  find /usr/local/bundle/gems/ -name "*.c" -delete && \
  find /usr/local/bundle/gems/ -name "*.o" -delete

# NPM packages installation
COPY --link package.json yarn.lock ./

# Make 7Zip available
RUN cp /usr/lib/p7zip/7z.so /usr/local/bundle/gems/seven_zip_ruby-1.3.0/lib/seven_zip_ruby

RUN yarn install --frozen-lockfile --non-interactive --production

COPY --link . /app

RUN find . -name "*.test.jsx" -type f -delete \
  && i18n export \
  && rails assets:precompile --trace \
  && chown -R keyros:keyros /app/public \
  && chown keyros:keyros . \
  && yarn cache clean \
  && rm -rf tmp/cache \
  && rm -rf /var/lib/apt/lists/* /usr/share/doc /usr/share/man \
  && apt-get clean


#=================================
#
#         PRODUCTION IMAGE: FINAL
#
#=================================
FROM base AS production

ARG PROJECTIONS_VERSION=1 \
  PROJECTIONS_BUILD_DATE=$(date -u +"%Y-%m-%d") \
  PROJECTIONS_BUILD_REVISION \
  PROJECTIONS_BUILD_VERSION
ENV RAILS_ENV=production \
    NODE_ENV=production \
    ASSETS_TEMP_PATH="/public-to-copy-to-volume" 

ARG PROJECTIONS_VERSION=1 \
  PROJECTIONS_BUILD_DATE=$(date -u +"%Y-%m-%d") \
  PROJECTIONS_BUILD_REVISION \
  PROJECTIONS_BUILD_VERSION
ENV RAILS_ENV=production \
    NODE_ENV=production \
    ASSETS_TEMP_PATH="/public-to-copy-to-volume" 

WORKDIR /app

# Some native extensions required by gems such as pg or mysql2.
COPY --link --from=production-builder /usr/lib /usr/lib

# Timezone data is required at runtime
COPY --link --from=production-builder /usr/share/zoneinfo/ /usr/share/zoneinfo/

# Ruby gems
COPY --link --from=production-builder /usr/local/bundle /usr/local/bundle

COPY --from=production-builder --chown=keyros:keyros /app /app
COPY --from=production-builder --chown=keyros:keyros /app/public "$ASSETS_TEMP_PATH"

COPY --link docker-entrypoint.sh /docker-entrypoint.sh

WORKDIR /app
RUN mkdir -p tmp/pids log && \
  # Create dirs with root to chown them before mounting volumes
  for volume in /app/storage /opt/shapefiles /var/run/postgresql /app/app/assets/geoserver_styles/icons /app/public; do \
  mkdir -p $volume; \
  chmod 777 $volume -R; \
  done
USER keyros

VOLUME [ "/app/storage", "/opt/shapefiles", "/app/app/assets/geoserver_styles/icons", "/app/public" ]

ENV PROJECTIONS_VERSION=$PROJECTIONS_VERSION \
  RAILS_LOG_TO_STDOUT=true \
  PROJECTIONS_BUILD_VERSION=${PROJECTIONS_BUILD_VERSION} \
  PROJECTIONS_BUILD_DATE=${PROJECTIONS_BUILD_DATE} \
  PROJECTIONS_BUILD_REVISION=${PROJECTIONS_BUILD_REVISION} 
  
# Default version is v2
CMD ["/docker-entrypoint.sh"]
