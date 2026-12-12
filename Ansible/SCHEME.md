
```
Ansible/
├── ansible.cfg
├── site.yml
├── vault.example.yml     # format de Secrets/vault.yml (ansible-vault)
├── inventory/
│   ├── hosts.example.yml # format de référence
│   └── hosts.yml         # généré par write_inventory (gitignoré)
├── group_vars/
│   ├── all.yml           # variables communes (non secrètes)
│   ├── local.yml         # Multipass : TLS auto-signé, pas de DuckDNS
│   └── cloud.yml         # Google Cloud : Let's Encrypt, DuckDNS
└── roles/
    ├── common/           # cache apt, paquets de base
    ├── ssh/              # durcissement sshd
    ├── firewall/         # ufw : limit 22, allow 80/443, deny le reste
    ├── docker/           # dépôt officiel Docker, docker-ce + compose plugin
    ├── duckdns/          # mise à jour de l'IP + cron
    ├── tls/              # certbot (cloud) / auto-signé (local)
    └── app/              # .env, docker-compose.yml, nginx, compose up, wp-cli
```
