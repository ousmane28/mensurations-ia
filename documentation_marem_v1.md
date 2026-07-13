# Documentation technique — Marem v1

> Fonctionnement de bout en bout du système de prise de mensurations corporelles Marem, de la capture photo à la mesure affichée.

---

## 1. Contexte et objectif

Marem est une application mobile de mensuration corporelle destinée à la couture et à la confection sur mesure. Un client prend deux photos de lui-même (une de face, une de profil), renseigne sa taille réelle en centimètres, et l'application lui retourne un jeu de mensurations corporelles exploitables par un tailleur : largeur d'épaules, tour de hanches, tour de fesses, tour de taille, tour de ventre, longueur de bras, longueur de jambe.

Le problème que Marem cherche à résoudre est concret et local : dans le circuit de la couture sur mesure en Afrique de l'Ouest, la prise de mensurations exige aujourd'hui un déplacement physique chez le tailleur, muni d'un mètre-ruban, ou une auto-mesure approximative communiquée par téléphone. Marem propose une troisième voie : une estimation automatique à partir de deux photos, accessible à distance, que le client peut ensuite transmettre numériquement au tailleur de son choix.

Le projet a trois utilisateurs distincts. Le client prend ses mesures et les envoie à un tailleur. Le tailleur reçoit les mesures de ses clients et peut les consulter ou les télécharger en PDF. L'administrateur supervise les comptes de la plateforme.

Cette version 1 privilégie un pipeline simple, rapide à mettre en œuvre et entièrement démontrable, au prix d'hypothèses fortes sur les conditions de prise de vue (voir section 6). C'est un choix assumé de MVP (Minimum Viable Product) : prouver la chaîne complète — capture, calcul, restitution, partage — avant d'investir dans la précision du modèle de mesure lui-même. La section 7 documente la V2 déjà planifiée, qui lève précisément ces hypothèses.

---

## 2. Vue d'ensemble du système

Marem v1 repose sur trois composants qui communiquent entre eux, pensés pour tourner entièrement en local sur la machine de démonstration, sans dépendance à un service en ligne.

Le premier composant est l'**application mobile**, écrite en Flutter, qui constitue l'unique point de contact avec l'utilisateur. Elle gère l'inscription, la connexion, la capture ou l'import des photos, l'affichage des résultats, la génération de PDF, le partage, et l'espace propre à chaque rôle (client, tailleur, administrateur).

Le deuxième composant est le **backend d'analyse**, un service Flask minimal dont l'unique responsabilité est de recevoir deux photos et une taille, et de retourner un jeu de mensurations calculées. Ce backend est volontairement sans état (*stateless*) : il ne connaît rien des utilisateurs, ne conserve aucune photo, ne garde aucun historique. Chaque appel est indépendant.

Le troisième composant n'est pas un service séparé mais une **couche de stockage local**, intégrée à l'application mobile elle-même. Les comptes utilisateurs, l'historique des mesures et les partages vers un tailleur sont enregistrés directement sur l'appareil de l'utilisateur, sans transiter par un serveur central.

Ce choix d'architecture — un backend d'analyse sans état, une persistance entièrement côté client — découle directement des contraintes du contexte de démonstration académique : pas de serveur à maintenir en ligne, pas de base de données à administrer à distance, un fonctionnement garanti même sans connexion internet une fois l'application installée. Il a aussi une conséquence qu'il faut assumer et documenter dans le mémoire : deux utilisateurs sur deux appareils différents ne partagent des données que s'ils utilisent le même exemplaire local de l'application, ou si le backend d'analyse tourne sur une machine accessible aux deux sur le même réseau.

---

## 3. Le parcours utilisateur, de bout en bout

### 3.1 Inscription et identification

L'identifiant de connexion choisi pour Marem n'est pas l'adresse email, habituelle dans la plupart des applications, mais le **numéro de téléphone**. Ce choix reflète une réalité d'usage : dans le contexte visé, le numéro de téléphone est l'identifiant universellement possédé et mémorisé, alors que l'adresse email l'est beaucoup moins. Le numéro est contraint à neuf chiffres exactement, saisie filtrée en temps réel pour n'accepter que des caractères numériques.

