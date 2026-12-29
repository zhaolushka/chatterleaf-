"""Opens the built web app (demo mode) and saves a screenshot of every screen.

Run: python -m http.server 8123 -d build/web & python tool/screenshots.py 390
"""
import os
import sys

from playwright.sync_api import sync_playwright

W = int(sys.argv[1]) if len(sys.argv) > 1 else 390
H = 844
os.makedirs('shots', exist_ok=True)

with sync_playwright() as p:
    pg = p.chromium.launch().new_page(timezone_id='Asia/Qyzylorda', viewport={'width': W, 'height': H})
    pg.on('console', lambda m: print(m.type, m.text[:400]) if m.type == 'error' else None)
    pg.goto('http://localhost:8123/')
    pg.wait_for_timeout(8000)

    def shot(name):
        pg.wait_for_timeout(1500)
        pg.screenshot(path=f'shots/{W}-{name}.png')

    def tap(x, y):
        pg.mouse.click(x, y)
        pg.wait_for_timeout(1000)

    def nav(i):
        tap(32 + (W - 64) / 5 * (i + .5), H - 48)

    def back():
        tap(42, 38)

    shot('01-login')
    # Tab order: email, password.
    pg.keyboard.press('Tab')
    pg.keyboard.press('Tab')
    pg.keyboard.type('password123')
    pg.keyboard.press('Enter')
    pg.wait_for_timeout(9000)  # let the first alert banner disappear
    shot('02-home')
    nav(1); shot('03-chats')
    tap(W / 2, 220); shot('04-chat'); back()
    nav(2); shot('05-devices')
    nav(3); shot('06-alerts')
    nav(4); shot('07-settings')
    pg.mouse.move(W / 2, 400); pg.mouse.wheel(0, 900); shot('08-settings-end')
    nav(0); tap(W / 2, 560); shot('09-plant')
    tap(W - 50, 574); shot('10-history'); back()
    tap(W / 2, 634); shot('11-after-action')
