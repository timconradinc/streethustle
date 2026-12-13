# Street Hustle

[Play on Vibes](https://timconrad.org/vibes/streethustle/)

Trade across eight neighbourhoods in Harbor City. You have 30 days to pay off your debt and finish with as much cash and savings as possible. High scores stay in your browser.

Run `python3 main.py` to launch locally. Use the on-screen buttons or keyboard shortcuts. See [the rules and controls](MECHANICS.md) for details.

The browser game uses plain HTML, CSS and JavaScript. Edit `settings.json` to change the rules. The earlier Godot prototype is archived in `godot-version/`.

Run `node --test game.test.cjs` for accounting and endgame tests, and `python3 main.py --self-test self-test.json` for a headless browser check with Chrome, Chromium or Edge.