Pour le rôle tailleur, le numéro de téléphone joue un second rôle : celui d'identifiant de vérification. Un tailleur inscrit avec un numéro valide est marqué comme *vérifié* dans l'interface, ce badge étant la seule garantie offerte au client qu'il envoie ses mesures à un professionnel identifiable et joignable, et non à un compte anonyme.

### 3.2 Capture des photos et saisie de la taille

Le client fournit deux photographies de lui-même, une de face et une de profil, prises en pied, sur fond si possible uni, dans une position debout avec les bras légèrement écartés du corps. Il saisit également sa taille réelle en centimètres, bornée entre 100 et 230 cm.

Ces deux photos et cette taille sont les seules données d'entrée du système de mesure. Aucune autre information (âge, genre, poids) n'est demandée en v1 : le pipeline de calcul ne s'appuie que sur la géométrie visible dans l'image de face, calibrée par la taille réelle.

### 3.3 L'écran d'analyse

Le temps de calcul réel (de l'ordre de la seconde) est volontairement habillé d'un écran d'analyse qui affiche une série d'étapes textuelles simulées (détection de la silhouette, calibration, calcul des mensurations) sur une durée minimale fixée à environ quatre secondes. Ce choix relève de l'expérience utilisateur plutôt que de la technique : il donne au processus une consistance perçue, cohérente avec l'attente d'un utilisateur habitué à ce qu'une analyse par intelligence artificielle prenne un temps visible. Le calcul sous-jacent, lui, est presque instantané.

### 3.4 Restitution des résultats

Les mensurations calculées sont présentées sous forme de liste, chacune associée à une icône et une valeur en centimètres. Depuis cet écran, le client dispose de quatre actions : copier le texte des mensurations dans le presse-papiers, générer un PDF récapitulatif, partager le résultat via les mécanismes natifs de partage du téléphone (SMS, WhatsApp, etc.), ou l'envoyer directement à un tailleur identifié sur la plateforme.

### 3.5 Le partage vers un tailleur

C'est la fonctionnalité qui referme la boucle entre client et tailleur. Le client ouvre un champ de recherche et tape un nom ou un numéro de téléphone ; à chaque caractère saisi, la liste des tailleurs correspondants se met à jour immédiatement — une recherche par préfixe côté application, sans latence réseau puisque les données sont locales. Le client sélectionne le tailleur voulu dans les suggestions, ce qui associe la mesure à ce tailleur dans le stockage local.

### 3.6 Le tableau de bord tailleur

Un utilisateur connecté avec le rôle tailleur voit la liste des mesures qui lui ont été envoyées, avec le nom et le numéro du client associé. Il peut ouvrir le détail de chaque mesure et en télécharger le PDF, geste pensé pour un usage d'atelier où le tailleur veut une trace papier ou un fichier facilement transférable.

### 3.7 Le panneau administrateur

Un compte administrateur, créé automatiquement au premier lancement de l'application, donne accès à la liste de tous les utilisateurs inscrits (clients et tailleurs), avec la possibilité d'en supprimer un, ce qui efface en cascade son historique de mesures.

---

## 4. Le cœur du système : du pixel à la mensuration

### 4.1 Détection de la silhouette

La photo de face, une fois transmise au backend, est décodée puis passée dans **MediaPipe Pose**, un modèle de détection de points clés du corps humain (*landmarks*) publié par Google, capable d'identifier en temps réel la position de plusieurs dizaines d'articulations sur une image. Marem v1 n'exploite qu'un sous-ensemble ciblé de ces points : les épaules gauche et droite, la hanche gauche et droite, le poignet gauche, et la cheville gauche.

Si MediaPipe ne parvient pas à détecter ces points — photo trop sombre, corps partiellement hors cadre, arrière-plan trop chargé — le système retourne une erreur explicite invitant l'utilisateur à reprendre la photo dans de meilleures conditions, plutôt que de produire un résultat silencieusement faux.

### 4.2 Calibration : du pixel au centimètre

Les positions des points détectés sont exprimées en pixels, une unité qui ne dit rien de la taille réelle sans référence. Marem v1 établit cette référence par une règle de proportion directe : on mesure en pixels la distance entre l'épaule gauche et la cheville gauche, distance que l'on assimile à une fraction connue de la hauteur totale de la personne. Le rapport entre la taille réelle déclarée (en cm) et cette distance en pixels donne un facteur d'échelle, appliqué ensuite à toute autre distance mesurée sur la même image.

Cette calibration est la pierre angulaire du système : toute son exactitude en dépend directement, et toute erreur de détection sur les points épaule ou cheville se propage à l'ensemble des mesures.

### 4.3 Le calcul des mensurations

À partir des points détectés et du facteur d'échelle, deux mesures sont extraites directement par géométrie sur l'image : la largeur d'épaules (distance entre les deux points d'épaule) et le tour de hanches (distance entre les deux points de hanche), converties en centimètres via le facteur de calibration. La longueur de bras (épaule à poignet) et la longueur de jambe (hanche à cheville) sont obtenues de la même façon, par simple distance euclidienne entre deux points détectés.

