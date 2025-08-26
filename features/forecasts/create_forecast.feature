      # language: fr

      @javascript @wip
      Fonctionnalité: Ajouter un bulletin de prévision

      Les bulletins de prévision sont un ensemble de valeurs ayant les propriétés suivantes :
      - Elles ont une date, passée (normalement très proche), présente ou future
      - Elles concernent une variable d'une entité d'une couche (Feature)


      Contexte:
      Étant donné que j'ai le rôle "admin"
      Et qu'il existe une couche de données "Dependence" avec les attributs suivants:
      | attribut |
      | nom      |
      Et que la couche "Dependence" contient les entités suivantes :
      | nom          |
      | Dépendence 1 |
      | Dépendence 2 |
      Et que la couche de données "Dependence" a une variable "hauteur"
      Et que la couche de données "Dependence" a une variable "temperature"
      Et que la variable "temperature" fait l'objet de prévisions "Météo"
      Et qu'il existe une couche de données "Infrastructure" avec les attributs suivants:
      | attribut   |
      | nom        |
      | dependence |
      Et que la couche "Infrastructure" contient les entités suivantes :
      | nom      | dependence   |
      | Entité A | Dépendence 1 |
      | Entité B | Dépendence 2 |

      @wip
      Scénario: Définir une variable comme pouvant recevoir des bulletins de prévision
      Étant donné que je suis sur la page de gestion des prévisions
      Lorsque je clique sur "Ajouter un type de prévision"
      Et que je sélectionne la variable "Dependence: hauteur"
      Et que je remplis le champ "name" avec "Crue"
      Et que je clique sur "Créer"
      Et que je suis sur la page de gestion des prévisions
      Alors je vois la liste des types de prévisions suivante:
      | Nom   | Couche     | Variable    |
      | Météo | Dependence | temperature |
      | Crue  | Dependence | hauteur     |

      @wip
      Scénario: Ajouter un bulletin de prévision à une variable existante
      Étant donné que je suis sur la page de gestion des prévisions
      Lorsque je clique sur "Ajouter un bulletin" de la prévision "Météo"
      Et que je remplis le tableau de prévisions avec les valeurs suivantes:
      | entité    | temps | valeur |
      | Entité As | T0    | 20     |
      | Entité A  | T+24h | 22     |
      | Entité B  | T0    | 23     |
      | Entité B  | T+24h | 24     |
      Et que je clique sur "Enregistrer"
      Alors le calcul
