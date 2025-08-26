# Auth

### Authentification par token

Alors qu'il est possible pour un utilisateur de se connecter avec des creds normaux(username + password), il est aussi possible, notament pour les requêtes venant de l'exterieur, d'utiliser un token.

Les token en quetions sont générés dans la classe user sous forme de base64(URL safe).

Afin de créer un token pour un utilisateur, ou de le supprimer, il faut aller dans la page `show` pour le user en question et cliquer sur le bouton correspondant, ou faire un appel a la fonction de son controlleur, respectivement `generate_token` ou `delete_token`. Le traitement est relayé à la classe `User`.
