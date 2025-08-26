# README

Concept et codage - développé et réalisé par Servane GUEBEN-VENIERE -
visant à produire un système d’information géographique utilisable
en temps réel en situation de crise.
Ce concept utilise le temps comme unité de référence et
rend visible sur la carte le temps disponible restant avant
que le dysfonctionnement d'une infrastructure ne survienne.
Il s'agit d'un outil nouveau et innovant d'aide à la décision en situation de crise.

Date de réalisation : /// 2018-2024.

## Ressources et documentation :

[Getting Started - React](https://reactjs.org/docs/getting-started.html)

[Index](https://openlayers.org/en/latest/apidoc/)

[Ruby on Rails Guides](https://guides.rubyonrails.org/)

[GeoServer Documentation](https://docs.geoserver.org/)

[Overview of Docker Compose](https://docs.docker.com/compose/)

[docker](https://docs.docker.com/engine/reference/commandline/docker/)

[Overview | Formik](https://formik.org/docs/overview)

[https://github.com/reactjs/react-rails](https://github.com/reactjs/react-rails)

## Installations requises :

[Install Docker Engine](https://docs.docker.com/engine/install/)

[Install Docker Compose](https://docker-docs.netlify.app/compose/install/#install-compose)

## Development

### Quick start

```bash
$ git clone --recursive git@gitlab.com:keyros.org/projections/web.git
$ cd projections
$ PROJECTIONS_VERSION=1 docker-compose -f docker-compose.dev.yml --env-file docker-env/projections.env up --build
# Il est conseillé de peupler la base de donnée comme indiqué dessous pour rendre l'application utilisable.
```

### TTY

Il est possible d’entrer dans un conteneur docker pour entrer des commandes :

```bash
$ docker exec -it projections-ui-1 bash
```

### Base de données

Il est possible d’administrer la base de donnée en utilisant les tasks [Rake](https://www.rubydoc.info/gems/rake/Rake/Task).

```bash
$ docker exec -it projections-ui-1 bash

# Faire la migration
$ rails db migrate

# Faire le seed de base de l'application
$ rails db:seed

# Charger la deemo par defaut de la v1
$ rails db:demo_v1

# Retirer les couches cartographiques
$ rails db:rm_layers

# Droper la base de donnée
$ rails db:drop
```

À noter que les plugins de Projections spécifiques aux clients ont leurs propres tasks et leurs propres seeds. Par exemple pour charger les données de test pour Enedis (via le plugin enedis-layers :

```bash
$ docker exec -it projections-ui-1 bash

# Créer les couches cartographiques avec les infrastructures
$ rails enedis:layers:seed

# Générer des prévisions pour une démo
$ rails enedis:layers:demo:generate
```

Les tâches rendues disponibles par un projet Rails se trouvent dans `lib/tasks/*.rake`.

### Debugging

Lorsqu’une erreur survient, retrouver les logs ou la cause de l’erreur peut être difficile.

On peut regarder dans la console du navigateur s’il s’agit d’une erreur sur un template ERB ou React

On peut regarder dans les logs docker-compose pour retrouver l’erreur autrement.

Le plus souvent l’erreur proviendra du conteneur qui contient l’application Rails, on peut isoler ses logs de la façon suivante:

```bash
$ PROJECTIONS_VERSION=1 docker-compose -f docker-compose.dev.yml --env-file docker-env/projections.env logs ui
```

Cette commande permet aussi d’isoler les autres services en cas de besoin, il suffit de remplacer `ui` par le nom du service désiré dans le fichier docker-compose.

Si les logs sont trop longues, on peut combiner les commandes linux pour se simplifier la vie:

```bash
$ PROJECTIONS_VERSION=1 docker-compose -f docker-compose.dev.yml --env-file docker-env/projections.env logs ui | tail
```

### Console

Un des avantages de Rails est que l’ont peut ouvrir une console qui charge dans son scope l’état de l’application. Ainsi, il est possible de consulter des données ou de lancer des fonctions de façon isolée sur les entités dans la base.

```bash
$ docker exec -it projections-ui-1 bash

$ rails c

# Par exemple, obtenir la derniere couche cartographique:
> Layer.last

# Obtenir le temps d'execution pour les Result registerings qui ont eu des erreurs :
> ResultRegistering.where(status: 'completed_with_errors').map{ |rr| rr.elapsed_time }
=> [431, 659, 333, 933] # Resultat

```

### Tests

Pour lancer les tests, sauvegarder un fichier de test (`app/spec/*`)

### Astuces

- Pour les longues commandes que l’on doit utiliser souvent, il peut être pratique de faire des alias
- Pour se connecter en tty à un conteneur il est possible d’utiliser le plugin “Docker” sur VSCode:

`ctrl+shift+P` ouvre une invite dans laquelle on peut tapper “attach”, puis selectionner sur l’interface le conteneur.

- Des extensions comme Ruby, Rufo et Rubocop peuvent se montrer utile dans le cadre du developpement de l’application Ruby.
- Pour react, React Developper Tool sur le navigateur peut être utile
- Pour ne pas avoir a refaire le seed tous les jours, utiliser la commande `stop` de docker-compose ou `ctrl + c` au lieu de `docker-compose down`

### Plugins

HOWTO: (sommaire)

1. Créer un plugin Rails montable (`rails new plugin <nomplugin> --mountable`)
2. s'inspirer du plugin `gauging_stations` d'ici qu'on ait un template
3. copier le plugin dans le répertoire `plugins`
4. Lancer `bundle install`
5. Précompiler les assets : `rails assets:precompile`
6. Copier les migrations puis les exécuter : `rake ENGINE_NAME:install:migrations` puis `rails db:migrate`
7. Relancer l'application à chaque changement dans le plugin (`touch tmp/restart.txt`)

### Console Rails

```sh
# Entrer dans le conteneur du service UI :
docker exec -it web_ui_1 bash
# root@28e0fc3a9ab2:/app#
# Lancer la console
rails console # Ou : rails c
```

## Architecture

### Technologies utilisées

| Technologie     |                                                                                     Rôle dans la stack                                                                                      |
| :-------------- | :-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------: |
| Ruby on Rails 6 |                                                               Application "fullstack" qui sert à la fois de frontend et d'API                                                               |
| ReactJS 16      |                            Une partie du frontend de l'application Rails est codée en React, pour plus de flexibilité et une meilleure intégration au navigateur                            |
| Postgis 12      |                                             Base de données relationnelle basée sur PostgreSQL avec des fonctionnalités cartographiques en plus                                             |
| Geoserver       |                        Serveur que l'on peut requêter pour obtenir des tuiles cartographiques ou encore des figurés correspondant à des infrastructures (`feature`)                         |
| ArangoDB        |                                Base de données hybride document/relationnelle/graphe arangoDB, qui communique par sa propre API HTTP (seulement pour la V2)                                 |
| Nginx           |                                                                       Proxy pour servir le front ainsi que Geoserver                                                                        |
| Docker          |                             Docker permet de contenairiser les applications qui composent Projections, afin de rendre leur environnement réplicable facilement                              |
| docker-compose  |                               Docker-compose permet de creer une configuration stricte pour le comportement des conteneurs et leurs communications entre eux                                |
| Redis           |                                                    Redis permet de mettre les données en cache afin de rendre l'application plus rapide.                                                    |
| openldap        | OpenLDAP est un serveur LDAP qui permet de simuler un serveur LDAP en entreprise. Dans le docker-compose dev, il est accompagné d'une application web permettant de le gerer graphiquement. |

### Conteneurs

L'architecture tient entièrement dans le docker-compose.yml.
Le docker-compose.yml et le docker-compose.dev.yml sont prévus pour l'environnement de développement.

le docker-compose.dev.yml contient notamment un conteneur qui est chargé de faire les tests unitaires au fur et à mesure des modifications du code.

![Schema de l'architecture](./doc/architecture.png "a title")

L'architecture est aussi détaillée dans le fichier DrawIO [./doc/architecture.drawio](./doc/architecture.drawio "Archtiecture de l'application")

### Classes et tables SQL

Un graphe de la base de donnée, qui découle directement des classes de l'application, est généré automatiquement par `erd`.

Il est sous format PDF et accessible à [./app/db-diagram.pdf](./app/db-diagram.pdf "diagramme de la base de données")

### Layer

Un Layer est une couche cartographique. Cette classe s’occupe d’appeler le geoserver via un service, afin de synchroniser les données avec celui-ci. Elle a aussi pour role de générer les styles des layers pour leur affichage (grace à des templates .sld.erb).

Un Layer appartient a un `LayerType`, qui indique quel est le role du Layer dans la représentation cartographique.

### LayerStyle

Cette entitié est liée a un layer et permet de créer des styles complexes pour l’affichage d’un `Layer`.

### Feature

Une `Feature` est une infrastructure. Chaque layer possède plusieur features, qui peuvent avoir differentes apparences(point, polygone, ligne)

A noter que Feature est une entité polymorphe. Des classes filles sont générées lors de la création de nouveaux `Layer`.

Ce systeme a été mis en place car d’un cas à l’autre les attributs d’une feature peuvent enormement varier, et ceux-ci sont fournis par l’utilisateur.

### ForecastableModel

Type de prévision(Forecastable Model) définit les intervalles, et les differentes alternatives (minorant, majorant, moyen), pour une prévision.

Il débouche sur plusieur alternatives de prévision, puis sur le bulletin de prévision.

### ForecastableModelEntry

Correspond à une station dont les resultats permettent de faire des prévisions.

### LayerFeatureEvaluator

LayerFeatureEvaluator est utilisé comme une classe abstraite. De cette façon dans les plugins on peut inplémenter des sous classes de celle-ci avec des implementations différentes.

La fonction register_result! se charge d’enregistrer les resultats calculés ou récoltés sur un point API(ExternalApi)

### ResultRegistering

Resultregistering représente le resultat d’un enregistrement de reesultats fait par un LayerFeatureEvaluator, Il comporte u nstatut et des stats sur le temps, qui permettent entre autre de tracker les performances et les erreurs.

C’est a l’initialisation de cette classe que l’on crée un job asynchrone, fait par le worker, qui analyse le fichier reçu en paramètre.

### ResultRegisteringLog

Cette entité représente un log qui a été émis pendant l’enregistrement de résultats. il peut s’agir d’erreurs ou de warnings.

### ForecastBulletin

Un bulletin de prévisions est entré à la main et non pas calculé. Il donne lieu a un ResultRegistering de la même façon qu’un LayerFeatureEvaluator.

### ForecastValue

Une valeur `value` de prévue pour une infrastructure, pour un attribut `attribute_name` pour un intervalle `time_interval` donné, à un point dans le temps `occurs_at` donné

### FeatureResult

Les details de l’etat d’une infrastructure, évalués par un `LayerFeatureEvaluator` ou estimés par un `ForecastBulletin`.

### FeatureResultOverride

Permet de surcharger la valeur d’un `FeatureResult` par exemple dans le cas d’une remontée de terrain.

## Fonctionnalités

### Dysfonctionnements

Le but premier lors de l'affichage d'une infrastructure sur la carte est de savoir si celle-ci menace de dysfonctionner.
Cet aspect est détaillé en detail dans le [document sur les dysfonctionnements](./doc/DYSFUNCTIONS.md).

### Import de couches cartographiques

Le schema suivant décrit l'import d'une couche cartographique, qui peut contenir des stations de hauteur d'eau, où encore des infrastructures dont Projections doit estiemr l'état.

```mermaid
sequenceDiagram
 autonumber
 participant UI as UI
 participant Geoserver as Geoserver
 participant PostgreSQL as PostgreSQL
 participant LayerImporter as LayerImporter
 Note right of UI: 1. Import features
 UI->>+Projections: Upload shapefile or geojson
 Projections->>Projections: Save file
 Projections->>+LayerImporter: Send file
 LayerImporter->>+LayerImporter: Extract features from shapefile/geojson
 LayerImporter->>+PostgreSQL: Create table & copy data
 PostgreSQL-->>-LayerImporter: done
 LayerImporter-->>-Projections: done
 Projections->>+Dependencies: Copy features data
 Dependencies-->>-Projections: done
 Projections-->>-UI: done
 Note right of UI: 2. Display map
 UI->>+Geoserver: Get maps of roads
 Geoserver->>+PostgreSQL: Get maps of roads with their states
 PostgreSQL-->>-Geoserver: Roads
 Geoserver-->>-UI: Images of Roads map
```

### Prévision par API externe

```mermaid
graph TD
    E[Enedis] --> |POST /layer_feature_evaluators/results| D
    D[LayerFeatureEvaluatorController] --> |new| A
    A[ResultRegistering] -->|after_create_commit :analyze_data!| B(ResultRegisteringJob)
    B --> |ASYNC perform!| F[LayerFeatureEvaluator]
    F --> |register_result!| G[FeatureResults]
```