Les mesures de circonférence — tour de fesses, tour de taille, tour de ventre — ne sont en revanche pas des distances directement observables sur une photo de face : un tour de hanches ou de taille est une mesure qui contourne le corps, invisible depuis un seul point de vue. Marem v1 les obtient par une chaîne de **ratios anthropométriques fixes**, calibrés empiriquement, qui dérivent chaque mesure de circonférence de la largeur de hanches mesurée : le tour de fesses vaut la largeur de hanches multipliée par un facteur d'environ 1,08, le tour de taille vaut la largeur de hanches multipliée par environ 0,75, et le tour de ventre vaut ce tour de taille multiplié par environ 1,05.

C'est une simplification assumée. Ces coefficients représentent une morphologie moyenne et ne s'ajustent ni au genre, ni à la corpulence réelle, ni à la répartition individuelle de la masse corporelle. Deux personnes de largeur de hanches identique mais de silhouettes très différentes reçoivent, en v1, des tours de taille identiques. C'est précisément la limite que la V2 (section 7) est conçue pour lever.

### 4.4 Restitution et absence de persistance

Le résultat — un dictionnaire associant chaque mensuration à sa valeur en centimètres, arrondie au dixième — est renvoyé par le backend et affiché côté application, qui l'enregistre dans son propre stockage local. Le backend, de son côté, ne conserve ni les photos reçues ni le résultat calculé : chaque requête est traitée puis oubliée, ce qui simplifie considérablement les questions de confidentialité et de gestion de données personnelles sensibles (photographies de personnes) pour cette version.

---

## 5. Architecture logicielle

L'application mobile suit une architecture MVVM (Model-View-ViewModel) simplifiée. Les modèles décrivent les entités du domaine (utilisateur, mesure). Les ViewModels orchestrent la logique métier — inscription, connexion, lancement d'une analyse, recherche de tailleur — en s'appuyant sur deux services : un client HTTP dédié à l'appel du backend d'analyse, et une couche de persistance locale qui lit et écrit dans le stockage propre à l'appareil. Les écrans (Views) restent délibérément dépourvus de logique : ils affichent l'état exposé par les ViewModels et relaient les interactions de l'utilisateur.

Le backend, côté serveur, est un service Flask à deux routes : une route de vérification de disponibilité, et une route d'analyse qui encapsule l'appel à MediaPipe et au module de calcul des mensurations. Ce module de calcul est lui-même isolé du reste du backend, ce qui permet en théorie de le faire évoluer — ou de le remplacer entièrement, comme le prévoit la V2 — sans toucher à la couche HTTP qui l'expose.

---

## 6. Limites connues de la version 1

La principale limite, et celle qui motive directement la V2, est la **sensibilité au vêtement**. Le pipeline v1 mesure ce que la photo montre : si la personne porte un vêtement ample (boubou, kaftan), le contour visible n'est plus celui du corps mais celui du tissu, et les mesures de circonférence dérivées de la largeur de hanches héritent de cette distorsion. Le système suppose implicitement un vêtement proche du corps ou une pose dégageant suffisamment la silhouette réelle.

