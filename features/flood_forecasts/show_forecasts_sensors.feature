# language: fr

@javascript
Fonctionnalité: Montrer les stations de hauteur d'eau lorsqu'on affiche une prévision
  Lorsqu'on affiche une prévision, montrer chaque station concernée et leurs données

  # Scénario: Afficher une prévision qui concerne plusieurs stations
  #   Soit une prévision de crue "P"
  #     Et des prévisions pour "3" stations de hauteur d'eau
  #     Et j'ai le rôle "admin"
  #   Quand j'affiche la prévision de crue "P"
  #   Alors je vois les prévisions pour toutes les stations

  # Scénario: Ajouter une prévision qui concerne plusieurs stations
  #   Soit "3" stations de hauteur d'eau
  #     Et j'ai le rôle "admin"
  #   Quand j'affiche le formulaire de création de prévision de crue
  #   Alors je vois le formulaire de prévision pour toutes les stations de hauteur d'eau
