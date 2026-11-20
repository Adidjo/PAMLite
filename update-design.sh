#!/usr/bin/env bash
# =============================================================================
#  update-design.sh – pamlite Design v6.2 in Guacamole einspielen
#  Behält das Login-Design, ersetzt das Design nach dem Login,
#  startet Guacamole neu und stellt bei einem Fehler die alte Version wieder her.
#  Aufruf: sudo bash update-design.sh
# =============================================================================
set -Eeuo pipefail
INSTALL_DIR="/opt/guacamole"
JAR="${INSTALL_DIR}/home/extensions/pamlite-branding.jar"
BACKUP="${INSTALL_DIR}/pamlite-branding.jar.bak-$(date +%F_%H%M%S)"

C_GREEN=$'\e[1;32m'; C_YELLOW=$'\e[1;33m'; C_RED=$'\e[1;31m'; C_OFF=$'\e[0m'
[[ $EUID -eq 0 ]] || { echo "${C_RED}Bitte mit sudo ausführen: sudo bash $0${C_OFF}"; exit 1; }
[[ -f "$JAR" ]]   || { echo "${C_RED}${JAR} fehlt – zuerst sudo bash fix-pamlite.sh ausführen.${C_OFF}"; exit 1; }

wait_for_web() {
  for _ in $(seq 1 45); do
    [[ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://localhost:8080/)" == "200" ]] && return 0
    sleep 2
  done
  return 1
}

cp -a "$JAR" "$BACKUP"
echo "Sicherung: $BACKUP"
CSS_FILE="$(mktemp)"; trap 'rm -f "$CSS_FILE"' EXIT

cat > "$CSS_FILE" <<'CSS'
/* =====================================================================
   Nach dem Login – pamlite Design v6
   ===================================================================== */
:root {
  --pl-900:#0b2410; --pl-800:#123a18; --pl-700:#1c5e20; --pl-600:#2a7a31;
  --pl-500:#419b44; --pl-400:#2dc75c; --pl-100:#e6f6ea; --pl-50:#f3faf5;
  --pl-bg:#f4f6f5; --pl-card:#ffffff; --pl-text:#122016; --pl-muted:#64746a;
  --pl-line:#e3e9e5;
  --pl-shadow:0 1px 2px rgba(10,30,15,.05),0 8px 24px rgba(10,30,15,.07);
  --pl-shadow-lg:0 2px 6px rgba(10,30,15,.06),0 22px 48px rgba(10,40,18,.16);
  --pl-font:"Segoe UI Variable Display","Segoe UI",system-ui,-apple-system,"Helvetica Neue",Arial,sans-serif;
}
@keyframes pl-rise { from { opacity:0; transform:translateY(10px); } to { opacity:1; transform:none; } }

.login-ui { z-index:10000 !important; }

/* ---------- Grundfläche mit dunkelgrünem Kopfbereich ---------- */
body {
  background:
    radial-gradient(700px 320px at 88% -60px, rgba(45,199,92,.35), transparent 70%),
    radial-gradient(600px 300px at 10% 0, rgba(65,155,68,.25), transparent 70%),
    linear-gradient(160deg, var(--pl-900) 0%, var(--pl-800) 45%, var(--pl-700) 100%) top / 100% 330px no-repeat,
    var(--pl-bg) !important;
  color: var(--pl-text) !important;
  font-family: var(--pl-font) !important;
  -webkit-font-smoothing: antialiased;
  min-height: 100vh;
}

/* Titel im Kopfbereich */
body::before {
  content: "Privileged Access Gateway";
  display: block;
  padding: 108px 2.75rem 8px 2.75rem;
  color: #ffffff;
  font-size: 2rem;
  font-weight: 700;
  letter-spacing: -.02em;
  line-height: 1.5;
}
/* Logo-Plakette oben links */
body::after {
  content: "";
  position: absolute;
  top: 22px; left: 2.75rem;
  width: 148px; height: 46px;
  border-radius: 12px;
  background: #ffffff url('app/ext/pamlite-branding/images/logo.png') no-repeat center / auto 26px;
  box-shadow: 0 6px 20px rgba(0,0,0,.18);
  z-index: 5;
}

/* Nicht in der RDP-Sitzung anzeigen */
body:has(.client-view), body:has(guac-client) { background: #000 !important; }
body:has(.client-view)::before, body:has(guac-client)::before,
body:has(.client-view)::after,  body:has(guac-client)::after { display: none !important; }

/* ---------- Benutzermenü oben rechts (Glas-Optik) ---------- */
body:not(:has(.client-view)):not(:has(guac-client)) .header .user-menu {
  position: absolute !important; top: 24px; right: 2.75rem; z-index: 6;
}
body:not(:has(.client-view)):not(:has(guac-client)) .user-menu .menu-dropdown {
  background-color: rgba(255,255,255,.10) !important;
  border: 1px solid rgba(255,255,255,.28) !important;
  border-radius: 999px !important;
  backdrop-filter: blur(10px);
  box-shadow: none !important;
  transition: background-color .15s ease;
}
body:not(:has(.client-view)):not(:has(guac-client)) .user-menu .menu-dropdown:hover {
  background-color: rgba(255,255,255,.20) !important;
}
body:not(:has(.client-view)):not(:has(guac-client)) .user-menu .menu-dropdown .menu-title {
  color: #ffffff !important; font-weight: 600 !important;
  padding: .55em 2.3em .55em 2.5em !important;
}
.menu-dropdown .menu-contents {
  margin-top: 10px !important;
  background-color: #fff !important;
  border: 1px solid var(--pl-line) !important;
  border-radius: 14px !important;
  box-shadow: var(--pl-shadow-lg) !important;
  overflow: hidden; padding: 6px !important;
}
.menu-dropdown .menu-contents li a {
  color: var(--pl-text) !important; border-radius: 9px;
  padding: .6em 1em .6em 2.7em !important;
  background-position: .85em center !important;
}
.menu-dropdown .menu-contents li a:hover {
  background-color: var(--pl-100) !important; color: var(--pl-700) !important;
}

/* ---------- Abschnitts-Überschriften ---------- */
.header {
  background: transparent !important; border: none !important; box-shadow: none !important;
  padding: 1.75rem 2.75rem .9rem 2.75rem !important;
  display: flex; align-items: center; justify-content: space-between;
}
.header h2 {
  margin: 0 !important; color: rgba(255,255,255,.75) !important;
  font-size: .8rem !important; font-weight: 700 !important;
  text-transform: uppercase !important; letter-spacing: .14em !important;
}
/* Überschriften unterhalb des Kopfbereichs dunkel */
.recent-connections + .header h2,
.page-list ~ .header h2,
.settings .header h2 {
  color: var(--pl-muted) !important;
}

/* ---------- Suchfeld ---------- */
.filter input, input.search-string {
  min-width: 18rem;
  border: 1px solid var(--pl-line) !important;
  border-radius: 12px !important;
  padding: .7em 1em .7em 2.4em !important;
  background-color: #fff !important;
  box-shadow: var(--pl-shadow) !important;
  outline: none !important; font: inherit !important; font-size: .95rem !important;
}
.filter input:focus, input.search-string:focus {
  border-color: var(--pl-400) !important;
  box-shadow: 0 0 0 4px rgba(45,199,92,.18) !important;
}

/* ---------- Zuletzt verwendet: grosse Karten ---------- */
.recent-connections {
  display: grid !important;
  grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
  gap: 1.5rem;
  padding: .25rem 2.75rem 1rem 2.75rem !important;
  border: none !important; text-align: left !important;
}
.recent-connections .connection {
  display: flex !important; flex-direction: column;
  width: auto !important; margin: 0 !important; padding: 10px !important;
  background-color: var(--pl-card) !important;
  border: 1px solid rgba(255,255,255,.6) !important;
  border-radius: 20px !important;
  box-shadow: var(--pl-shadow-lg) !important;
  transition: transform .2s ease, box-shadow .2s ease;
  animation: pl-rise .35s ease both;
  cursor: pointer;
}
.recent-connections .connection:nth-child(2) { animation-delay: .05s; }
.recent-connections .connection:nth-child(3) { animation-delay: .10s; }
.recent-connections .connection:nth-child(4) { animation-delay: .15s; }
.recent-connections .connection:hover {
  transform: translateY(-6px);
  box-shadow: 0 0 0 2px var(--pl-400), var(--pl-shadow-lg) !important;
}
.recent-connections .connection .thumbnail {
  position: relative;
  width: 100% !important; height: auto !important; aspect-ratio: 16 / 10;
  margin: 0 !important; padding: 0 !important;
  display: block !important;
  border-radius: 14px; overflow: hidden;
  background-color: #0d1a11 !important;
}
.recent-connections .connection .thumbnail img,
.recent-connections .connection .thumbnail canvas {
  display: block; width: 100% !important; height: 100% !important;
  object-fit: cover; border: none !important; box-shadow: none !important;
  transition: transform .35s ease;
}
.recent-connections .connection:hover .thumbnail img,
.recent-connections .connection:hover .thumbnail canvas { transform: scale(1.04); }
.recent-connections .connection .caption {
  display: flex !important; align-items: center; justify-content: space-between;
  padding: .9rem .5rem .35rem .5rem !important; text-align: left !important;
}
.recent-connections .connection .caption .name {
  color: var(--pl-text) !important; font-size: 1.05rem !important; font-weight: 650 !important;
}
.recent-connections .connection .caption::after {
  content: "Öffnen";
  font-size: .78rem; font-weight: 700;
  color: var(--pl-700); background: var(--pl-100);
  padding: .35em .8em; border-radius: 999px;
  transition: background .15s ease, color .15s ease;
}
.recent-connections .connection:hover .caption::after { background: var(--pl-700); color: #fff; }

/* ---------- Alle Verbindungen: Kachel-Raster ---------- */
.all-connections { padding: .25rem 2.75rem 3.5rem 2.75rem !important; border: none !important; }
/* Die ganze Kachel ist die Karte (inkl. Zusatzinfo «In Benutzung …») */
.all-connections .list-item {
  display: inline-block !important; vertical-align: top;
  width: 300px; max-width: 100%; box-sizing: border-box;
  margin: 0 1rem 1rem 0 !important;
  padding: 1rem 1.1rem !important;
  background-color: var(--pl-card) !important;
  border: 1px solid var(--pl-line) !important;
  border-radius: 16px !important;
  box-shadow: var(--pl-shadow) !important;
  transition: transform .18s ease, box-shadow .18s ease, border-color .18s ease;
  animation: pl-rise .35s ease both;
  cursor: pointer;
}
.all-connections .list-item:hover {
  transform: translateY(-3px);
  border-color: rgba(45,199,92,.7) !important;
  box-shadow: var(--pl-shadow-lg) !important;
}
/* Innere Elemente neutral */
.all-connections .list-item .caption,
.all-connections .list-item .caption > *,
.all-connections .list-item .connection {
  background: transparent !important; border: none !important; box-shadow: none !important;
  margin: 0 !important; padding: 0 !important;
}
/* Icon und Name nebeneinander – egal wie tief verschachtelt */
.all-connections .list-item :has(> .icon) {
  display: flex !important; flex-wrap: wrap; align-items: center; column-gap: .9rem; row-gap: 0;
  text-decoration: none !important;
}
.all-connections .list-item .icon {
  flex: 0 0 46px;
  width: 46px !important; height: 46px !important; margin: 0 !important;
  border-radius: 12px;
  background-color: var(--pl-100) !important;
  background-position: center !important; background-size: 22px 22px !important;
  background-repeat: no-repeat !important;
}
.all-connections .list-item .name {
  display: flex !important; flex-direction: column;
  flex: 1 1 0; min-width: 0;
  color: var(--pl-text) !important; font-size: 1rem !important; font-weight: 650 !important;
  line-height: 1.3; margin: 0 !important;
  white-space: normal;
}
.all-connections .list-item .name::after {
  content: "Klicken zum Verbinden";
  font-size: .8rem; font-weight: 400; color: var(--pl-muted);
  margin-top: .1rem;
}
.all-connections .list-item:hover .name::after { content: "Jetzt verbinden →"; color: var(--pl-600); }

/* Zusatzinfo «In Benutzung durch … Benutzer» unter dem Namen */
.all-connections .list-item .caption ~ *,
.all-connections .list-item .connection ~ *,
.all-connections .list-item .name ~ * {
  flex-basis: 100%;
  display: block;
  margin: .35rem 0 0 calc(46px + .9rem) !important;
  font-size: .8rem !important; font-style: normal !important; font-weight: 600 !important;
  color: var(--pl-600) !important;
}
.all-connections .list-item .caption ~ .ng-hide,
.all-connections .list-item .connection ~ .ng-hide,
.all-connections .list-item .name ~ .ng-hide { display: none !important; }

/* ---------- Schaltflächen ---------- */
button, a.button, input[type="submit"], input[type="button"] {
  background-color: var(--pl-700) !important; color: #fff !important;
  border: none !important; border-radius: 10px !important;
  box-shadow: 0 1px 2px rgba(10,30,15,.15), inset 0 1px 0 rgba(255,255,255,.12) !important;
  font-family: inherit !important; font-weight: 600 !important;
  padding: .6em 1.25em !important; cursor: pointer;
  transition: background-color .12s ease, transform .12s ease;
}
button:hover, a.button:hover, input[type="submit"]:hover, input[type="button"]:hover {
  background-color: var(--pl-600) !important;
}
button:active, a.button:active, input[type="submit"]:active { transform: translateY(1px); }
button.danger, a.button.danger, input[type="submit"].danger { background-color: #c62828 !important; }
button.danger:hover, a.button.danger:hover { background-color: #e53935 !important; }
button:disabled, input[type="submit"]:disabled { background-color: #a9b8ad !important; cursor: default; }
.login-ui .login-dialog .buttons input[type="submit"] { background-color: #1c5e20 !important; border-radius: 8px !important; }
.login-ui .login-dialog .buttons input[type="submit"]:hover { background-color: #419b44 !important; }

/* ---------- Einstellungen ---------- */
.page-list { padding: 0 2.75rem !important; }
.page-list ul {
  display: inline-flex !important; gap: 4px; flex-wrap: wrap;
  padding: 5px !important; margin: 0 0 1.5rem 0 !important;
  background-color: rgba(255,255,255,.12) !important;
  border: 1px solid rgba(255,255,255,.22) !important;
  border-radius: 14px !important;
  backdrop-filter: blur(10px);
}
.page-list li { list-style: none; }
.page-list li a {
  display: block; color: rgba(255,255,255,.85) !important;
  background-color: transparent !important; border: none !important;
  border-radius: 10px !important; padding: .6em 1.1em !important;
  font-weight: 600 !important; text-decoration: none !important;
  transition: background-color .12s ease, color .12s ease;
}
.page-list li a:hover { background-color: rgba(255,255,255,.12) !important; color: #fff !important; }
.page-list li a.current { background-color: #fff !important; color: var(--pl-700) !important; }

.settings, .manage-connection, .manage-user, .manage-user-group {
  margin: 0 2.75rem 3rem 2.75rem !important;
  padding: 1.5rem 1.75rem !important;
  background-color: var(--pl-card) !important;
  border: 1px solid var(--pl-line) !important;
  border-radius: 20px !important;
  box-shadow: var(--pl-shadow-lg) !important;
  animation: pl-rise .3s ease both;
}
table.sorted {
  width: 100%;
  background-color: #fff !important; border: 1px solid var(--pl-line) !important;
  border-radius: 14px !important; border-collapse: separate !important;
  border-spacing: 0 !important; overflow: hidden;
}
table.sorted th {
  background-color: var(--pl-50) !important; color: var(--pl-muted) !important;
  font-size: .75rem !important; font-weight: 700 !important;
  text-transform: uppercase; letter-spacing: .08em;
  border: none !important; border-bottom: 1px solid var(--pl-line) !important;
  padding: .85em 1.1em !important; text-align: left;
}
table.sorted td {
  border: none !important; border-top: 1px solid var(--pl-line) !important;
  padding: .8em 1.1em !important;
}
table.sorted tr:first-child td { border-top: none !important; }
table.sorted tbody tr { transition: background-color .1s ease; }
table.sorted tbody tr:hover td { background-color: var(--pl-50) !important; }

.form-field input[type="text"], .form-field input[type="password"],
.form-field input[type="number"], .form-field input[type="email"],
.form-field select, .form-field textarea {
  border: 1px solid var(--pl-line); border-radius: 10px;
  padding: .5em .8em; background-color: #fff; font-family: inherit;
  transition: border-color .12s ease, box-shadow .12s ease;
}
.form-field input:focus, .form-field select:focus, .form-field textarea:focus {
  border-color: var(--pl-400); box-shadow: 0 0 0 4px rgba(45,199,92,.16); outline: none;
}
.form .caption, .form-group > .caption {
  color: var(--pl-700) !important; font-weight: 700 !important;
}
input[type="checkbox"], input[type="radio"] { accent-color: var(--pl-500); }
a { color: var(--pl-700); }
a:hover { color: var(--pl-500); }

/* ---------- Dialoge ---------- */
.notification {
  border: none !important; border-radius: 18px !important; overflow: hidden;
  box-shadow: 0 30px 70px rgba(10,30,15,.30) !important;
}
.notification .title-bar { background-color: var(--pl-700) !important; color: #fff !important; }

/* ---------- Scrollbalken ---------- */
::-webkit-scrollbar { width: 10px; height: 10px; }
::-webkit-scrollbar-thumb { background: #c5d3c9; border-radius: 10px; border: 2px solid var(--pl-bg); }
::-webkit-scrollbar-thumb:hover { background: #a3b8aa; }

/* ---------- Kleine Bildschirme ---------- */
@media (max-width: 700px) {
  body::before { font-size: 1.4rem; padding: 96px 1.25rem 8px 1.25rem; }
  body::after { left: 1.25rem; }
  .header, .recent-connections, .all-connections, .page-list { padding-left: 1.25rem !important; padding-right: 1.25rem !important; }
  .all-connections .list-item { width: 100%; margin-right: 0 !important; }
  body:not(:has(.client-view)):not(:has(guac-client)) .header .user-menu { right: 1.25rem; }
}
CSS

python3 - "$JAR" "$CSS_FILE" <<'PY'
import sys, os, zipfile
jar, cssfile = sys.argv[1], sys.argv[2]
new_part = open(cssfile, encoding="utf-8").read()
with zipfile.ZipFile(jar) as zin:
    old = zin.read("pamlite.css").decode("utf-8")
    i = old.find("Nach dem Login")
    if i != -1:
        old = old[:old.rfind("/*", 0, i)]
    css = old.rstrip() + "\n\n" + new_part
    tmp = jar + ".new"
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            if item.filename != "pamlite.css":
                zout.writestr(item, zin.read(item.filename))
        zout.writestr("pamlite.css", css)
with zipfile.ZipFile(tmp) as z:
    assert z.testzip() is None and "guac-manifest.json" in z.namelist()
os.replace(tmp, jar)
print("Design eingebaut")
PY
chown root:root "$JAR"; chmod 644 "$JAR"

cd "$INSTALL_DIR"
docker compose restart guacamole >/dev/null
if wait_for_web; then
  echo "${C_GREEN}Fertig – im Browser mit Ctrl+F5 neu laden.${C_OFF}"
  echo "Zurück zum alten Design: sudo cp $BACKUP $JAR && cd $INSTALL_DIR && sudo docker compose restart guacamole"
else
  echo "${C_YELLOW}Guacamole antwortet nicht – stelle alte Version wieder her ...${C_OFF}"
  cp -a "$BACKUP" "$JAR"
  docker compose restart guacamole >/dev/null
  if wait_for_web; then echo "Alte Version läuft wieder."; else echo "${C_RED}Bitte sudo bash fix-pamlite.sh ausführen.${C_OFF}"; fi
  exit 1
fi
