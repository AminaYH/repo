# How to deploy Projections on a server

## Requirements

- Ubuntu LTS

## Install

### Create the droplet (optional)

> **Note:** This step is optional if you already have a server
> If you don't need a new droplet, choose an existing one and skip this step

- Create a droplet on DigitalOcean
- Add your SSH key to the droplet
- Choose the Ubuntu LTS image
- Choose the smallest droplet size
- Choose a datacenter region in Europe (ie: Frankfurt)
- Choose a hostname (ie: `demo`)
- Choose a project (ie: `demo`)
- Choose a tag (ie: `projections, beta, demo`)

### Choose a subdomain of keyros.org

- Authenticate to [OVH](https://www.ovh.com/manager/web/login/)
- Go to the [Redirection zone](https://www.ovh.com/manager/#/web/domain/keyros.org/redirection)
- Add a redirection from the wanted subdomain (ie: `demo`) with to the IP of the droplet
  1. Check the `Rediriger aussi` checkbox and click on `Suivant`
  2. Select `vers un serveur OVH ou ailleurs.` and click on `Suivant`
  3. Select `avec une adresse IP.` and click on `Suivant`
  4. Enter the IP of the droplet and click on `Suivant`
  5. Validate the redirection an click on `Valider`

### Prepare the server (first time only)

> **Note:** This step is only needed the first time you deploy on a server. If you reuse an existing server, skip this step

Connect to the server as root, then:

- [Install Docker](https://docs.docker.com/engine/install/ubuntu/)
- Install Nginx

  ```bash
  sudo apt update
  sudo apt install nginx
  ```

- Install Certbot

  ```bash
  sudo apt install certbot python3-certbot-nginx
  ```

### Prepare the environment

- Create a user (ie: `demo`) and add it to the `docker` group

  ```bash
  adduser demo
  usermod -aG docker demo
  ```

- Become the user (ie: `su - demo`)
- Generate a SSH key pair

  ```bash
  ssh-keygen -t rsa -b 4096
  ```

- Put the private key in a Gitlab secret variable named `[Environment]_SSH_PRIVATE_KEY` (ie: `DEMO_SSH_PRIVATE_KEY`)
  - Select the `Protected` checkbox
  - Select the `Masked` checkbox
  - Paste the private key in the `Value` field
  - Select the environment in the `Environment` dropdown
  - Click on `Add variable`
- Delete the private key from the server
- Add the public key to the known hosts

  ```bash
  cat ~/.ssh/id_rsa.pub >> ~/.ssh/known_hosts
  ```

- Delete both keys from the server

  ```bash
  rm ~/.ssh/id_rsa*
  ```

### Prepare the deployment Pipeline (first time only)

Create a Gitlab CI/CD pipeline with the following content (replace `[Environment]` with the name of the environment):

```yaml
# .gitlab-ci/[Environment].yml
include:
  - local: .gitlab-ci/deploy.yml
    inputs:
      environment: [Environment]

deploy_[Environment]:
  stage: deploy
  extends: .deploy_app

stop_[Environment]:
  stage: deploy
  extends: .stop_app
```

Include the previous pipeline in the main pipeline:

```yaml
# .gitlab-ci.yml
include:
  - local: .gitlab-ci/[Environment].yml
```

Create the following variables in the Gitlab CI/CD variables of the project:

| Name                            | Exemple value               | Environment scope   | Protected | Masked  | Type     | Description                 |
| ------------------------------- | --------------------------- | ------------------- | --------- | ------- | -------- | --------------------------- |
| `[Environment]_SSH_HOST`        | `demo.keyros.org`           | `[Environment]`     | `true`    | `false` | `string` | The hostname of the server  |
| `[Environment]_SSH_USER`        | `demo`                      | `d[Environment]emo` | `true`    | `false` | `string` | The name of the user        |
| `[Environment]_SSH_PRIVATE_KEY` | `<YOUR PRIVATE KEY>`        | `[Environment]`     | `true`    | `true`  | `file`   | The private key of the user |
| `[Environment]_DROPLET_ID`      | `123456789`                 | `[Environment]`     | `true`    | `false` | `string` | The ID of the droplet       |
| `[Environment]_SENTRY_DSN`      | `https://<YOUR SENTRY DSN>` | `[Environment]`     | `true`    | `false` | `string` | The DSN of Sentry           |

### Deploy

Create a git tag prefixed with the name of the environment (ie: `demo/1.0.0`), then push it to the remote repository.
