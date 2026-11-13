
# PAMLite

1. Ubuntu Server 24.04 installieren auf eurem Guacamole-Rechner, mit fester IP und OpenSSH aktivieren.

2. Script in die Downloads laden ,,install-guacamole.sh'':

3. Per SSH verbinden und das System aktualisieren:
```shell
ssh sysadmin@<server-ip>
````

4. Dann
```shell
do apt update && sudo apt full-upgrade -y && sudo reboot
````

5. Skript auf den Server kopieren (vom eigenen PC aus):
```shell
scp install-guacamole.sh sysadmin@<server-ip>:
````

6. Wieder SSH Verbindung:
```shell
ssh sysadmin@<server-ip>
````

7. Skript starten:
```shell
sudo TARGET_HOST=none bash install-guacamole.sh
````

8. Zugangsdaten holen und Till und Adrijan geben:
```shell
sudo cat /root/guacamole-zugangsdaten.txt
````

9. Testen: Im Browser http://<server-ip>:8080 öffnen, anmelden und ein neues Passwort setzen.
<img width="213" height="241" alt="image" src="https://github.com/user-attachments/assets/4c986c0e-0403-4a36-89dd-96a9d9f22aa9" />

## Login Design
10. Datei in die Dowonloads laden: ,,pamlite-branding.jar''

11. Nun auf dem eigenen Rechner 
```cmd
scp pamlite-branding.jar sysadmin@192.168.10.20:
ssh sysadmin@192.168.10.20
````
12. Nun auf Ubuntu
```shell
sudo mv ~/pamlite-branding.jar /opt/guacamole/home/extensions/
sudo chmod 644 /opt/guacamole/home/extensions/pamlite-branding.jar
cd /opt/guacamole && sudo docker compose restart guacamole
````
<img width="425" height="457" alt="image" src="https://github.com/user-attachments/assets/c418b6b9-9e7b-47e6-beaf-8cfb68c5fdba" />




# Firewall Regel

#### Virtual IP (Policy & Objects → Virtual IPs → Create New):

- Name: VIP_Guacamole
- Interface: WAN (port5)
- External IP address: 130.82.229.5
- Mapped IP address: 192.168.10.20
- Port Forwarding: ein, Protocol TCP, External service port 8080, Map to port 8080

#### Policy (wie in der letzten Nachricht):

- Incoming WAN (port5) → Outgoing VLAN10
- Source: Servernetz
- Destination: VIP_Guacamole
- Service: Guacamole-8080
- ACCEPT, NAT aus, Log All Sessions

Aufruf aus dem Servernetz: http://130.82.229.5:8080


# MFA aktivierung
> Das muss auf dem Apache Guacamole Ubuntu Server ausgeführt werden:
```sh
#!/usr/bin/env bash
# =============================================================================
#  enable-mfa.sh – Aktiviert MFA (TOTP) für pamlite / Apache Guacamole
#  Aufruf: sudo bash enable-mfa.sh
# =============================================================================
set -Eeuo pipefail

INSTALL_DIR="/opt/guacamole"
COMPOSE="${INSTALL_DIR}/docker-compose.yml"
ISSUER="pamlite"
WEB_PORT="8080"

C_GREEN=$'\e[1;32m'; C_YELLOW=$'\e[1;33m'; C_RED=$'\e[1;31m'; C_BLUE=$'\e[1;34m'; C_OFF=$'\e[0m'
step() { echo; echo "${C_BLUE}==> $*${C_OFF}"; }
ok()   { echo "${C_GREEN}    ✔ $*${C_OFF}"; }
warn() { echo "${C_YELLOW}    ⚠ $*${C_OFF}"; }
die()  { echo "${C_RED}    ✖ $*${C_OFF}" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Bitte mit sudo ausführen: sudo bash $0"
[[ -f "$COMPOSE" ]] || die "${COMPOSE} nicht gefunden."
cd "$INSTALL_DIR"

step "Docker-Compose-Datei anpassen"
if grep -q 'TOTP_ENABLED' "$COMPOSE"; then
  ok "MFA ist bereits eingetragen – nichts zu ändern"
else
  grep -q '^      WEBAPP_CONTEXT: ROOT' "$COMPOSE" \
    || die "Zeile 'WEBAPP_CONTEXT: ROOT' im Guacamole-Block nicht gefunden. Datei bitte prüfen."
  BACKUP="${COMPOSE}.bak-$(date +%F_%H%M%S)"
  cp -a "$COMPOSE" "$BACKUP"
  ok "Sicherung: ${BACKUP}"

  sed -i "s|^      WEBAPP_CONTEXT: ROOT\$|&\n      TOTP_ENABLED: \"true\"\n      TOTP_ISSUER: \"${ISSUER}\"|" "$COMPOSE"

  if ! docker compose config -q 2>/dev/null; then
    cp -a "$BACKUP" "$COMPOSE"
    die "Die geänderte Datei ist ungültig. Alte Version wurde wiederhergestellt."
  fi
  ok "TOTP_ENABLED und TOTP_ISSUER eingetragen"
fi

step "Uhrzeit prüfen (MFA-Codes sind zeitabhängig)"
if [[ "$(timedatectl show -p NTPSynchronized --value)" == "yes" ]]; then
  ok "Uhr ist synchronisiert"
else
  timedatectl set-ntp true || true
  warn "Uhr war nicht synchronisiert. NTP wurde eingeschaltet – mit 'timedatectl' kontrollieren."
fi

step "Guacamole neu starten"
docker compose up -d
for i in $(seq 1 60); do
  curl -fsS -o /dev/null "http://localhost:${WEB_PORT}/" && break
  [[ $i -eq 60 ]] && die "Weboberfläche antwortet nicht. Siehe: sudo docker compose logs guacamole"
  sleep 2
done
ok "Weboberfläche erreichbar"

step "MFA-Erweiterung prüfen"
sleep 3
if docker compose logs guacamole 2>/dev/null | grep -i "totp" | grep -ci "loaded" >/dev/null; then
  ok "TOTP-Erweiterung geladen"
else
  warn "Keine Bestätigung im Log gefunden. Prüfen mit: sudo docker compose logs guacamole | grep -i totp"
fi

echo
echo "${C_GREEN}==============================================================${C_OFF}"
echo "${C_GREEN}  MFA ist aktiv.${C_OFF}"
echo "${C_GREEN}==============================================================${C_OFF}"
echo "  Beim nächsten Login erscheint nach dem Passwort ein QR-Code."
echo "  Mit einer Authenticator-App scannen, 6-stelligen Code eingeben."
echo "  Eintrag in der App: ${ISSUER}"
echo
echo "  Erst EINEN Admin einrichten und testen, dann den zweiten."
echo "  Handy verloren: anderer Admin → Einstellungen → Benutzer →"
echo "  Konto öffnen → Häkchen der bestätigten TOTP-Registrierung entfernen."
````
