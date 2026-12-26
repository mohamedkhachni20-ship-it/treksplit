# TrekSplit

**Flutter · Dart · Android et Web · Stockage local**

Trois personnes partent en randonnée avec 12,69 kg de matériel collectif. Qui porte la tente si les sacs ont des capacités différentes ? TrekSplit propose une répartition et donne à chacun sa liste de préparation.

[Essayer la démo dans le navigateur](https://mohamedkhachni20-ship-it.github.io/treksplit/)

![TrekSplit affiche la charge de chaque sac et les objets de la randonnée](docs/apercu.png)

## Essayer avec le groupe de démonstration

1. Sélectionnez le sac de Yanis pour voir sa part du matériel. Appuyez à nouveau sur le sac pour retrouver la liste complète.
2. Ouvrez **Tente 3 places** et attribuez-la à Salma. Les affectations automatiques sont recalculées. Un cadenas signale les attributions manuelles.
3. Modifiez la capacité de Salma à 3 000 g. La tente seule dépasse cette limite de 400 g. La carte du sac signale le dépassement.
4. Cochez les objets rangés, activez **À préparer** puis rechargez la page. Les objets cochés restent enregistrés. La flèche de retour annule la dernière modification de la session.

## Installer et tester

Le projet a été développé avec Flutter 3.47.4 et Dart 3.13.3. Depuis la racine du dépôt, lancez les commandes suivantes.

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Sur Android, connectez un appareil ou démarrez un émulateur, puis utilisez `flutter run`. Pour produire une version Web autonome avec ses ressources de rendu locales, utilisez `flutter build web --no-web-resources-cdn`.

## Répartition des charges

Le [modèle Dart](lib/packing.dart) travaille en grammes entiers. Il place d’abord les objets imposés. Il traite ensuite les objets libres du plus lourd au plus léger et sélectionne le sac dont le taux de remplissage après ajout serait le plus faible.

Pour un objet de 1 kg, un sac chargé à 2 kg sur 4 passerait à 75 %. Un autre, chargé à 3 kg sur 8, passerait à 50 %. TrekSplit choisit le second. En cas d’égalité, l’ordre des sacs départage les candidats.

Cette heuristique privilégie une réponse rapide. Elle peut laisser un dépassement même si une autre répartition est possible. L’application affiche alors le poids excédentaire et conserve tous les objets.

## Données et tests

[L’interface](lib/main.dart) enregistre la liste dans `shared_preferences` après chaque modification. Le calcul fonctionne sur l’appareil, sans compte ni serveur applicatif. Sur le Web, le premier chargement nécessite une connexion. Les modifications restent propres au navigateur ou à l’installation Android. Effacer les données locales supprime la liste.

Les [tests Flutter](test/packing_test.dart) vérifient l’affectation unique, les capacités relatives, les surcharges, la modification des sacs et la persistance après reconstruction de l’interface sur un écran de 390 × 844 pixels.
