"""Sirhan's bug: save a pick, leave the app mid-save, come back, save another.
Every save must reach the database. Run: python3 tests/test_save_survives_tab_return.py <repo>"""
import sys, pathlib
from playwright.sync_api import sync_playwright
repo = pathlib.Path(sys.argv[1]); fake = (pathlib.Path(__file__).parent/"fake_supabase.js").read_text()
def serve(route):
    p = route.request.url.split("t.local/")[1].split("?")[0] or "index.html"
    if p == "vendor/supabase.js": return route.fulfill(body=fake, content_type="text/javascript")
    if p == "config.js": return route.fulfill(body="window.SUBAR={url:'x',key:'x'}", content_type="text/javascript")
    f = repo/p
    if not f.is_file(): return route.fulfill(status=404, body="")
    ct = {"js":"text/javascript","css":"text/css","html":"text/html","svg":"image/svg+xml"}.get(f.suffix[1:], "application/octet-stream")
    route.fulfill(body=f.read_bytes(), content_type=ct)
with sync_playwright() as pw:
    b = pw.chromium.launch(); pg = b.new_page(); pg.set_default_timeout(8000); errs = []
    pg.on("pageerror", lambda e: errs.append(str(e)))
    tap = lambda sel: pg.evaluate("s=>document.querySelector(s).click()", sel)
    pg.route("http://t.local/**", serve); pg.route(lambda u: "t.local" not in u, lambda r: r.abort())
    pg.goto("http://t.local/", wait_until="commit"); pg.wait_for_timeout(3000)
    tap('[data-step="f1"][data-i="0"][data-d="1"]')
    pg.evaluate("window.__db.gate=new Promise(r=>window.__open=r);0")
    tap('[data-act="saveone"][data-k="f1"]')
    # tab comes back while the save is in flight: supabase re-fires SIGNED_IN, then the request finishes
    pg.evaluate("window.__auth('SIGNED_IN',{user:{id:'u1'}}); window.__db.gate=null; window.__open()")
    pg.wait_for_timeout(800)
    tap('[data-step="f2"][data-i="1"][data-d="1"]')
    tap('[data-act="saveone"][data-k="f2"]')
    pg.wait_for_timeout(800)
    saved = pg.evaluate("window.__db.picks.r7?.s||{}")
    bar = pg.evaluate("document.querySelector('#savebar')?.innerText||''")
    b.close()
print("saved:", saved, "| bar:", bar.strip(), "| errors:", errs)
assert saved.get("f1") == [1,0] and saved.get("f2") == [0,1], "a save never reached the database"
print("PASS")
