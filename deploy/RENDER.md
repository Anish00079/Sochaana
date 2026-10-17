# Deploy Nepal Quest on Render

This deployment gives the Android app one public HTTPS/WSS backend. Players can use different Wi-Fi networks or mobile data. Your computer does not need to stay on. The repository includes a ready-to-review `render.yaml`; no cloud service has been created yet.

## Launch the backend

1. Put the project in a GitHub or GitLab repository. Keep `.env`, `backend/data/`, `node_modules/`, `.tools/`, `tmp/`, and `dist/` out of the repository; the supplied `.gitignore` excludes them. Include `package-lock.json`, `render.yaml`, `backend/src`, `backend/schema.sql`, `backend/content`, `backend/media`, and `backend/scripts/backup.js`.
2. In the [Render dashboard](https://dashboard.render.com/), choose **New → Blueprint**, connect the repository, and select `render.yaml`.
3. Review the proposed **Starter web service in Singapore and 1 GB persistent disk** before launching. Both are paid resources; see [current pricing](https://render.com/pricing). A free service without persistent storage is unsuitable for this SQLite setup.
4. Render builds with `npm ci --omit=dev`, starts with `npm start`, and checks `/health`. Startup creates the schema and seeds published content on the persistent disk. It preserves existing accounts and scores on subsequent starts.
5. Copy the service's assigned URL, such as `https://YOUR-ACTUAL-SERVICE.onrender.com`. Open `/health` on that URL; expect `{"status":"ok","database":"ok"}`. The example hostname is a placeholder, not a deployed server.
6. In the app, open **Account & server**, enter that HTTPS URL, and tap **Check connection**. Create an account or sign in. Every player must use this same server URL. Then create a friend room and share its room code.

Render terminates HTTPS and forwards to the service's assigned `PORT`; the backend listens on `0.0.0.0`. Socket.IO uses the same hostname with secure WebSockets. `RENDER_EXTERNAL_URL` supplies the public origin automatically. No local firewall or router changes are needed.

## Configure browser access

Native Android clients do not require an entry in `CORS_ORIGINS`. For a separately hosted Flutter website, set `CORS_ORIGINS` in the Render environment to its exact HTTPS origin, for example `https://play.example.com`. Multiple origins are comma-separated. Wildcards and HTTP browser origins are rejected in production. If you add a custom API domain, set `PUBLIC_BASE_URL` to that HTTPS origin.

Build clients with the actual deployed backend URL:

```powershell
.\build-apk.ps1 -ApiBaseUrl 'https://YOUR-ACTUAL-SERVICE.onrender.com'
.\build-web.ps1 -ApiBaseUrl 'https://YOUR-ACTUAL-SERVICE.onrender.com'
```

The Android output is `dist/nepal-quest.apk`. Publish the contents of `mobile/build/web` to an HTTPS static host, then allow that site's origin on the backend. The Blueprint deploys the API and images; it does not deploy a Flutter website. A saved server address in an existing installation takes precedence over the build default; change it in Account & server if needed.

## Persistence and backups

The live database is `/var/data/nepal-quiz.sqlite`. Automatic SQLite-consistent backups run at startup and every 24 hours in `/var/data/backups`, retaining seven snapshots. A manual backup can be run from Render's service shell:

```sh
npm run backup
```

Backups on the same disk protect against application mistakes, not loss of that disk or account. Download a backup to separate storage regularly. Use a completed `.sqlite` backup, not the live database alone: the active database may have committed data in its WAL file. Do not publish backups in the repository or through the web server.

To bring existing local accounts online, first run `npm run backup` locally and transfer the resulting snapshot privately to the Render disk using [Render's supported file-transfer tools](https://render.com/docs/disks#transferring-files). Test it in a separate service/database path before switching the production `DATABASE_PATH`. Never overwrite a live database. A new server starts with new accounts unless you deliberately migrate a backup; bundled practice progress remains local to each device.

To restore, preserve the current database, stop the service's writes, and use a verified completed backup at a new database filename on the persistent disk. Set `DATABASE_PATH` to that filename and restart. Do not mix an old snapshot with another database's `-wal` or `-shm` files. Rotate `JWT_SECRET` if you need to invalidate existing login tokens.

## Operations

- Keep **one instance**. SQLite and the in-memory Socket.IO room adapter are designed for this setup. Multiple instances require a shared database and Socket.IO adapter before scaling.
- `TRUST_PROXY_HOPS=1` is for the Render edge proxy. When moving hosts, set it to the actual trusted proxy topology; never blindly trust arbitrary forwarding headers or expose the process around the proxy.
- Rate-limit errors return JSON with `Retry-After`. Clients must not automatically retry answer or account-creation POST requests.
- `/health` checks the database. Failed API responses include an `X-Request-Id` header that can be correlated with production error logs without logging passwords or tokens.
- Keep the generated `JWT_SECRET` stable across ordinary redeployments. Do not paste it into the app or source control.
- Render redeployments can interrupt a WebSocket connection. Room state is persisted, and clients reconnect and refresh through the room endpoint.

## Verification after launch

1. Check `/health` and `/api/config` from the public URL. The config should identify `service: nepal-quest` and `apiVersion: 1`.
2. Connect two devices using different networks, such as Wi-Fi and mobile data.
3. Create accounts, create and join a room, play a round, and check rankings.
4. Restart the service, sign in again, and confirm the same accounts and scores remain.
5. Run a backup and verify that it can be opened with SQLite before relying on it for recovery.

References: [Render Node deployment](https://render.com/docs/deploy-node-express-app), [persistent disks](https://render.com/docs/disks), [WebSockets](https://render.com/docs/websocket), [Express proxy settings](https://expressjs.com/en/guide/behind-proxies/).
