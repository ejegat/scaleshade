# ScaleShade — décisions prises avec Eric

Règles en vigueur, par thème ; `CLAUDE.md` n'en garde que la version courte. Ne pas rediscuter sans Eric.
Ajouter ici chaque nouvelle décision (une phrase par règle). L'historique et les dates sont dans git.

## Peintures et achats

- Catalogue : Vallejo, Tamiya, Mr. Color (marque « Mr. Hobby », codes `C28`), Revell Email Color et Citadel, importés de
  `assets/data/paints_catalog.json` (2 489 peintures, format `docs/catalogue.md`) sans rien modifier d'existant
  (seule retouche : trois noms Tamiya finissant par « .jpeg », migration 38) ;
  Humbrol n'est que dans le catalogue de départ. Un code Revell (nombre seul) n'est jamais lié à une autre
  marque. `finish`, `refs` et `sku` restent dans le fichier (future table `paint_standard_refs`, quand Eric le décide).
- Citadel (migration 31) : pas de numéro sur les pots, code = nom (« Nuln Oil ») ; une pastille d'une maquette
  Games Workshop (fabricant « games workshop », « citadel » ou « warhammer ») est liée à Citadel d'abord. Quand le
  code répète le nom, le nom n'est affiché qu'une fois (« Citadel Nuln Oil ») : une seule règle,
  `paintNameAfterCode` (`core/utils/paint_name.dart`), utilisée par tous les écrans et l'export.
- Correspondances : tables des fabricants et de la communauté, **sans** références pivot (FS/RAL/RLM) ; source et
  format d'import non décidés. En V1 : correspondances perso + « teintes voisines » (aperçu indicatif).
- Stock : une entrée par article (peinture ou consommable) avec ses pots fermés et ouverts ; à 0 pot la ligne
  reste (« vide »). Un écran par ajout (« Suivant » / « Terminé ») ; − / + sur l'écran Stock. Ouverture d'un pot
  toujours manuelle : « Pot ouvert » = un fermé devient ouvert ; « Pot terminé » = un ouvert de moins (un fermé
  sinon).
- Liste d'achats **calculée, jamais stockée** : besoins (`resolveScheme` des maquettes en préparation ou en cours
  + besoins ajoutés à la main) moins le stock ; un article est à acheter s'il est requis et absent ou à 0 pot.
  Consommables dans la V1 (libellé libre). Un besoin ajouté sur une peinture de la palette rejoint sa ligne.
- **À acheter** = couleur manquante liée à une peinture du catalogue. Un mélange (« 302 + 378 (50/50) ») ou deux
  couches (« 99 puis 731 ») n'est jamais manquant ; un code sans peinture du catalogue est « à lier », pas à
  acheter.
- Marques d'achat : « Commandé », articles libres, note. « Je ne trouve pas » → « Choisir » commande l'équivalent à
  la place ; à « Reçu », il devient la peinture choisie des pastilles. « Reçu » ajoute des pots fermés.
- Écran « Commandé » à part, sous « Achats » dans le rail (chiffre en attente, masqué à 0) : regroupé par date de
  commande, « Reçu » sur la ligne même, « Tout réceptionner » pour une commande. L'export (PDF ou Markdown, menu de
  partage Android) ne contient que les articles à acheter, avec les équivalents sous chaque ligne
  (correspondances perso, puis teintes voisines des autres marques, indicatives).

## Préparation d'une maquette (détail : `docs/specs.md`, parcours 1)

- Statuts : pas commencée (« en réserve ») → en préparation → en cours → terminée.
- Ordre : notice → tableau des couleurs → pièces → étapes → pastilles et poses → palette et bilan → « Lancer la
  maquette » (couleurs manquantes avec la première étape où elles servent, envoi en liste d'achats, **sans
  bloquer** ; la maquette passe en cours).
- Pièces : par grappe (nom, nombre de pièces, exemplaires → A1 à A30) ou numéro simple (Revell), choisi par
  maquette (`Kits.partNumbering`).

