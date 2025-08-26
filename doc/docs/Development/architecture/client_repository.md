# Client repository

## Overview

The client repository contains the client configurations (as `config/credentials.yml.enc`) and - if needed - the client specific code. The client repository is a private repository.

Theses repositories are store in the [`Productions`](https://gitlab.com/keyros.org/projections/productions) group in Gitlab.

## TODO

Create a meta repository that contains the following git modules:

- `app` repository (`web` repository)
- `production` repository (`production` repository)
- `services` folder containing the repositories of services used by Projections (ie: [`layer-importer`](https://gitlab.com/keyros.org/projections/layer-importer))

## Client specific code

The client specific code is added as Projection plugins. See the [Projection plugin documentation](https://gitlab.com/keyros.org/projections/web/-/blob/master/doc/docs/Development/plugins.md) for more information.

## Client configurations

The client configurations are stored in the `config/credentials.yml.enc` file. This file is encrypted using the `config/master.key` file or then environment variable `RAILS_MASTER_KEY` value. If you do not have the key, you will not be able to edit the file.

Credentials contain Keyros sensitive information that should not be modified by the client. It contains license information, Keyros IMAP settings, Sentry secret key, etc.
