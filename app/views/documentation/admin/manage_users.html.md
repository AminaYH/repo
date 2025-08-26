# 2. Gérer les utilisateurs

---

### <a name="liste-des-utilisateurs"></a> 2.1 Liste des utilisateurs

En cliquant sur "Utilisateurs" dans la barre de navigation, on arrive sur la page suivante de gestion des utilisateurs :

![](<%= asset_path 'view_users.png' %>)

#### A. Liste des utilisateurs

Les utilisateurs sont représentés dans un tableau (repère `A`).
Pour chaque utilisateur, figurent dans le tableau leur nom, leur prénom, leur nom d'utilisateur, et leurs rôles séparés par des virgules.

Il est possible d'envoyer facilement un courriel à un utilisateur en cliquant sur son nom d'utilisateur.

#### B. Consulter

Le bouton ressemblant à un œil bleu dans la colonne située sous le repère `B` permet de **[consulter un profil utilisateur](#consulter-un-utilisateur)**.

#### C. Éditer

Le bouton jaune situé sous le repère `C` permet de **[modifier un profil utilisateur](#editer-un-utilisateur)**.

#### D. Supprimer

Le bouton rouge situé à droite du repère `D` permet de **[supprimer un profil utilisateur](#supprimer-un-utilisateur)**.

#### E. Créer

Le bouton "ajouter un utilisateur" situé sous le repère `E` permet de **[créer un nouvel utilisateur](#creer-un-utilisateur)**.

---

### <a name="consulter-un-utilisateur"></a> 2.2 Consulter un utilisateur

Après avoir cliqué sur l'œil à droite d'un profil utilisateur, la page suivante s’affiche.

Depuis cette page, on peut consulter des informations sur son compte

![](<%= asset_path 'view_user_admin.png' %>)

#### A. Informations du compte

Dans le cadre indiqué par le repère 'A', il est possible de consulter le prénom, le nom, et le courriel de l'utilisateur.

#### B. Token de connexion

Depuis cet encadré `B` il est possible de générer ou de détruire un token qui permet ensuite de contacter par appels HTTP l'API de Projections. Ce token permettra d'authentifier ses requêtes HTTP vers Projections à partir du profil d’utilisateur sélectionné. Plus d'informations disponibles sur le chapitre `API`.

#### C. Rôles

L'encadré noté `C` affiche une liste de rôles disponibles dans Projections. Les profils suivis d'un tic vert sont les rôles possédés par l'utilisateur.

#### D.Édition

Il est possible d'éditer le profil d'un utilisateur en cliquant sur le bouton "Éditer" (repère `D`).

### <a name="editer-un-utilisateur"></a> 2.3 Éditer un utilisateur

Lorsque vous cliquez sur `Éditer` depuis une page utilisateur, ou sur l'icône jaune depuis la liste des utilisateurs, l'interface suivante apparaît, sensiblement similaire à celle de l'affichage d'un profil d'utilisateur.

![](<%= asset_path 'edit_user_admin.png' %>)

#### A. Informations du compte

Des champs pré-remplis apparaissent, avec les informations de l'utilisateur actuel.

- Dans le cas où l'on change d'identifiant, il faut que le nouvel identifiant ne soit pas déjà utilisé par un autre compte.

- Dans le cas ou l'on change de mot de passe, il faut écrire deux fois le nouveau mot de passe dans les champs prévus à cet effet.

- Les champs marqués par une `*` ne peuvent pas être laissés vide.

Une fois les champs remplis, les changements prennent effet lorsque l'on clique sur "enregistrer" (repère `C`).

#### B. Rôles

Les rôles peuvent être modifiés sur la partie `B` dans le cas où l'on est un administrateur. On coche alors un rôle pour l'attribuer à l'utilisateur, et on le décoche pour le lui retirer.

### <a name="supprimer-un-utilisateur"></a> 2.4 Supprimer un utilisateur

Lorsque l'on clique sur le figuré corbeille rouge, un message de demande de confirmation s'affiche avant de supprimer l'utilisateur.

![](<%= asset_path 'delete_user.png' %>)

Il est alors possible de revenir en arrière, ou de confirmer la suppression.

Une fois la suppression opérée il est impossible de revenir en arrière.

### <a name="creer-un-utilisateur"></a> 2.5 Créer un utilisateur

Lorsque l'on clique sur "Ajouter un utilisateur", on arrive sur une interface contenant un formulaire vide.

![](<%= asset_path 'create_user.png' %>)

#### A. Paramètres

Lors de la création d'un utilisateur, on peut renseigner plusieurs champs tel que :

- le prénom
- le nom
- le nom d'utilisateur ou identifiant
- l'adresse courriel
- le mot de passe

Il est important de noter que les champs ornés d'un `*` doivent être remplis pour que l'utilisateur soit créé.

La création d'un utilisateur échouera aussi si son nom d'utilisateur, ou identifiant, est déjà utilisé.

#### B. Rôles

En cochant les rôles, on les attribue à l'utilisateur. Il est recommandé que chaque utilisateur ait soit le rôle `utilisateur` soit le rôle `administrateur`, autrement son accès à l'application sera limité.

#### C. Valider

Afin de valider l'opération, on clique sur le bouton près du repère `C`. L'utilisateur est ensuite créé si les conditions décrites plus haut sont validées.