## Notice : saisie guidée (détail : `docs/specs_lecture_auto.md`)

- Pas de pose automatique des couleurs (moins de 10 % de détections justes) ; restent la lecture des numéros
  d'étape (zones proposées) et du tableau des couleurs (→ pastilles). Décalcomanies : gérées en brique 10
  (voir « Décalcomanies » ci-dessous).
- Revell : couleur = lettre dans un drapeau ; tableau lettre → code (dernier nombre de la 1re ligne du bloc) ;
  étape = chiffre détouré dans un cadre ; pièces en numéro simple.
- Une pose = une pièce dans une étape, avec une ou plusieurs couleurs (« peinte » par couleur). Marques de couleur
  (repères imprimés). Poses et marques rattachées à l'étape et à la page, pas à la zone. Pièce imprimée deux fois
  dans une étape : une seule pose, un repère par impression.
- **Avant ou après montage** : choix par couleur à la pose (« Avant » par défaut, « fin de l'étape N » pour
  reporter plus loin), aussi sur les marques ; « Toute l'étape après montage » dans le panneau de la pose.
  `paintAfterStepId` sans clé étrangère : étape cible supprimée → étape de la pose ; fusion → étape gardée.
- **Renvois d'étape** (« ↩ 8 ») saisis à la pose (outil « Étape »), avec la page du renvoi ; case
  « Sous-ensemble à part ». Fusion : renvois sur l'étape gardée ; coupe : par le centre du cadre ; un renvoi qui
  ne vient plus avant son étape est gardé « à vérifier ». Marques et renvois se déplacent (« Déplacer »).
- Notes pendant la pose (outils « Peinture | Pièce | Étape | Décal | Notes ») : le stylet dessine, le doigt zoome ; un
  calque par page, plus un par variante ; traits d'épaisseur fixe. Notes en lecture seule dans l'onglet Notice, modifiables à l'établi.
