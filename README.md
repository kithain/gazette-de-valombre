# La Gazette de Valombre

Journal fictif de presse locale consacré à Valombre et à ses environs.

**Site : https://kithain.github.io/gazette-de-valombre/**

Le site a deux parties :

- **Le journal**, lu par les habitants : faits marquants, tranches de vie, artisans, routes, petites annonces ;
- **Les résumés de parties**, pour les joueurs, dans `content/parties`.

Il comprend une une éditorialisée, six rubriques, des articles illustrés, des archives filtrables, une recherche, le partage des liens et une présentation adaptée à l’impression. Il fonctionne sur ordinateur et téléphone.

## Ajouter un article depuis GitHub

1. Ouvrir le dossier `content/articles` et choisir **Add file → Create new file**.
2. Nommer le fichier, par exemple `nouvelle-du-marche.md`.
3. Copier le modèle de `content/modele-article.md`, puis remplir les métadonnées et le texte.
4. Enregistrer sur la branche `main`. Le workflow **Publier la Gazette** reconstruit, vérifie et publie le site.

Le champ `order` détermine l’ordre d’affichage, du plus grand au plus petit. Le `slug` doit être unique, en minuscules sans accents, avec des tirets.

Les rubriques disponibles sont `tranches-de-vie`, `vie-locale`, `artisans-commerces`, `routes-villages`, `enquetes` (affichée « Faits marquants ») et `memoire-culture`.

Pour une illustration supplémentaire, déposer un fichier WebP dans `public/assets/images`, puis indiquer son nom dans `image`. Le champ `alt` décrit l’image ; `caption` permet d’ajouter une légende.

L’article qui porte `une: true` occupe la une. S’il y en a plusieurs, le plus grand `order` l’emporte. Le reste de l’accueil se remplit seul avec les articles les plus récents de chaque rubrique. Les petites annonces sont dans `content/affichoir.json` ; trois sont affichées, et la sélection tourne à chaque nouvel article.

## Parution automatique

Le 1er et le 15 du mois, le workflow publie le premier texte de `content/file-attente`, dans l’ordre des noms de fichiers. Il le place dans `content/articles`, enregistre le changement et met le site en ligne.

- **Ajouter un texte :** le déposer dans `content/file-attente`, avec le même en-tête qu’un article et `order: 1`.
- **Publier sans attendre :** onglet **Actions → Publier la Gazette → Run workflow**, puis cocher la parution. En local : `npm run parution`.
- **File presque vide :** un avertissement s’affiche dans l’exécution du workflow quand il reste moins de trois textes.

La file est visible dans le dépôt public. N’y mettre aucun secret ni aucun fait qui dépend de la prochaine séance. GitHub suspend les tâches planifiées d’un dépôt public après 60 jours sans activité ; il suffit alors de les réactiver dans l’onglet **Actions**.

## Ajouter un résumé de partie

Créer `content/parties/session-4.md` sur le modèle des précédents, avec `session` et `order` (le numéro de la séance). N’y mettre que ce que tous les joueurs savent : pas d’aparté, pas de secret du MJ.

## Ligne éditoriale

Les articles publiés relatent les séances déjà jouées ou décrivent la vie quotidienne de la cité. Les chroniques d’ambiance développent les métiers, les commerces et les usages ordinaires de l’univers. Les préparations de séance et les notes du MJ restent en dehors de ce dépôt public.

Les dossiers d’archives s’en tiennent aux éléments publics de l’univers. Les informations privées issues des apartés ne sont pas publiées. Les articles de campagne ne rapportent que des faits publics ; les autres sont des chroniques de vie locale.

## Travailler en local

Node.js 20 ou supérieur suffit. Aucune dépendance npm n’est nécessaire.

```sh
npm run build
npm run check
npm run dev
```

L’aperçu local est disponible à `http://127.0.0.1:4173/gazette-de-valombre/`.

Les textes sont dans `content/articles`, la mise en page dans `public/assets/styles.css` et les interactions dans `public/assets/site.js`. Le générateur produit `dist`, qui est transmis à GitHub Pages par le workflow. Les fichiers de l’univers et les notes de rédaction ne sont pas nécessaires à la construction du site.

Pour utiliser un autre nom de dépôt ou un domaine personnalisé, modifier `url` et `basePath` dans `site.config.json`.

## Publier depuis Windows

Double-cliquer sur `publier.cmd`. Le script construit et vérifie le site, liste les fichiers modifiés, demande un message et une confirmation, récupère les parutions automatiques faites sur GitHub, puis envoie le tout. `publier.cmd -Preview` montre les changements sans rien commiter ni envoyer.

## Illustrations et typographies

Les illustrations proviennent de l’univers de campagne. Les polices Newsreader et Manrope sont hébergées avec le site ; leurs licences SIL Open Font License figurent dans `public/assets/fonts`.
