# 2. Gérer la carte

---

Dans le menu, la rubrique ‘Carte’ est scindée en 3 parties : le **[fond de la carte](#fondsCarte)**, les **[données dynamiques](#donneesDynamique)**, et les **[données statiques](#donneesStatique)**. Par ailleurs, une **[barre de recherche](#barreDeRecherche)** est disponible en haut à droite de l’écran pour rechercher une infrastructure et **[afficher les données](#afficherDonneesInfra)** s'y rapprochant. Enfin, il est possible de consulter directement sur la carte **[les dernières prévisions](#showPrevision)** entrées d’une ou plusieurs stations de référence de votre choix.

##### 2.1 <a name="fondsCarte"></a>Fonds de carte

<p style="text-align:justify;">
L’affichage des fonds de carte est activable en cliquant sur l'œil à gauche des trois fonds de carte disponibles. Les fonds de cartes sont superposables, et l'intensité de leur opacité est réglable en ajustant le bouton bleu de la barre blanche située à droite du nom du fond de carte.
</p>

- Le fond de carte **_OPEN STREET MAP_** (OSM).

Le fond de carte Open Street Map offre une vue GPS de la carte et l'affichage des noms de villes, de quartiers et de rues.

<img src="<%= asset_path 'OSMView.png' %>" alt="fondsDeCarteOSM" width="77%"/>

- Le fond de carte **Sombre**.

Le fond de carte Sombre offre une vue "mode nuit" de la carte avec l'affichage des noms de villes, de quartiers et de rues.

<img src="<%= asset_path 'sombre.png' %>" alt="Fonds de carte Sombre" width="77%"/>

- Le fond de carte **Ortho**.

Le fond de carte Ortho offre une vue orthophotographique du territoire.

<img src="<%= asset_path 'orthoView.png' %>" alt="Fonds de carte Ortho" width="77%"/>

---

##### 2.2 <a name="donneesDynamique"></a>Données dynamiques

<p style="text-align:justify;">
Les données dynamiques correspondent à des données dont l’état change en fonction de l’évolution des bulletins de prévision enregistrés. L'affichage de ces données est activable en cliquant sur l'œil à gauche de chaque couche de données dynamiques disponible. Les différentes couches dynamiques sont :
</p>

- **Réseau BT**.

<img src="<%= asset_path 'reseauBT.png' %>" alt="Réseau BT" width="77%"/>

- **Réseau HTA**.

<img src="<%= asset_path 'reseauHTA.png' %>" alt="Réseau HTA" width="77%"/>

- **Postes sources**.

<img src="<%= asset_path 'postesSources.png' %>" alt="Postes sources" width="77%"/>

- **Réseau HTA/BT**.

<img src="<%= asset_path 'postesHTABT.png' %>" alt="Postes HTA/BT" width="77%"/>

Il est possible d'activer l'affichage de plusieurs données en même temps ainsi que de choisir leur intensité d'affichage.

<img src="<%= asset_path 'sourcesHTABT.png' %>" alt="postes sources et postes HTA/BT" width="77%"/>  
<p style="text-align:justify;">
Il est aussi possible de choisir l'état des infrastructures que l'on veut afficher. Chaque couleur de la légende, située en bas à droite de l’écran, correspond à un état, ou délai avant dysfonctionnement, différent. Les cases de la légende peuvent être cochées ou décochées pour n’afficher que les états souhaités.
</p>
<img src="<%= asset_path 'infraDate.png' %>" alt="InfraDate" width="77%"/>

---

##### 2.3 <a name="donneesStatique"></a>Données statiques

Les données statiques correspondent à des données dont l’état ne change pas en fonction de l’évolution des bulletins de prévision enregistrés. Les modalités d’affichage de ces données sont les mêmes que pour les données dynamiques.

---

##### 2.4 <a name="barreDeRecherche"></a>Barre de recherche

<p style="text-align:justify;">
La barre de recherche en haut à droite permet de trouver une infrastructure en fonction de son code GDO, de son nom, ou de coordonnéespostales ou GPS. Un menu déroulant affiche les noms les plus proches du nom recherché. Cliquez sur le nom que vous recherchez : la carte zoom automatiquement sur l'élément demandé – qui devient bleu. Pour trouver une infrastructure, il faut que son type – donnée dynamique - soit coché dans le menu et que son état soit visible, c’est-à-dire que son état soit coché en légende.
</p>
<img src="<%= asset_path 'searchByName.png' %>" alt="searchByName" width="77%"/>

<img src="<%= asset_path 'searchByCoordonnees.png' %>" alt="searchByCoordonnee" width="77%"/>

<img src="<%= asset_path 'searchByCode.png' %>" alt="searchByCode" width="77%"/>

<img src="<%= asset_path 'showZoom.png' %>" alt="showZoom" width="77%"/>

---

##### 2.5 <a name="afficherDonneesInfra"></a>Afficher les données d'une infrastructure

Cliquer sur une infrastructure permet d'afficher, à droite de l'écran une Bulle Info contenant les informations de cet élément.

<img src="<%= asset_path 'showInfo.png' %>" alt="showInfo" width="77%"/>

---

##### 2.6 <a name="hauteurDEAU"></a>Consulter une hauteur d'eau

<p style="text-align:justify;">
La barre horizontale supérieure permet de connaître, le niveau de l'eau observé T0 sur une ou plusieurs stations de référence. En cliquant sur le "+", il est possible d'ajouter plusieurs stations de référence. En cliquant sur le "-", il est possible de retirer l’affichage des stations.
</p>

<img src="<%= asset_path 'hauteurDeauV1.png' %>" alt="hauteurDeauV1" width="77%"/>

<img src="<%= asset_path 'hauteurDeauV2.png' %>" alt="hauteurDeauV2" width="77%"/>

---

##### 2.7 <a name="showPrevision"></a>Consulter la dernière prévision

<p style="text-align:justify;">
Une fois vos prévisions rentrées, il vous est possible de les consulter directement sur la carte. Projections prend en compte la dernière prévision enregistrée et vous permet de voir affichés les scénarios enregistrés. Les scénarios minorant, médian et majorant sont visibles en cliquant sur le scénario en cours.
</p>

<img src="<%= asset_path 'previsionV1.png' %>" alt="previsionV1" width="77%"/>

<img src="<%= asset_path 'previsionV2.png' %>" alt="previsionV2" width="77%"/>
