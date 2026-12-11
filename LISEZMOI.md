# Lanceurs CDAM (dépôt public)

Un seul fichier à poser sur un poste ou sur la VM, **`CDAM.bat`**, qui ne change jamais.
À chaque double-clic, il récupère la dernière version de ce dépôt puis ouvre le menu des
applis. Ajouter ou modifier une appli se fait **ici**, dans `lanceur/applis.csv` : rien à
refaire sur les postes.

Ce dépôt est public : il ne contient **aucun secret**. Le code des applis reste dans leurs
dépôts **privés** ; le lanceur y accède avec un jeton GitHub en lecture seule, gardé sur le
poste seulement.

## Installer sur un poste (une fois)

1. Télécharger `CDAM.bat` (bouton « Download raw file » sur GitHub) et le poser sur le
   bureau.
2. Créer le jeton GitHub (ci-dessous), puis double-cliquer sur `CDAM.bat` : au premier
   lancement, il demande le jeton, le range dans `%USERPROFILE%\.cdam\jeton_github.txt`
   et ne le redemande plus.
3. Choisir l'appli dans le menu. Au premier lancement, l'appli se clone et prépare son
   environnement Python (uv) ; ensuite elle se met à jour toute seule.

Lancer directement une appli, sans menu : `CDAM.bat scraper` (identifiants dans
`lanceur/applis.csv`).

Robot DSS (`CDAM.bat robot_dss`) : rapatrie les fichiers Datascope du jour dans un dossier
demandé au premier lancement (le PMS y lit), puis propose une tâche Windows quotidienne. Changer de jeton : `CDAM.bat --jeton`, ou `J` dans le menu.

## Créer le jeton GitHub (lecture seule)

GitHub → photo de profil → **Settings** → **Developer settings** → **Personal access
tokens** → **Fine-grained tokens** → **Generate new token** :

- **Resource owner** : `CDAM-Dev` (l'organisation peut demander de valider le jeton) ;
- **Expiration** : une date (le lanceur dira quand il faudra le renouveler) ;
- **Repository access** : *Only select repositories* → les dépôts privés des applis
  (Scraper, PMS, …) ;
- **Permissions** → *Repository permissions* → **Contents : Read-only** (rien d'autre).

Le jeton ne s'écrit **jamais** dans un dépôt, un `.bat` partagé ou un message : seulement
au premier lancement, sur le poste. S'il a fuité, le révoquer sur GitHub et en créer un
autre.

## Ajouter une appli

Une ligne dans `lanceur/applis.csv` :

| colonne | sens |
|---|---|
| `id` | nom court (`CDAM.bat <id>`) |
| `libelle` | ce qu'affiche le menu |
| `depot` | `propriétaire/nom` du dépôt privé |
| `branche` | branche suivie (`main`) |
| `lanceur` | chemin, dans ce dépôt, de son lanceur Windows « posable n'importe où » (il clone ou met à jour son code et prépare son environnement) |

## Ce que fait chaque étage

- `CDAM.bat` : met à jour ce dépôt dans `%LOCALAPPDATA%\CDAM\public` (git s'il est là,
  sinon archive zip, sans compte GitHub), puis passe la main à `lanceur\lancer.bat`.
- `lanceur\lancer.ps1` : lit le jeton, télécharge le lanceur de l'appli depuis son dépôt
  privé (`%LOCALAPPDATA%\CDAM\lanceurs`), donne le jeton à git **pour cette fenêtre
  seulement** (variables `GIT_CONFIG_*`, rien d'écrit dans la configuration git) et le
  lance. Si GitHub est injoignable, le dernier lanceur téléchargé sert.
- Le lanceur de l'appli (ex. `lancer_scraper.bat`) : clone ou met à jour son code, prépare
  l'environnement avec uv, démarre l'appli.

Réglages facultatifs (variables d'environnement, `setx` pour les fixer) :
`CDAM_PUBLIC_DEPOT` (ce dépôt, `propriétaire/nom`), `CDAM_PUBLIC_DOSSIER`,
`CDAM_JETON_GITHUB` (jeton fourni par l'environnement plutôt que par le fichier).
