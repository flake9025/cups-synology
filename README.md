# Serveur CUPS pour Synology DS218+

Ce projet partage une Brother HL-L2310D au moyen de CUPS. Par défaut, le NAS
utilise le relais TP-Link à `192.168.1.18:9100` et écoute sur
`192.168.1.200:631`. L'interface d'administration est celle de CUPS.

Le pilote choisi automatiquement est **Brother HL-L2300D series, brlaser**.
Son fonctionnement avec la HL-L2310D a été
[signalé par des utilisateurs](https://github.com/pdewacht/brlaser/issues/79)
et vérifié avec l'imprimante et le relais indiqués ci-dessus.

## Installation sur le NAS

Copier les fichiers dans un nouveau dossier `/volume1/docker/cups`. Depuis ce
dossier, dans un terminal SSH sur le NAS :

```sh
umask 077
if [ ! -e .env ]; then
  printf 'CUPS_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 24)" > .env
fi
chmod 600 .env
sudo /usr/local/bin/docker compose up -d --build
sudo /usr/local/bin/docker compose ps
sudo /usr/local/bin/docker compose logs --tail=50 cups
```

Le mot de passe est généré sur le NAS. Pour le consulter localement dans votre
terminal, exécutez `cat .env` ; ne le communiquez pas. Le compte CUPS est
`cupsadmin`. Le fichier `.env` et les informations du conteneur sont
accessibles aux administrateurs Docker du NAS.

Ouvrir `https://192.168.1.200:631/admin` depuis le réseau local. Le certificat
auto-signé de CUPS peut provoquer un avertissement dans le navigateur.
Lancer une page de test depuis **Imprimantes > Brother_HL2310D > Maintenance**.
La connexion au port 9100 du relais a été vérifiée depuis le PC, mais cela ne
garantit pas qu'une page sera imprimée. Une page de test a été imprimée avec
le relais et la Brother utilisés ici.

Les volumes Docker `cups-config` et `cups-spool` conservent la configuration et
les travaux en attente. Éviter `docker compose down -v`, qui les supprimerait.
Pour les réglages persistants, utiliser l'interface CUPS ; le fichier
`cupsd.conf` fourni sert à initialiser un nouveau volume.

## Découverte sur Android et iOS

Connecter le téléphone au même réseau que le NAS. Pour activer la découverte,
le fichier `brother-cups.service` peut être installé dans
`/etc/avahi/services/` sur le NAS, si son service Avahi est actif :

```sh
sudo install -m 644 brother-cups.service /etc/avahi/services/brother-cups.service
```

Cette opération modifie la configuration Bonjour du NAS, pas celle du
conteneur. Vérifier qu'aucun fichier du même nom n'existe avant l'installation.
Le fichier référence la file et le port actuels ; il faut l'adapter si leur nom
ou leur port change. Il peut aussi être nécessaire de le réinstaller après une
mise à jour de DSM. L'annonce reste présente même si CUPS est arrêté.

Sur Android, activer le service d'impression par défaut : l'imprimante
`Brother HL-L2310D @ NAS` est détectée sur le réseau. Si nécessaire,
[UniversalPrint](https://play.google.com/store/apps/details?id=net.xnano.android.universalprint)
prend aussi en charge CUPS et l'ajout IPP manuel :

```text
ipp://192.168.1.200:631/printers/Brother_HL2310D
```

Sur iOS, se connecter au même Wi-Fi, ouvrir un document et choisir **Partager >
Imprimer > Imprimante**, puis sélectionner `Brother HL-L2310D @ NAS`. Une page
a été imprimée depuis iOS avec cette configuration. Si la découverte échoue,
vérifier que le Wi-Fi n'isole pas les clients et que le pare-feu DSM autorise
mDNS (UDP 5353) et IPP (TCP 631) sur le réseau local.

## USB direct ou autre relais

Pour l'USB, DSM doit exposer l'imprimante au conteneur. Vérifier la présence de
`/dev/bus/usb` sur le NAS avant de décommenter `devices` dans Compose, puis
identifier l'URI avec `sudo /usr/local/bin/docker compose exec cups lpinfo -v`.
La prise en charge USB dépend du noyau et de DSM ; elle n'a pas été testée.

Pour changer l'URI ou le pilote d'une imprimante existante, utiliser
**Administration > Modifier l'imprimante** dans CUPS. Les variables
`PRINTER_URI` et `PRINTER_MODEL` ne sont appliquées qu'à sa création initiale.
Pour le TP-Link, l'URI LPD alternative est `lpd://192.168.1.18/lp1`.

## Sécurité

L'impression IPP est ouverte sans mot de passe aux machines pouvant atteindre le
port 631 ; les opérations d'administration nécessitent une authentification.
Ne pas exposer ce port sur Internet : limiter son accès au réseau local de
confiance avec le pare-feu DSM et utiliser un VPN si nécessaire. Les documents
envoyés en IPP non chiffré et le trafic brut vers le relais ne sont pas chiffrés.
Le port est lié à `192.168.1.200` : adapter Compose si l'adresse du NAS change.
