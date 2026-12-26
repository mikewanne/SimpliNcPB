"""Horchposten für tests/html_probe.pb: zählt jede Verbindung auf 127.0.0.1 und antwortet knapp. Aufruf: html_server.py ZÄHLDATEI, druckt den Port."""
import http.server
import socketserver
import sys
import threading

datei, zahl, schloss = sys.argv[1], 0, threading.Lock()


class Antwort(http.server.BaseHTTPRequestHandler):
    def setup(self):                                             # schon der Verbindungsaufbau zählt, auch ohne Anfrage (preconnect)
        global zahl
        super().setup()
        with schloss:
            zahl += 1
            with open(datei, "a", encoding="utf-8") as f:
                f.write("Verbindung\n")

    def do_GET(self):
        with schloss, open(datei, "a", encoding="utf-8") as f:
            f.write(self.path + "\n")
        art, text = "text/html", "<title>Fremd</title>fremd"
        if self.path.endswith(".js"):
            art, text = "text/javascript", "window.fremd=1"
        elif self.path.endswith(".css"):
            art, text = "text/css", "p{color:red}"
        daten = text.encode()
        self.send_response(200)
        self.send_header("Content-Type", art)
        self.send_header("Content-Length", str(len(daten)))
        self.end_headers()
        try:
            self.wfile.write(daten)
        except (BrokenPipeError, ConnectionResetError):
            pass

    do_POST = do_GET

    def log_message(self, *a):
        pass


class Server(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True

    def handle_error(self, request, client_address):             # die Seite wurde geschlossen, während sie noch lud
        if not isinstance(sys.exc_info()[1], ConnectionError):
            super().handle_error(request, client_address)


open(datei, "w").close()
server = Server(("127.0.0.1", 0), Antwort)
print(server.server_port, flush=True)
try:
    server.serve_forever()
except KeyboardInterrupt:
    sys.exit(0)
