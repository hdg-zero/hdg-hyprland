# Mesurer la session

Deux usages : mesurer l'allumage, la mémoire et la réactivité, ou chercher la cause d'un ralentissement.

## Rapport de mesure

`measure-session.sh` produit un rapport d'environ 30 secondes, sans `sudo` et sans modifier la configuration :

```bash
~/.config/hypr/scripts/measure-session.sh | tee ~/mesure.txt
```

Le lancer deux minutes après un démarrage, puis après quelques heures d'usage : la différence montre ce qui grossit. Le rapport contient des noms de programmes et de services, mais ni titre de fenêtre, ni nom de machine ou d'utilisateur.

| Partie | Ce qu'elle montre |
|:---|:---|
| Versions et écrans | De quoi comparer deux rapports |
| Allumage | Durée de chaque phase (micrologiciel, chargeur, noyau, services) et services qui retardent l'écran de connexion |
| Ouverture de la session | Moment où chaque service démarre après Hyprland, et où la barre est chargée |
| Mémoire | PSS par programme |
| Shell et compositeur | Détail de Quickshell, Hyprland, hyprpaper et hypridle, mémoire graphique comprise |
| Processeur au repos | Consommation pendant 20 s sans toucher à rien |
| Temps de lancement | Temps ajouté à chaque application par `launch-app.sh`, et par `uwsm app` pour comparer |

Pour bien le lire :

- **PSS, pas RSS.** Le PSS répartit la mémoire partagée entre les processus, et ses valeurs s'additionnent. Le RSS la compte entière à chaque fois.
- **« Propre au processus »** est ce que sa fermeture libérerait à coup sûr.
- Une mémoire qui monte puis se stabilise est un cache. Une fuite monte à chaque usage.
- `systemd-analyze blame` liste des durées, pas des retards : un service lent qui ne bloque personne ne coûte rien. Se fier à la chaîne critique.

## Chercher la cause d'un ralentissement

Noter l'heure, le geste déclencheur, et ce qui saccade : le curseur, toutes les fenêtres ou seulement le shell. Comparer ensuite avec une mesure au repos.

**1. Processeur, mémoire ou disque ?** La pression du noyau donne le temps perdu à attendre chacun. `avg10` est une moyenne sur dix secondes.

```bash
watch -n 1 'grep . /proc/pressure/{cpu,memory,io}'
```

**2. Quel programme ?** `btop`, ou, avec le paquet `sysstat` :

```bash
pidstat -u -r -d -G '^(quickshell|Hyprland)$' 1 30
```

**3. Une erreur ?** Chercher à l'heure du ralentissement un avertissement QML répété, une réinitialisation du GPU ou un manque de mémoire.

```bash
quickshell log --tail 100
journalctl --user -b --since '10 minutes ago'
journalctl -k -b --since '10 minutes ago'
```

**4. L'affichage ?** Si aucun programme n'est chargé, vérifier la fréquence appliquée et les erreurs de configuration.

```bash
hyprctl monitors
hyprctl configerrors
```

**5. Le shell est-il en cause ?** L'arrêter, refaire le geste, puis le relancer. La barre et les notifications disparaissent pendant l'essai, pas les fenêtres.

```bash
quickshell kill
uwsm app -t service -- quickshell --no-duplicate
```

Un ralentissement qui disparaît puis revient désigne le shell ou son échange avec Hyprland.