- Export d'apprentissage `.zip` YOLO depuis l'écran Apprentissage (en bas du rail) : une page est prête quand
  toutes ses étapes sont vérifiées (page de tableau seul : quand le tableau n'a plus de ligne à vérifier). Classe
  `step_ref` pour les renvois. La table `PageMarkers` est gardée (84 repères de l'Audi, exportés en lecture seule).

## Établi et planning

- Une maquette en cours s'ouvre sur son **établi**, sur le **Planning** (toujours rouvert sur Planning ; onglets
  Planning / Par grappe / Par couleur / Liste), en plein écran sans le rail.
- **Arbre de montage déduit des renvois** (rien n'est deviné) : un renvoi dit que l'étape reprend l'étape citée ;
  un renvoi vers l'étape juste avant continue la chaîne. Une étape continue le dernier assemblage resté ouvert,
  sauf s'il est repris par un renvoi plus loin : elle part alors de pièces libres (Revell : 4 reprise à 6, donc 5
  démarre à part). « Sous-ensemble à part » fait toujours démarrer à part (Platz) ; un sous-ensemble ainsi commencé
  et jamais repris reste la suite de l'étape d'avant. Une étape qui ne fait que reprendre continue celle commencée
  le plus tôt. Un sous-ensemble peut être repris par plusieurs étapes (quatre roues montées à 21 et 22) ; il se
  monte avant la première, n'importe où avant elle.
- **Ordre de montage personnel** : un sous-ensemble se déplace en bloc (`BuildSteps.mountAfterStepId` sur sa
  première étape, vide = ordre de la notice ; une place devenue impossible se lit « ordre de la notice ») ; les
  numéros de la notice restent. Étape en cours = première non terminée dans cet ordre ; « Étape terminée » mène à
  la suivante non terminée.
- **Étapes terminées dans le désordre** : permis. Valider une étape dont dépendent des étapes non terminées est
  signalé (« Seulement l'étape 8 » / « Terminer 6, 7 et 8 »), jamais bloqué. Une couleur « après montage » se
  débloque quand son étape cible est terminée ; elle est due à l'arrivée sur une étape montée sur elle.
- Alerte « pièce non peinte » en arrivant sur une étape : « elle est peinte » ou « à peindre ». Aucune alerte en
  validant une étape.
- **Séance d'une couleur** : sans dates ni temps de séchage, une maquette à la fois ; une pièce cochée reste dans
  son groupe jusqu'à la fin ; marques sans pièce regroupées par étape, avec une case (lot 17b).
- Arbre dans un bandeau glissé au doigt (≈ 180 px : ligne principale + une ligne de sous-ensembles, les autres
  défilent en hauteur), cases de 52 × 52, sous-ensembles à tirets, « 6–8 → 9 » quand l'étiquette longue ne tient
  pas. « Étape en cours » souligné quand une autre étape est choisie. « Ouvrir l'étape N » est la seule action
  principale ; « Marquer la maquette terminée » la remplace quand tout est fait. Pas de « Cocher peinte » dans
  « À prévoir » (la séance le fait).
- **Assemblage sans peinture** : étape non terminée dont les couleurs « avant montage » sont toutes peintes (ou
  absentes) et sans marque « avant montage » non cochée **sans pièce de sa couleur à l'étape** (une marque à côté d'une pièce
  de sa couleur suit le moment de la pièce). Pièces nues et couleurs toutes après montage s'affichent pareil.
- **Atteignable** : non terminée, étapes juste avant terminées (celle d'où elle continue, la fin de chaque
  sous-ensemble repris ; aucune pour un début de sous-ensemble). Seules les étapes juste avant comptent.
- **Prêt à monter** : sans peinture + atteignable + rien d'« après l'étape N » d'un sous-ensemble terminé à peindre
  avant de l'y monter.
- **Bloquée** : atteignable, et une couleur due avant de la monter est à acheter (`resolveScheme`, seule source).
  Une étape bloquée n'est ni « sans peinture » ni « prête ». Une peinture commandée laisse l'étape bloquée,
  affichée « commandée ». Les codes sans peinture ne bloquent rien (ligne à part, « à lier au nuancier »).
- Repères dans les cases (la place manque pour le texte complet, la légende le dit) : icône pièce de puzzle =
  sans peinture, « prêt » = prêt à monter, « ✕ 99 » (« ✕ 2 » au-delà d'une couleur) ou camion si tout est
  commandé = bloquée. Filtre en onglets, choix unique : Toutes, Assemblage seul, Bloquées, puis les couleurs.
- « À prévoir » : ce que débloque chaque peinture à acheter, trié par nombre d'étapes (3 au plus, puis « et N
  autres » qui active « Bloquées ») ; ce qui est à peindre avant l'étape en cours ; « Pour prendre de l'avance » ;
  « À monter sans attendre » (3 étapes prêtes, sans l'étape en cours, puis « Voir les N étapes sans peinture »).
- **Planning par séances** (lot 17, `docs/specs_seances.md`) : plan calculé, jamais stocké ; tout le montage possible,
  puis toute la peinture possible, et ainsi de suite. Une couleur attend une séance suivante si cela la regroupe, jamais
  au prix d'une alternance de plus ou d'un montage retardé. Un sous-ensemble reculé dans l'ordre personnel attend l'étape
  choisie ; avancé, il n'attend rien de plus. Une marque sans pièce est peinte quand elle est cochée (dans la séance
  de sa couleur, pour tous les schémas) ou dès qu'une étape qui l'attendait est montée.
- **Vue « Séances »** (lot 17b) : vue par défaut du Planning, deux arbres en vues secondaires : par séance (colonnes,
  liens au toucher) et par étape (choix gardé tant que l'établi est ouvert). Ce qui est coché garde sa place jusqu'à
  la fermeture de l'établi. Une séance future n'a ni bouton ni cases, sauf une étape déjà prête à monter.
- **« Monter d'abord, peindre ensuite »** (lot 17c) : proposé pour une étape ou un sous-ensemble d'une seule couleur,
  seulement si le plan y gagne sans séance en plus ni étape retardée ; jamais appliqué d'office. Accepter reste dans
  la variante active ; refuser est définitif pour cette étape et ce schéma (migration 40).

## Variantes de schéma (détail : `docs/specs_variantes.md`)

- Une variante n'enregistre que des **écarts** par rapport à l'original. Parcours en deux temps : écran
  **Correspondance** (une ligne par couleur de l'original : inchangée, un vers un appliqué d'office, un vers
  plusieurs « à répartir »), puis **passage guidé** dans l'écran Pastilles en mode variante (seulement les pièces à
  répartir) ; **retouche libre** de toute pose, y compris une pose « Aucune ». 4 variantes au plus. Un seul
  **schéma actif** (`Kits.activeVariantId`, null = original) affiché partout, sans rappel de l'ancien code.
- Une seule fonction `resolveScheme(kitId, variantId?)` pour tout écran qui montre une couleur ; tant qu'une couleur
  n'est pas répartie, les besoins comptent toutes ses cibles.
- Une variante part d'un schéma A/B/C (`baseScheme`) ; elle change la couleur demandée, le pot est proposé comme pour
  l'original ; cibles numérotées 5a, 5b, couleurs ajoutées `V1`. Un calque de notes par variante.
- Brique 9 faite **après** la brique 10 (décalques) ; la 9a reprend le §7 de `docs/specs_decalques.md`.
- Choix faits en codant la 9a (30/12/2026 ; 9a validée le même jour) :
  - « peinte » vaut pour la pièce : une pose entièrement cochée dans un schéma est montrée peinte dans les autres ;
    la décocher la décoche partout ;
  - une couleur que la variante ne change pas garde le pot choisi sur l'original ;
  - un code ou un mélange tapé à la main n'entre pas dans les achats, comme pour l'original ;
  - une couleur qui en remplace une autre hérite de son « Quand peindre » ;
  - l'onglet Pastilles ouvre toujours l'original ; une variante se retouche depuis sa Correspondance ;
  - supprimer une variante se fait sans confirmation, avec « Annuler » ;
  - planche du commerce : « tous schémas » ou réservée à une variante (menu de la fiche maquette) ; retirée de la
    maquette, elle n'est plus réservée. Un décalque de la boîte se masque par « Ne pas poser » / « Poser ».
- Choix de la 9b (validée le 30/12/2026) :
  - une pièce à répartir compte toutes ses couleurs possibles (besoins, achats, planning) ; cochée « peinte » avant
    d'être répartie, elle le reste après ;
  - un toucher sur une couleur valide et passe à la pièce suivante ; « Plusieurs couleurs » pour une pièce de deux
    couleurs ; « Annuler » revient sur la pièce ;
  - retirer une couleur remet à répartir les pièces qui l'avaient, avec « Annuler » ; s'il n'en reste qu'une, elle
    s'applique partout ; changer une couleur garde la répartition ;
  - une retouche libre n'est jamais effacée par un changement de correspondance ;
  - une marque de couleur suit les pièces de son étape qui ont la même couleur ; seule, elle se répartit ;
  - une pièce dont l'original a changé après coup est « à vérifier » : « Garder » ou « Rétablir » ;
  - à l'établi, le stylet écrit sur la couche choisie dans la barre (« Original | Variante », Variante par défaut).
- Choix de la 9c (validée le 30/12/2026) :
  - la copie d'une variante reprend tout (couleurs, répartition, retouches, cases « peinte », notes, décalques non posés)
    sauf la planche du commerce réservée à la première, qui lui reste ; les deux vivent ensuite séparément ;
  - comparaison en lecture seule ; croix rouge = aucun pot en stock ; toucher une case ouvre la variante sur la couleur ;
  - export en Markdown seul.

## Décalcomanies (détail : `docs/specs_decalques.md`, brique 10, avant les variantes ; validée le 30/12/2026)

- Suivi **au décalque près** (à poser, posé, abîmé), posés dans les étapes avec l'outil « Décal » (planche +
  numéro + toucher du repère) et sur la **page de marquage final** (page marquée au découpage, avec son schéma,
  devenue une étape à part après le montage). Un numéro repris sur la page finale est **relié** à sa pose d'étape,
  jamais compté deux fois. Pas de déclaration préalable : un décalque naît à sa première pose.
