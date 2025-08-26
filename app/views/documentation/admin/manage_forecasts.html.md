# 1. Gérer les prévisions

---

### 1.1 <a name="liste-des-modeles-previsionnels">Liste des modèles prévisionnels

En cliquant sur la rubrique "Prévisions" dans le menu de navigation, la page des modèles prévisionnels s’affiche. Elle contient une liste des modèles prévisionnels disponibles.

Un modèle prévisionnel régit la façon dont une forme de prévisions se fait. Un modèle de prévisions possède:

- un nom,
- une classe correspondant au type d'infrastructure (couche sur la carte) concerné par ces prévisions,
- un attribut étant celui renseigné par le modèle prévisionnel,
- les intervalles de temps pour lesquels le modèle prévisionnel génère des valeurs,
- des alternatives : chaque scénario possède une ou plusieurs alternatives définies par le modèle prévisionnel.

![](<%= asset_path 'view_forecastable_models.png' %>)

#### A. Créer un nouveau bulletin

Le bouton « + **[nouveau bulletin](#creer-un-bulletin)** » figurant sous le repère B, permet de créer un nouveau bulletin de prévisions. Pour ce faire, reportez-vous à la rubrique 1.2 Créer un nouveau bulletin.

#### B. Consulter les évaluateurs

Les évaluateurs de données interprètent les bulletins de prévisions ou des données extérieures, et en déduisent .... Il peut s'agir de points d'API ouverts pour recevoir des données de prévisions, ou encore de formateurs de valeurs qui transforment des données de prévision.

Il est possible de **[consulter les évaluateurs](#consulter-les-évaluateurs)** en cliquant sur le bouton désigné par le caractère`B`.

#### C. Liste des bulletins de prévisions

Le logo bleu figurant sous le repère `C` mène vers **[la liste des bulletins issus du modèle prévisionnel](#consulter-les-bulletins)**.
Cela permet de consulter les dernières informations renseignées concernant les infrastructures évaluées par le modèle prévisionnel.

#### D. Éditer un modèle prévisionnel

Le logo d'édition jaune figurant sous le repère `D` permet de **[modifier un modèle prévisionnel](#modifier-modele-previsionnel)**.

#### E. Supprimer un modèle prévisionnel

Le logo rouge figurant sous le repère `E` permet de **[supprimer le modèle prévisionnel](#supprimer-modele-previsionnel)** de la ligne sélectionnée.

#### F. Créer un modèle prévisionnel

Le bouton "Créer" figurant à droite du repère `F` près de la lettre F permet de **[créer un nouveau modèle prévisionnel](#creer-modele-previsionnel)**.

### 1.2 <a name="creer-un-bulletin">Créer un nouveau bulletin

Un bulletin de prévisions contient des valeurs pour chaque infrastructure du modèle prévisionnel qui le supervise – ici des stations de référence.
En remplissant un bulletin de prévisions, on donne à Projection de nouvelles valeurs à afficher à Projections dans la carte.

![](<%= asset_path 'create_bulletin.png' %>)

Le formulaire - répère `A` - doit être rempli afin de créer un nouveau bulletin.

Dans un premier temps, on nomme le bulletin.

Ensuite, on choisit le scénario alternatif correspondant aux données que l'on s'apprête à renseigner : scénario majorant, minorant ou médian.

La nature de la variable que l'on s'apprête à renseigner ne peut pas être changée ici car elle est définie par le modèle prévisionnel.
Elle est donc verrouillée.

Ensuite, on choisit la date et l'heure à laquelle le bulletin s'applique. Cette information est indispensable pour appliquer le système des + 24 ou 48 heures.

Enfin, on peut remplir, pour chaque infrastructure et pour chaque intervalle de temps, une valeur pour la variable nommée plus haut. Dans cet exemple, on renseigne des hauteurs d'eau.

On valide les informations renseignées en cliquant sur le bouton "Créer" près de la lettre `B` pour valider la création du bulletin.

### 1.3 <a name="consulter-les-evaluateurs"> Liste des évaluateurs

Les évaluateurs interprètent les données de prévisions pour les représenter sur la carte.

Lorsque des données sont fournies à un évaluateur, celui-ci fait un traitement asynchrone permettant de générer des enregistrements de résultats avec des résultats pour tous les éléments d'une couche cartographique.

![](<%= asset_path 'view_layer_feature_evaluators.png' %>)

#### A. Informations

Chaque évaluateur a un nom, un type - associé à la façon dont il obtient ses données-, un point d'API dans le cas où l'évaluateur est censé recevoir par requête HTTP les données à traiter.

#### B. Créer un enregistrement de résultats

Le bouton vert figurant sous le repère `B` permet de lancer la **[création d'un enregistrement de résultat](#creer-enregistrement-resultats)** qui va venir écraser le précédent.

#### C. Consulter les enregistrements de résultats

Le bouton œil figurant sous le repère `C` permet de **[consulter la liste des enregistrements de résultats](#consulter-enregistrement-resultats)** pour l'évaluateur correspondant.

#### D. Éditer l'évaluateur de données

Le bouton d'édition figurant sous le repère `D` permet de **[modifier un évaluateur de données](#modfier-evaluateur-donnee)**.

#### E. Supprimer l'évaluateur de données

Le bouton rouge figurant sous le repère `E` permet de supprimer l'évaluateur de données.

#### F. Créer un évaluateur de données

Le bouton situé près du repère `F` permet de **[créer un évaluateur de données](#creer-evaluateur-donnees)**.

### 1.4 <a name="#creer-evaluateur-donnees">Créer un évaluateur de données

On peut créer soi-même ses évaluateurs de données, notamment si l'on doit recevoir des informations calculées ailleurs par le biais de requête HTTP.

![](<%= asset_path 'create_layer_feature_evaluator.png' %>)

Lorsque l'on créé un évaluateur basé sur des requêtes API, on doit lui donner plusieurs propriétés : la méthode de la requête, l'adresse du point d'accès permettant de récupérer les données, et de quoi s'identifier.

### 1.5 <a name="creer-enregistrement-resultats"> Créer un enregistrement de résultats

Il est possible de créer un enregistrement de résultats à la main.

![](<%= asset_path 'create_result_registering.png' %>)

Dans le formulaire ci-dessus, on demande pour créer un enregistrement de résultats de choisir un des bulletins de prévisions faits pour son type de prévisions.

### 1.6 <a name="consulter-enregistrement-resultats"> Consulter des enregistrements de résultats

Lorsque l'on est sur un évaluateur, il est possible de consulter les enregistrements de résultats qu'il a produit.

![](<%= asset_path 'view_result_registerings.png' %>)

On y trouve :

- un ID
- une date et un scénario alternatif correspondant au bulletin de prévision traité, que l'on peut consulter en cliquant sur ces données
- une date de réception des données
- une date de début de traitement
- une date de fin de traitement
- la durée du traitement
- un statut (qui indique si tout s'est bien passé, si le traitement a été interrompu, ou s'il y a eu des erreurs)

Si l'on clique sur le statut, on obtient alors une liste de logs sur le traitement. Ces logs permettent de savoir quelles erreurs se sont produites durant le traitement.

Enfin, on peut cliquer sur la corbeille rouge pour supprimer un enregistrement de résultats, ou sur le bouton "Ajouter" pour en **[créer un nouveau](#creer-enregistrement-resultats)**

### 1.7 <a name="modfier-evaluateur-donnee"> Modifier un évaluateur de données

L'interface permettant de modifier un évaluateur de donnée est identique à celle qui permet d'en créer.

**[> Se référer à cette partie de la documentation](#creer-evaluateur-donnees)**

### 1.8 <a name="consulter-les-bulletins"> Liste des bulletins

Il est possible de consulter la liste des bulletins d'un modèle prévisionnel.

![](<%= asset_path 'view_forecast_bulletins.png' %>)

Dans cette liste, les bulletins sont regroupés par date. De cette façon, les différentes alternatives d'un même bulletin sont regroupées et reconnaissables.

#### A. Succès ou échec

Dans la colonne située sous le repère `A`, des tics vert apparaissent pour les bulletins traités par un évaluateur et des croix rouges lorsque le traitement du bulletin.

#### B. Le nom

Dans la colonne située sous le repère `B`, se trouve le nom de l'alternative.

#### C. L'alternative

Dans la colonne située sous le repère `C`, se trouve un badge qui indique à quel scénario alternatif appartient le bulletin.

#### D. et E. Consulter ou modifier un bulletin

Le bouton bleu et le bouton jaune, situés respectivement sous le repère `D` et `E`, mènent sur la même page. Cette page permet de consulter ou de **[modifier un bulletin](#creer-un-bulletin)**.

#### F. Témoin d'erreur

Un témoin s'affiche lorsque les analyses du bulletin par un évaluateur n’ont pas fonctionné.

#### G. Créer un bulletin

Le bouton "Créer", repère `G`, permet ici de **[créer un bulletin](#creer-un-bulletin)**.

### <a name="modifier-modele-previsionnel"> Éditer un modèle prévisionnel

Le modèle prévisionnel est chargé et on peut l'éditer en suivant les règles de la **[création de modèle prévisionnel](#creer-modele-previsionnel)**.

### <a name="creer-modele-previsionnel"> Créer un modèle prévisionnel

Cet écran permet de créer un modèle prévisionnel.

![](<%= asset_path 'create_forecastable_model.png' %>)

On y renseigne :

- un nom
- une infrastructure de référence : c’est-à-dire l'infrastructure qui sera concernée par les données de ces prévisions
- une source de prévisions
- la variable concernée : la variable qui sera régie par ces prévisions. Un exemple courant est "hauteur d'eau".
- un ou plusieurs scénarios :
  Il s'agit-là des différents scénarios alternatifs qui peuvent accompagner un bulletin. Pour ajouter un champ, cliquer sur le bouton "Ajouter une prévision alternative" puis retirer ce champ en utilisant la croix rouge à la droite
- le type de période, c’est-à-dire l'unité qui servira à décrire les périodes
- les intervalles de temps: les intervalles de temps correspondront chacune à une couleur qui régit la façon dont les figurés sont affichés sur la carte.
  On peut, comme pour les scénarios, ajouter et retirer des champs de la même façon.
