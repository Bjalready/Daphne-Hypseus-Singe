Ce script PowerShell est un lanceur graphique (GUI) Windows Forms 100 % portable conçu pour les émulateurs Daphne et Hypseus Singe, avec une prise en charge dédiée du pistolet optique Sinden Lightgun.

1. Architecture & Portabilité

• Sans dépendance fixe : Résout dynamiquement les chemins relatifs à partir du dossier d'exécution ($PSScriptRoot ou processus compilé via PS2EXE).
• Auto-détection : Recherche automatiquement l'exécutable (hypseus.exe ou daphne.exe) ainsi que le fichier de base de données Daphne.xml (compatible arborescence HyperSpin), ou en génère un par défaut avec 18 classiques LaserDisc.
• Nettoyage des logs : Déplace automatiquement hypseus.log dans un sous-dossier .\logs à la fermeture du jeu pour garder le répertoire principal propre.

2. Gestion intelligente des jeux (Daphne VLDP & Singe)

• Analyse du catalogue : Lit les entrées actives (enabled="Yes") du XML et vérifie la présence réelle des framefiles (.txt pointant vers des vidéos .m2v, .ogg, etc.) et des scripts .singe pour afficher leur statut ([OK - VLDP], [OK - SINGE] ou [MANQUANT]).
• Auto-réparation Singe (Repair-SingeScripts) : Corrige à la volée les chemins absolus codés en dur dans les scripts .singe (comme C:\Hyperspin\Games\Daphne\...) en les remplaçant par le chemin portable actuel (tout en créant une sauvegarde .bak).

3. Support Sinden Lightgun & Périphériques

• Bordure blanche en overlay (Show-SindenBorder) : Génère une fenêtre transparente plein écran toujours au premier plan (TopMost) avec un cadre blanc de 18 pixels autour de l'écran, permettant à la caméra infrarouge du Sinden Lightgun de calibrer sa visée même sur les versions d'Hypseus sans bordure native.
• 4 modes de contrôle :
	• Sinden Lightgun : Active l'overlay blanc et mappe les clics souris sur les boutons d'action.
	• Clavier / Stick Arcade : Génère un fichier hypinput.ini propre.
	• Flight Stick : Bascule sur flightkey.ini s'il est présent.
	• Manette (Xpadder) : Lance automatiquement Xpadder.exe avec le profil daphne.xpadderprofile au démarrage et le ferme (/C) à la sortie du jeu.

4. Interface & Exécution asynchrone

• Design personnalisé : Thème sombre avec bandeau rouge Sinden et logo vectoriel dessiné nativement en GDI+ (System.Drawing), évitant tout fichier image externe ou chaîne Base64.
• Console en direct : Exécute l'émulateur de manière asynchrone (ReadLineAsync) pour rediriger la sortie standard ([EMU]) et les erreurs ([ERR]) dans la fenêtre de logs sans figer l'interface.