- Page de marquage (10a, 13/12/2026) : choisie au découpage par « Cette page » (Étapes | Page de marquage |
  Autre), au-dessus de la page, avec son schéma (ceux de la palette, sinon A, B, C ; plus « Tous »). Une étape
  « Marquage final (B) » par schéma, sur **une ou plusieurs pages** (une zone pleine page chacune), rangée après le
  montage et hors de sa numérotation. Une page qui a des zones d'étape est **refusée** (Eric les supprime
  lui-même) ; rien ne se trace sur une page de marquage (outils masqués). Recadrer la page la garde en marquage.
- Outil Décal (10b, 20/12/2026) : planche (dernière choisie gardée), schéma (Tous par défaut, celui de la page sur
  une page de marquage), numéro au pavé (touche lettre : `14a`, `14b`…) ou **libre au clavier** (`A12`, `KB-3` : des planches ont des
  lettres, Eric 20/12/2026), toucher du repère imprimé, encadré automatiquement. Numéro sans espace, gardé tel que
  tapé ; la casse ne fait pas un autre décalque (`14A` = `14a`) ; tri naturel (`A2` avant `A12`). Sur la page de marquage, un numéro posé dans
  une étape d'un schéma compatible et pas encore relié propose « Relier à l'étape 5 » (par défaut) ou « Nouvelle
  pose » ; retirer une pose d'étape retire les repères reliés (annulable). Fusion et coupure d'étape gardent les
  décalques (coupure : par le centre du cadre).
