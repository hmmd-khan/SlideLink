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
- Python 3 for the helper (developed and tested on 3.14)
- A phone with a web browser
- Node.js 18 or newer, only for local mode, tests or deploying

## Quick start (online)

Use the live site above, or your own deployment. Replace the address below with yours if you deployed your own copy.

**1. Install the helper (one time).** In a terminal, in the project folder:

```powershell
pip install -r helper/requirements.txt
```

**2. Create a pairing code.** Open the site on the laptop and click **Create pairing code**.

**3. Start the helper** and enter the code when asked.

Windows (PowerShell):

```powershell
$env:SLIDELINK_SERVER = "https://slidelink-gamma.vercel.app"
python .\helper\slidelink_helper.py
```

macOS or Linux:

```bash
export SLIDELINK_SERVER="https://slidelink-gamma.vercel.app"
python3 helper/slidelink_helper.py
```

The helper should print `Connected to SlideLink.` You can also pass the code directly: `python helper/slidelink_helper.py 123456`.

**4. Open the remote on your phone.** Go to `https://slidelink-gamma.vercel.app/remote.html`, enter the same code and press **Connect**. The status at the top shows when the laptop helper is online.

**5. Present.** Start your slideshow and click once on the slideshow window so it has focus. Tap **Next slide** and **Previous** on the phone. Press `Ctrl+C` in the helper window when you are done.

`SLIDELINK_SERVER` only lasts for the terminal window you set it in. Set it again in each new window.

## Run it locally (same Wi-Fi, no cloud)

```powershell
npm install
npm start
```

Open `http://localhost:3000` on the laptop and create a code. The page lists the laptop's Wi-Fi address, such as `http://192.168.1.20:3000/remote.html`, for your phone. Then start the helper with no settings. It talks to `http://127.0.0.1:3000` by default:

```powershell
python .\helper\slidelink_helper.py
```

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
| `SLIDELINK_SERVER` | Helper | Backend base URL. Default `http://127.0.0.1:3000` |
| `SLIDELINK_POLL_INTERVAL` | Helper | Seconds between polls. Default `0.3`, minimum `0.1` |
| `KV_REST_API_URL`, `KV_REST_API_TOKEN` | Vercel | Upstash Redis connection (also accepted: `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`) |
| `PORT` | `server.js` | Local server port. Default `3000` |

## Testing

```powershell
npm test                  # 25 automated tests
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
| Helper prints `Server: http://127.0.0.1:3000` but you wanted the online site | `SLIDELINK_SERVER` was not set in that terminal window. |
| "That code was not found or has expired" | Create a new pairing code. Codes expire after 3 hours. |
| Phone says the helper is offline | The helper is not running, or it was started with a different code or server. |
| Helper runs but slides do not move | Click the slideshow window once so it has keyboard focus. |
| macOS: nothing happens | Allow your terminal under System Settings, Privacy & Security, Accessibility. |
| `python` is not recognised on Windows | Use `py` instead of `python`. |

## Limits and security

- The six-digit code is a pairing convenience, not real authentication. Anyone with a valid code can send Next and Previous to that session. Do not share it publicly.
- The API blocks an IP address that tries 50 different wrong codes within 10 minutes, limits session creation per IP, and expires sessions after 3 hours.
- The backend uses short polling rather than WebSockets, so expect about a third of a second between a tap and the slide change.
- The helper polls about three times a second. On the online version that is roughly 35,000 Redis commands per hour of presenting. Check your Upstash plan's allowance, and close the helper when you are not presenting.
- The helper sends key presses to whichever window has focus. Keep the slideshow focused while presenting.
