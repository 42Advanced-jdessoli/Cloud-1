# Cloud-1


Nous avons choisi Google Cloud car dans le milieu professionnel c'est celui qui est le plus utilisé


Voici la structure que l'on va utiliser dans le projet :

```text
cloud-1/
├── README.md
├── RESUME_CLOUD_1.md
├── en.subject.pdf
│
├── ansible.cfg
├── deploy.yml                         # playbook principal
├── requirements.yml                   # collections éventuelles
│
├── inventories/
│   ├── staging/
│   │   ├── hosts.ini
│   │   └── group_vars/
│   │       └── all.yml
│   └── production/
│       ├── hosts.ini
│       └── group_vars/
│           └── all/
│               ├── vars.yml
│               └── vault.yml          # chiffré, jamais en clair
│
├── roles/
│   ├── common/
│   │   ├── tasks/main.yml             # paquets, utilisateurs, SSH
│   │   └── handlers/main.yml
│   ├── firewall/
│   │   └── tasks/main.yml             # seulement 22, 80, 443
│   ├── docker/
│   │   ├── tasks/main.yml             # Docker + Compose
│   │   └── handlers/main.yml
│   ├── application/
│   │   ├── tasks/main.yml             # dossiers, secrets, déploiement
│   │   ├── templates/
│   │   │   ├── docker-compose.yml.j2
│   │   │   └── .env.j2
│   │   └── handlers/main.yml
│   └── tls/
│       ├── tasks/main.yml             # certificat / renouvellement
│       └── templates/
│
├── docker/
│   ├── wordpress/
│   │   └── Dockerfile                  # seulement si l'image officielle ne suffit pas
│   └── nginx/
│       ├── Dockerfile
│       └── conf.d/default.conf
│
├── scripts/
│   ├── deploy.sh                       # raccourci contrôlé
│   ├── smoke-test.sh                   # vérifications HTTP/HTTPS
│   └── backup.sh                       # optionnel mais recommandé
│
└── .gitignore
```