- Établi (10c-1, 20/12/2026) : seuls les décalques du schéma actif et « tous schémas » ; un décalque est « fait »
  posé, ou abîmé avec une suite (remplacé, peint, ignoré) ; un abîmé sans suite reste à faire. Terminer une étape
  ou le marquage avec des décalques restants demande confirmation, sans bloquer. Les vernis sont des rappels, sans
  case (rien de stocké). Le marquage d'un autre schéma n'apparaît pas à l'établi.
- Un décalque se pose toujours après la peinture de son étape ; séance « vernis brillant → décalques → vernis mat »
  par étape, **regroupement en option** (désactivé par défaut).
- Planche de la boîte créée d'office ; **planche du commerce** dans le Stock, catégorie **Décalques** (à côté de
  Peintures et Consommables, pas d'entrée dans le rail), neuve, entamée ou épuisée, affectée à **une seule
  maquette** au plus. Sa notice de marquage s'importe dans la notice de la maquette (pages de marquage) ; quand la
  planche quitte la maquette, ses décalques posés et ces pages partent, après confirmation
  (10d-2) ; une maquette supprimée rend ses planches au stock. Achetée à la main (« À acheter » sur sa
  fiche).
- Vernis brillant, vernis mat, assouplissant : type du consommable dans le Stock ; un besoin manquant est signalé
  sur les séances décalques, sans bloquer d'étape (10d-1).
