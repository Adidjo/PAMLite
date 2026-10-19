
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








```shell

````


```shell

````
