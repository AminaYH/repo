# language: fr

@javascript
Fonctionnalité: Importer des couches de données
  Pouvoir importer des couches de données

  Scénario: Importer une couche Shapefile
    Soit une carte "C"
      Et j'ai le rôle "admin"
    Quand je suis sur la page de gestion des couches
      Et que je clique sur "Ajouter une couche"
      Et que je clique sur "Importer"
      Et que j'importe la couche suivante:
        | nom      | fichier       |
        | Stations | stations.zip  |
      Et que je visualise la carte "C"
    Alors je vois la couche "Stations" sur la carte "C"