- Repère d'un décalque sur la notice : **losange** encre avec le numéro (les pastilles restent rondes).
- Vernis brillant, vernis mat et assouplissant : **besoins génériques** (n'importe quel consommable de ce type en
  stock suffit ; sinon « Assouplissant (au choix) » à acheter). Nécessaires tant qu'il reste un décalque à poser ; le
  vernis mat jusqu'à la fin de l'étape ou du marquage final (choix d'Eric, 30/12/2026).
- Décalque abîmé : remplacer (autre planche), **peindre à la place** (sélecteur de couleurs → besoin de couleur
  ordinaire, peint dans la séance décalques) ou ignorer.

## Technique (relecture du code du 30/12/2026)

- **Signature de l'APK : ne pas changer de clé.** Android refuse une mise à jour signée autrement ; il faudrait
  désinstaller, ce qui efface les données d'Eric. Garder une copie de la clé debug hors du dépôt ; vraie clé
  seulement pour une distribution, ou après un export / import des données.
- `colour_table_screen.dart`, `steps_screen.dart`, `zone_editor.dart` (≈ 1 000 lignes chacun) : à découper le jour
  où on les modifie.
- **Sauvegarde** (lot 18a, détail : `docs/specs_sauvegarde.md`) : tout ou rien, dans un `.zip` ordinaire relu en entier
  (tailles, CRC, `integrity_check`) avant d'être annoncé prêt. Enregistrement par un peu de Kotlin (`MainActivity`) :
  `file_picker` charge tout le fichier en mémoire. Date de la dernière sauvegarde dans `backup_log.json`, hors de la
  base et du `.zip`.
- **Restauration** (lot 18b) : tout est préparé à côté, puis échangé par simples déplacements sous un témoin ; une
  coupure rend l'état d'avant au démarrage, **avant d'ouvrir la base**. Si la réparation échoue, l'appli ne s'ouvre pas
  (elle créerait une base vide). Un seul état d'avant est gardé, jusqu'à ce qu'Eric confirme.
- Vu et laissé tel quel : `renumberSteps` fait deux mises à jour par étape (numéros uniques par maquette) ;
  `hasOwnSteps` s'arrête à la première réponse positive ; les noms de photos ont un compteur en plus de l'heure ;
  l'orientation est fixée dans le manifeste et dans `main.dart`, sans conséquence.

## Après la V1

Technique de peinture, peindre une pièce que la notice ne peint pas, scan des codes-barres (pot et boîte ;
`mobile_scanner` refusé pour l'instant).

## Design

- Charte « Nuancier » pour toute l'appli, **écran Stock = référence** (`docs/screens.md`) : orange réservé à
  l'action principale, sélection en encre (exceptions : rail et liste des séances, trait orange de 3 px), cases « peinte » en vert, pastilles posées décalées avec un trait vers
  la pièce et le code à côté. Reste à passer : `placement_screen` et ses dialogues ; ergonomie de la pose guidée à
  revoir (« un peu bizarre »).
- Pastilles posées de taille fixe à l'écran quand on zoome ; cadres des marques à l'échelle de la page.
- Bandeaux : disparaissent seuls au bout de 6 s, « Annuler » compris ; un seul à la fois, retirés en changeant
  d'entrée du rail.
- Version en bas du rail : « v1.0.0 · N » et date du build (`lib/core/app_info.dart`, `appBuild` + 1 par lot
  livré, reporté dans `pubspec.yaml` ; date par `--dart-define=BUILD_DATE`, « dev » sinon).
- Rail fait maison de 112 px, regroupé par famille : « Maquettes » (En cours, Réserve) puis « Atelier » (Stock,
  Nuancier, Achats, Commandé ; lot 13, avant : « Peintures » et « Catalogue »), Apprentissage et Sauvegarde en bas. Sélection : trait orange de 3 px à gauche, icône et libellé
  blancs. Le groupe s'appelle « Atelier » car le Stock range aussi consommables et décalques ; l'écran
  « Nuancier » est la base des références de peinture (sans lien avec le style « Nuancier » de la charte). Réserve = boîtes pas commencées (« + Maquette » seulement là) ; En cours = en préparation et en cours,
  terminées dans un onglet. « Réserve » (boîtes) ne se confond pas avec le stock (peintures).