La deuxième limite est la **rigidité des ratios anthropométriques**. Les coefficients utilisés pour dériver les tours de fesses, de taille et de ventre à partir de la largeur de hanches sont fixes, non ajustés à l'individu au-delà de sa largeur de hanches mesurée. Ils ne capturent aucune variation de morphologie indépendante de cette seule dimension.

La troisième limite est la **dépendance à deux points de calibration**. Toute la conversion pixel-vers-centimètre repose sur la distance épaule-cheville détectée sur une seule photo ; une erreur de détection sur l'un de ces deux points, ou une pose qui fausse cette distance (jambe fléchie, épaule voûtée), affecte proportionnellement l'ensemble des mesures dérivées.

Enfin, l'architecture sans état et sans base de données partagée, choisie pour la simplicité de déploiement, signifie que la fonctionnalité de partage client-tailleur ne fonctionne réellement qu'entre utilisateurs d'un même exemplaire d'application ou d'un même réseau local — une limite d'usage plus que de méthode, mais qu'il convient de mentionner comme un choix d'ingénierie du MVP plutôt qu'un objectif final.

---

## 7. Perspective : la version 2

La version 2, déjà documentée et planifiée en détail dans un document technique séparé, répond directement aux limites identifiées en section 6, avec un changement de paradigme explicite : passer d'une mesure géométrique de la silhouette visible à une inférence statistique de la forme du corps sous le vêtement.

Le principe central de la V2 est d'abandonner l'extraction de mesures par distances directes entre points détectés (l'approche de la v1) au profit d'un modèle de corps paramétrique appris, **SMPL/SMPL-X**, dont les paramètres de forme sont estimés par un réseau de neurones — la famille **4DHumans / HMR 2.0**, basée sur un Vision Transformer — entraîné spécifiquement pour reconnaître la morphologie sous des vêtements amples typiques de la région (boubou, kaftan, grand boubou, agbada, bazin), absents des jeux de données publics existants. Le réseau est fine-tuné en deux temps : d'abord sur un corpus synthétique généré spécifiquement pour ces vêtements, puis sur des données réelles collectées sur le terrain et pseudo-annotées par optimisation à partir de mesures au ruban prises par des tailleurs professionnels.

Un point de méthode central de la V2 mérite d'être mis en avant dans un mémoire, car il constitue une contribution originale par rapport à la littérature existante : la **contrainte d'invariance vestimentaire**. Chaque sujet du corpus de collecte est photographié à la fois en vêtement moulant et en vêtement ample. Comme il s'agit du même corps, ses paramètres de forme doivent être strictement identiques dans les deux cas ; cette égalité est imposée comme terme de perte pendant l'entraînement, forçant le réseau à apprendre à ignorer le vêtement pour n'extraire que la morphologie sous-jacente — exactement la limite que la v1 ne pouvait pas franchir avec une simple mesure géométrique.

La V2 conserve de la v1 le même principe de calibration par la taille réelle déclarée par l'utilisateur, mais l'applique non plus à une distance ponctuelle sur l'image, mais à la hauteur totale d'un maillage 3D généré en pose neutre — une calibration plus stable, indépendante de la posture exacte de la photo source. Elle conserve également la séparation entre mesures stables (dépendant de la structure osseuse : épaules, bras, jambes) et mesures instables (dépendant des tissus mous : tours de poitrine, taille, hanches), une distinction déjà pressentie en v1 à travers le traitement différencié entre distances directes et ratios dérivés, mais que la V2 formalise et exploite explicitement pour orienter l'effort d'entraînement.

Sur le plan infrastructurel, la V2 introduit une séparation entre une machine de développement locale, pour l'itération rapide et les tâches légères, et un cluster de calcul GPU distant, pour l'entraînement du réseau et la génération du corpus synthétique — une nécessité que la v1 n'avait pas, puisqu'elle ne comportait aucune phase d'apprentissage.

Le mémoire peut ainsi présenter la V1 comme une démonstration de faisabilité de bout en bout — de la capture photo à la restitution au tailleur, en passant par la gestion des comptes et le partage — et la V2 comme la réponse méthodologique ciblée à la limite technique la plus structurante identifiée à l'issue de cette première version : la nécessité de mesurer le corps, et non le vêtement qui le recouvre.
