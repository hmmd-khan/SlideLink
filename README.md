# SlideLink

Turn your phone into a presentation remote. SlideLink lets you move through Google Slides or PowerPoint on your laptop by tapping **Previous** and **Next** in a web page on your phone.

Live site: https://slidelink-gamma.vercel.app

## How it works

```
 Phone (remote.html) ──taps──▶  SlideLink backend  ◀──polls──  Laptop helper (Python)
   enter 6-digit code           codes, queue, status          presses ← / → keys on your laptop
```

1. On the laptop you open the SlideLink website and create a six-digit pairing code.
2. You start the small Python **helper** on the same laptop and enter the code.
3. On your phone you open the remote page and enter the same code.
4. Each tap on the phone is queued by the backend. The helper picks it up and presses the left or right arrow key on the laptop, so your slideshow moves.

The phone and the laptop never talk to each other directly. Both talk to the backend, which is why the phone can be on mobile data.

The helper is required. A website cannot press keys on your computer, so a small program has to run on the laptop that is showing the slides.

## Two ways to run it

| Mode | Backend | Phone needs | Setup |
|---|---|---|---|
| **Online** (recommended) | Vercel Functions + Upstash Redis | Any internet connection | Deploy once, see [Deploy your own copy](#deploy-your-own-copy) |
| **Local** | `server.js` on your laptop | Same Wi-Fi as the laptop | `npm start`, no accounts needed |

## Requirements

- A laptop running the slideshow: Windows 11 (tested). macOS and Linux should work but are untested
- Python 3 for the helper (developed and tested on 3.14). `start.bat` checks for it
- A phone with a web browser
- Node.js 18 or newer, only for local mode, tests or deploying

## Quick start (online, Windows)

Use the live site above, or your own deployment. You need Windows 10 or 11 and Python 3 (`start.bat` tells you if it is missing).

1. Download **`SlideLink-Helper-v1.0.0.zip`** from the [latest release](https://github.com/hmmd-khan/SlideLink/releases/latest) and extract the whole folder (right-click, **Extract All**). It contains only what you need: `start.bat`, the helper and a plain-text guide. Developers can clone this repository instead.
2. Open the SlideLink website on the laptop and click **Create pairing code**.
3. Double-click **`start.bat`** in the unzipped folder. It finds Python, installs the one required package the first time, and starts the helper. If Python 3 is missing, it tells you where to get it.
4. Type the pairing code into the helper window. It prints `Connected to SlideLink.`
5. On your phone open `https://slidelink-gamma.vercel.app/remote.html`, enter the same code and press **Connect**. The status at the top shows when the laptop helper is online.
6. Start your slideshow and click once on the slideshow window so it has focus. Tap **Next slide** and **Previous** on the phone. Close the helper window when you are done.

The server address comes from `slidelink.config.json` in the project folder. If you deployed your own copy, change `server` there to your address. Do not remove the quotes.

```json
{
  "server": "https://slidelink-gamma.vercel.app",
  "pollInterval": 0.3
}
```

### Without start.bat (macOS, Linux, or if you prefer the terminal)

```bash
pip install -r helper/requirements.txt
python3 helper/slidelink_helper.py
```

On Windows PowerShell use `python .\helper\slidelink_helper.py`. You can pass the code directly: `python helper/slidelink_helper.py 123456`. To use a different server for one session without editing the config file, set `SLIDELINK_SERVER` first (PowerShell: `$env:SLIDELINK_SERVER = "https://your-site.vercel.app"`; bash: `export SLIDELINK_SERVER=...`). An environment variable always wins over the config file.

## Run it locally (same Wi-Fi, no cloud)

```powershell
npm install
npm start
```

Open `http://localhost:3000` on the laptop and create a code. The page lists the laptop's Wi-Fi address, such as `http://192.168.1.20:3000/remote.html`, for your phone. Then edit `slidelink.config.json` and set `server` to `http://127.0.0.1:3000` (or delete the `server` line, since that is the default), and run `start.bat` as above.

If the phone cannot reach the laptop, check that both are on the same network and that your firewall allows Node.js on private networks.

## Deploy your own copy

SlideLink deploys as a single Vercel project. The website, the API and the database connection all live in it, so there is nothing to deploy separately.

1. Fork or clone this repository and push it to your own GitHub account.
2. In Vercel, import the repository. Use these settings: Framework Preset **Other**, Root Directory `./`, Output Directory `public`, no Build Command.
3. In the project's **Storage** tab, add an **Upstash for Redis** database and connect it to the project. This creates the variables `KV_REST_API_URL` and `KV_REST_API_TOKEN`. See `.env.example`. Never commit real values.
4. In **Settings, Deployment Protection**, turn **Vercel Authentication** off. Otherwise your phone and helper are shown a Vercel login page instead of SlideLink.
5. Deploy. Pushes to `main` deploy automatically.
6. Check the live deployment:

   ```powershell
   npm run smoke -- https://YOUR-PROJECT.vercel.app
   ```

   Expect `17 passed, 0 failed`.

`vercel.json` runs the function in Mumbai (`bom1`), next to the database region used in the original setup. If you create your database in another region, change `regions` to the closest Vercel region.

## Project structure

```
api/index.mjs            Vercel Function entry point (all /api/* requests)
lib/slidelink-core.mjs   API logic: sessions, queue, status, rate limits
public/                  Website: host page (index.html) and phone remote (remote.html)
helper/                  Python helper that presses the arrow keys on the laptop
start.bat                Windows one-click launcher: checks Python, installs requirements, runs the helper
slidelink.config.json    Server address and poll interval used by the helper
server.js                Local-network server (mode 2, not used on Vercel)
scripts/smoke.mjs        Live end-to-end check against any running backend
scripts/dev-api.mjs      Runs the online API locally with in-memory storage
tests/                   Automated tests
vercel.json              Routing, region and security headers
```

## API

All endpoints return JSON. The online API and `server.js` behave the same.

| Method and path | Purpose |
|---|---|
| `GET /api/health` | Health check |
| `GET /api/addresses` | Laptop Wi-Fi addresses (local mode only; empty list online) |
| `POST /api/sessions` | Create a session. Returns `{ code, expiresInMinutes }` |
| `GET /api/sessions/:code/status` | Helper online, phone count, commands sent |
| `POST /api/agent/connect` | Helper registers with `{ code }` |
| `GET /api/agent/poll?code=` | Helper fetches the next command, if any |
| `POST /api/remote/heartbeat` | Phone reports it is connected |
| `POST /api/commands` | Phone sends `{ code, command }`, where command is `NEXT` or `PREVIOUS` |

Behaviour: sessions last 180 minutes. The helper counts as online for 15 seconds after its last poll, and a phone for 10 seconds after its last heartbeat. Commands are limited to one every 180 ms per session. Each command is delivered once, and a command older than 10 seconds is dropped instead of firing late.

## Configuration

| Variable | Where | Meaning |
|---|---|---|
| `server` in `slidelink.config.json` | Helper | Backend base URL. Used by `start.bat` |
| `pollInterval` in `slidelink.config.json` | Helper | Seconds between polls. Default `0.3`, minimum `0.1` |
| `SLIDELINK_SERVER` | Helper | Overrides `server` from the config file. Without either, the default is `http://127.0.0.1:3000` |
| `SLIDELINK_POLL_INTERVAL` | Helper | Overrides `pollInterval` |
| `KV_REST_API_URL`, `KV_REST_API_TOKEN` | Vercel | Upstash Redis connection (also accepted: `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`) |
| `PORT` | `server.js` | Local server port. Default `3000` |

## Testing

```powershell
npm test                  # 28 automated tests
npm run dev:cloud         # online API on http://127.0.0.1:3100, in-memory storage
npm run smoke -- <url>    # end-to-end check of a running backend
```

The tests cover the local server, the online API (error handling, rate limits, expiry, many simultaneous requests, guess protection) and the real Python helper turning taps into key presses. They use an in-memory stand-in for Redis, so after deploying also run the smoke test against your live site. The same smoke test passes against both the local server and the online API.

Automated tests cannot test your phone or your slideshow software. Before an important talk, run through the full flow once with a real slideshow.

## Troubleshooting

| Problem | Fix |
|---|---|
| `/api/...` shows a Vercel login page or 404 | Turn off Vercel Authentication (deploy step 4). Make sure `api/` contains only `index.mjs`. Vercel rejects `index.js` and `index.mjs` side by side. |
| `{"error":"Storage is not configured"}` | The Upstash variables are missing. Connect the database to the project and redeploy. |
| Helper prints `Server: http://127.0.0.1:3000` but you wanted the online site | `slidelink.config.json` is missing or has no `server`, or an old `SLIDELINK_SERVER` is set in that terminal. |
| `start.bat` says it cannot find `helper\slidelink_helper.py` | You ran it from inside the ZIP. Unzip the whole folder first. |
| `start.bat` says Python is not installed | Install Python 3 from python.org and tick **Add python.exe to PATH**, then run `start.bat` again. |
| Windows SmartScreen warns about `start.bat` | The file is a plain text script. Open it in Notepad to check it, then choose **More info**, **Run anyway**. |
| "That code was not found or has expired" | Create a new pairing code. Codes expire after 3 hours. |
| Phone says the helper is offline | The helper is not running, or it was started with a different code or server. |
| Helper runs but slides do not move | Click the slideshow window once so it has keyboard focus. |
| macOS: nothing happens | Allow your terminal under System Settings, Privacy & Security, Accessibility. |

## Limits and security

- The six-digit code is a pairing convenience, not real authentication. Anyone with a valid code can send Next and Previous to that session. Do not share it publicly.
- The API blocks an IP address that tries 50 different wrong codes within 10 minutes, limits session creation per IP, and expires sessions after 3 hours.
- The backend uses short polling rather than WebSockets, so expect about a third of a second between a tap and the slide change.
- The helper polls about three times a second. On the online version that is roughly 35,000 Redis commands per hour of presenting. Check your Upstash plan's allowance, and close the helper when you are not presenting.
- The helper sends key presses to whichever window has focus. Keep the slideshow focused while presenting.
