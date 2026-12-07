Ansible/
├── ansible.cfg
├── site.yml
├── inventory/            # généré par Scripts/Run/{Multipass,Terraform}.sh
│   └── hosts.yml         # groupes: local, cloud
├── group_vars/
│   ├── all.yml           # variables non secrètes
│   └── all/vault.yml     # secrets chiffrés (ou lookup env)
├── host_vars/<host>.yml  # domaine par serveur
└── roles/
    ├── common/           # apt update, paquets de base
    ├── firewall/         # ufw: deny incoming, allow 22/80/443
    ├── docker/           # dépôt officiel Docker, docker-ce + compose plugin, service enabled
    ├── duckdns/          # mise à jour de l'IP + cron
    ├── tls/              # certbot (cloud) / auto-signé (local)
    └── app/              # copie de Docker/, template .env + docker-compose.yml.j2, compose up
