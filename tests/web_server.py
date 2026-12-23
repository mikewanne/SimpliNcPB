"""Kleiner Webserver für tests/web_probe.pb und den Selbsttest. Lauscht nur auf 127.0.0.1 und druckt seinen Port."""
import http.server
import sys
import time

SEITEN = {
    "/": """<title>Startseite</title><h1>Startseite</h1><p><a id=zwei href=/zwei>Zwei</a> <a id=neu target=_blank href=/neu>Neuer Tab</a>
<a id=datei download href=/zwei>Laden</a> <a id=zip href=/x.zip>ZIP</a> <a id=post href="mailto:a@example.org">Post</a>
<p><input id=feld value=""><iframe id=rahmen width=80 height=40></iframe>
<button style="position:fixed;left:0;bottom:0;width:200px;height:90px" onclick="window.open('/neu')">Fenster</button>""",
    "/abbruch": "x",
    "/langsam": "<title>Langsam</title><h1>Langsam</h1>",
    "/zwei": "<title>Seite zwei</title><h1>Seite zwei</h1>",
    "/neu": "<title>Neuer Tab</title><h1>Neuer Tab</h1>",
    # Cookie-Hinweise: im eigenen Fenster, spät im Schattenbaum, in einem fremden Rahmen – und zwei Dinge, die niemand anklicken darf
    "/hinweis1": """<title>Hinweis</title><div style="position:fixed;bottom:0;width:90%;height:200px">Wir nutzen Cookies.
<button onclick="document.title='FALSCH'">Einstellungen</button> <button onclick="document.title='FALSCH'">Jetzt Abo abschließen</button>
<button onclick="document.title='Angenommen';this.parentNode.remove()"><span>Akzeptieren</span> und weiter</button></div>""",
    "/hinweis2": """<title>Hinweis</title><div id=usercentrics-root></div><script>setTimeout(function(){
var w=document.getElementById('usercentrics-root').attachShadow({mode:'open'});w.innerHTML='<div style="position:fixed;top:0">Einwilligung <button>Ablehnen</button> <button id=ja>Alles akzeptieren</button></div>';
w.getElementById('ja').onclick=function(){document.title='Angenommen';w.innerHTML=''};},1200)</script>""",
    "/hinweis3": """<title>Hinweis</title><script>onmessage=function(e){document.title=e.data}
document.write('<iframe width=400 height=200 src="http://localhost:'+location.port+'/rahmen"></iframe>')</script>""",
    "/rahmen": """<p>Wir verwenden Cookies und brauchen deine Einwilligung.</p><button onclick="parent.postMessage('FALSCH','*')">Mehr erfahren</button>
<button title="Zustimmen" onclick="parent.postMessage('Angenommen','*')">Zustimmen</button>""",
    "/vertrag": """<title>Vertrag</title><p>Artikel über Cookies. <button onclick="document.title='FALSCH 1'">Akzeptieren</button></p>
<div role=dialog style="position:fixed;top:80px">Vertrag über die Lieferung <button onclick="document.title='FALSCH 2'">Zustimmen</button></div>
<div role=dialog style="position:fixed;top:160px">Cookies und mehr <input type=email> <button onclick="document.title='FALSCH 3'">Akzeptieren</button></div>
<div role=dialog style="position:fixed;top:240px">Cookies <button onclick="document.title='FALSCH 4'">Kostenpflichtig bestellen</button> <button onclick="document.title='FALSCH 5'">Pur-Abo zustimmen</button></div>""",
}


class Antwort(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        art, kopf = "text/html; charset=utf-8", []
        if self.path == "/langsam":
            time.sleep(0.12)
        if self.path == "/keks":
            n = 1 if "besuch=1" in self.headers.get("Cookie", "") else 0
            text = f"<title>Keks {n}</title><h1>Keks {n}</h1>"
            kopf = [("Set-Cookie", "besuch=1; Max-Age=86400; Path=/")]
        elif self.path == "/x.zip":
            art, text = "application/zip", "PK"
        else:
            text = SEITEN.get(self.path)
        daten = (text or "<title>404</title>").encode()
        self.send_response(200 if text else 404)
        self.send_header("Content-Type", art)
        self.send_header("Content-Length", str(len(daten) if self.path != "/abbruch" else 900000))
        self.send_header("Cache-Control", "no-store")
        if self.path == "/abbruch":                              # verspricht mehr, als kommt: Verbindung reißt mitten in der Seite ab
            daten = b"<title>Abbruch</title><h1>Teil eins</h1>" + b"<p>Text</p>" * 400
        for k, v in kopf:
            self.send_header(k, v)
        try:
            self.end_headers()
            self.wfile.write(daten)
        except (BrokenPipeError, ConnectionResetError):          # Seite wurde mitten im Laden geschlossen
            pass

    def log_message(self, *a):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Antwort)
print(server.server_port, flush=True)
try:
    server.serve_forever()
except KeyboardInterrupt:
    sys.exit(0)
