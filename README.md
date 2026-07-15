# Speedtest Deployment

Deploys **LibreSpeed** as a rootless Podman container managed by podman compose. End users open a browser and test their LAN speed — no client installation required.

## Prerequisites

- Podman and podman-compose installed on the server
- An external Podman network named `www` (shared with the reverse proxy)

## Fresh server setup

Run the bootstrap script — it clones the repo, sets up the systemd service, and enables the nightly update timer:

```bash
curl -fsSL https://raw.githubusercontent.com/CollegiumAcademicum/speedtest/main/setup.sh | bash
```

Then create the `.env` file and set a password for the results page:

```bash
cp ~/speedtest/.env.example ~/speedtest/.env
nano ~/speedtest/.env   # set SPEEDTEST_PASSWORD
```

Then pull the image and start:

```bash
cd ~/speedtest && ./start.sh
```

After this the container starts automatically at every boot.

---

## Manual setup (alternative)

### 1. Clone the repo

```bash
git clone https://github.com/CollegiumAcademicum/speedtest.git /srv/containers/www/home/speedtest
ln -s /srv/containers/www/home/speedtest ~/speedtest
cd ~/speedtest
```

### 2. Configure

```bash
cp .env.example .env
nano .env   # set SPEEDTEST_PASSWORD
```

### 3. Install the systemd service

```bash
sudo cp speedtest.service        /etc/systemd/system/
sudo cp speedtest-update.service /etc/systemd/system/
sudo cp speedtest-update.timer   /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable speedtest.service
sudo systemctl enable --now speedtest-update.timer
```

### 4. Start

```bash
./start.sh
```

---

## Reverse proxy

The container listens on port 80 and is attached to the external `www` network. Point your reverse proxy at the container name `speedtest`. Example Caddy snippet:

```
speedtest.example.com {
    reverse_proxy speedtest:80
}
```

---

## Update

Images are pulled and the container is restarted automatically every night at 03:00. To update manually:

```bash
podman compose pull && ./start.sh
```

---

## Directory structure

```
~/speedtest/
├── docker-compose.yaml
├── speedtest.service           # systemd unit (installed by setup.sh)
├── speedtest-update.service    # pulls latest image and restarts
├── speedtest-update.timer      # fires nightly at 03:00
├── .env.example                # copy to .env and fill in SPEEDTEST_PASSWORD
├── setup.sh                    # bootstrap script for fresh servers
├── start.sh
└── stop.sh
```

---

## Common commands

```bash
podman compose logs speedtest    # container logs
podman compose restart speedtest # restart the container
podman compose down              # stop everything
```

---

## Troubleshooting

**Container not reachable from the reverse proxy**

Check the container is on the `www` network:
```bash
podman network inspect www
```

**Port blocked by firewall**
```bash
# Fedora/RHEL
sudo firewall-cmd --add-service=http --permanent && sudo firewall-cmd --reload
# Debian/Ubuntu
sudo ufw allow http
```

**Service not starting at boot**
```bash
sudo systemctl status speedtest.service
journalctl -u speedtest.service
```