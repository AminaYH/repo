# Configurations

## Overview

Application configuration is based on two concepts:

- **Keyros secret configurations**: These are configurations that are sensitive and should not be stored in the repository in cleartext. These can be stored in the `config/credentials.yml.enc` file. (ie: Keyros IAMP settings, Sentry secret key, etc)
- **Client configurations**: These are configurations that are not sensitive for Keyros. It has default values in the repository. These can be stored as environment variables in the `docker-compose.yml` file. (ie: Database credentials, etc). **The client configurations must not be stored in the repository in cleartext.**

### Configuration access

The configurations can be accessed in the code using the `Settings` object. For example, to access the `extra_hosts` setting, use `Settings.extra_hosts`.

Settings are sets by the [`config/settings.yml`](https://gitlab.com/keyros.org/projections/web/-/blob/master/config/settings.yml) file. The `config/settings.yml` file is used to set the default values for the settings.

See the [`config` gem](https://github.com/rubyconfig/config) documentation for more information.

## Keyros secret configurations

### How to access secret configuration

Run `rails credentials:edit` to edit the `config/credentials.yml.enc` file. This will open the file in the default editor. Add the new configuration in the file and save it. This will encrypt the file and save it.

> **Note:** The `config/credentials.yml.enc` file is encrypted using the `config/master.key` file or then environment variable `RAILS_MASTER_KEY` value. If you do not have the key, you will not be able to edit the file.
> The value of `RAILS_MASTER_KEY` is stored in the [Gitlab CI/CD variables](https://gitlab.com/keyros.org/projections/web/-/settings/ci_cd). You can find it in the `Settings > CI/CD > Variables` section of the Gitlab project.

See the [Rails documentation](https://guides.rubyonrails.org/security.html#custom-credentials) for more information.

### How to access secret configuration in the code

The secret configuration can be accessed using the `Rails.application.credentials` object. For example, to access the `sentry` secret key, use `Rails.application.credentials.sentry[:secret_key]`.

## Client configurations

### How to access client configuration

The client configuration can be accessed using the `ENV` object. For example, to access the `database` username, use `ENV['DATABASE_USERNAME']`.

### How to set client configuration

The client configuration can be set using the `docker-compose.yml` file. For example, to set the `database` username, use the following:

```yaml
services:
  web:
    environment:
      DATABASE_USERNAME: "username"
```

> **Note:** The `docker-compose.yml` file contains generic values for the client configuration. These are used for development. The production configuration is only on the client server.
