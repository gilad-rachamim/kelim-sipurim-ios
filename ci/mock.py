# שרת דמה לבדיקות: דף רכבת של השבוע. /ok עם שמע, /noaudio בלי קבצי שמע
import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from zoneinfo import ZoneInfo

AUDIO = open("ci/short.mp3", "rb").read()


def page():
    today = datetime.datetime.now(ZoneInfo("Asia/Jerusalem")).date().isoformat()
    eps = "".join(
        f'<article class="sv-ep" data-n="{n}"><h2>פרק {n}: כותרת {n}</h2>'
        f'<audio src="/kodesh/sipurim/shavua/test/perek{n}.mp3"></audio>'
        f'<details><summary>קראו</summary><p>פסקת בדיקה {n}</p></details></article>' for n in range(1, 7))
    return f'<div class="sv-week" data-start="{today}" data-name="בדיקה">{eps}</div>'.encode()


class H(BaseHTTPRequestHandler):
    def do_GET(self):
        mode = self.path.strip("/").split("/")[0]
        code, kind, body = 404, "text/plain", b"not found"
        if mode in ("ok", "noaudio") and self.path.endswith("/shavua/"):
            code, kind, body = 200, "text/html; charset=utf-8", page()
        elif mode == "ok" and self.path.endswith(".mp3"):
            code, kind, body = 200, "audio/mpeg", AUDIO
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


ThreadingHTTPServer(("127.0.0.1", 8765), H).serve_forever()
