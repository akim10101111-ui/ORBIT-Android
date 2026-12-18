# TASKORA

TASKORA is a marketplace project for short paid tasks and freelance projects, with an Android client and a separately deployable API.

## Repository layout
- `app/` — Android WebView shell and bundled client.
- `index.html`, `styles.css`, `app.js`, `api.js` — modular web client.
- `manifest.webmanifest`, `sw.js` — installable web app and cached application shell.
- `server/` — Fastify + TypeScript API.
- `server/prisma/schema.prisma` — PostgreSQL data model.
- `docker-compose.yml` — local/self-hosted PostgreSQL and API stack.

## Backend foundation
- Email/password registration and login with Argon2id password hashing and short-lived JWT access tokens.
- User profiles and roles (user, moderator, administrator).
- Public task and project feeds with category filters and cursor pagination.
- Funded task creation, applications, applicant review, selection, proof submission and escrow release.
- Project posting, proposals, contract creation, escrow reservation, work submission and approval.
- Wallet ledger with available and reserved balances.
- Direct conversations and messages with membership checks.
- User reports, moderation queue, support tickets and audit records.
- Request validation, per-route rate limits, explicit HTTPS production CORS allowlists, security headers, HTTPS-only external profile/proof URLs, database readiness checks and structured logging.

## Full-stack deployment

The repository includes a single Docker Compose stack for PostgreSQL, the Fastify API, the web client and Caddy HTTPS reverse proxy. The browser client automatically uses `https://api.<website-host>`; the Android WebView can be configured under Profile → Server connection.

A static-site deployment alone does not make the marketplace live: the API and PostgreSQL database must also be deployed.

## Run locally
Requirements for the complete stack: Docker Compose v2, a public domain, DNS access and a server with ports 80/443 available. For backend-only development: PostgreSQL 16 and Node.js 22+.

1. Copy `.env.example` to `.env`.
2. Set real `DOMAIN`, `API_DOMAIN` and `ACME_EMAIL` values. Point DNS A/AAAA records for both hostnames to the server and allow inbound ports 80/443.
3. Generate separate secrets with `openssl rand -hex 32`; set `POSTGRES_PASSWORD` and `JWT_SECRET` in `.env`.
4. Keep `CORS_ORIGIN` limited to the exact web origin and `https://appassets.androidplatform.net`.
5. Start the complete stack with `docker compose up --build -d`.
6. Open `https://<DOMAIN>`; the API is served at `https://<API_DOMAIN>` and its database readiness probe is `/ready`.

For API development without Docker, set `DATABASE_URL`, `JWT_SECRET`, `PORT`, `CORS_ORIGIN`, then run:

```bash
cd server
npm install
npm run db:generate
npm run dev
```

## API routes
- `POST /v1/auth/register`, `POST /v1/auth/login`, `GET/PATCH /v1/me`, `GET /v1/me/activity`
- `GET/POST /v1/tasks`, `GET /v1/tasks/:taskId/applications`, `POST /v1/tasks/:taskId/applications`
- `POST /v1/task-applications/:applicationId/accept|submit|approve`
- `GET/POST /v1/projects`, `GET /v1/projects/:projectId/proposals`, `POST /v1/projects/:projectId/proposals`
- `POST /v1/projects/:projectId/accept/:proposalId`
- `POST /v1/contracts/:contractId/submit|approve`
- `GET /v1/wallet`, `POST /v1/wallet/topups`, `POST /v1/wallet/withdrawals`
- `GET/POST /v1/conversations`, `GET/POST /v1/conversations/:conversationId/messages`
- `POST /v1/reports`, `GET/PATCH /v1/admin/reports/:reportId`

Protected routes require `Authorization: Bearer <access-token>`.

## Production boundary
This is a backend foundation, not a publicly live marketplace yet. It still needs deployment, a production database, domain + HTTPS, email verification/password recovery, payment-provider onboarding and signed webhook processing, payout-provider integration, dispute workflows, file/object storage, monitoring, backups and legal/compliance review. Top-up and payout endpoints deliberately return `503` until real providers are configured; no money movement is faked.

The Android WebView opens the same modular client from local assets. Set the deployed API origin under Profile → Server connection on Android. Never place database credentials, JWT signing secrets or payment-provider secrets in the client.

GitHub Actions runs **TASKORA Android APK** and **TASKORA API CI** independently. Android `versionCode` increases with each Actions run. To enable seamless APK updates over an existing installation, configure the same persistent Android keystore as repository secrets: `TASKORA_KEYSTORE_BASE64` (base64-encoded JKS), `TASKORA_STORE_PASSWORD`, `TASKORA_KEY_ALIAS`, and `TASKORA_KEY_PASSWORD`. Without those secrets the workflow falls back to the temporary CI debug signing key; that build is suitable for a fresh test install, not guaranteed in-place upgrades.


## Client and security checks

- The client contains no sample task feed, sample projects or fabricated wallet figures; marketplace data comes from the API.
- API requests time out after 15 seconds. The PWA caches only its application shell; protected actions still require the API.
- Web and Android client assets are compared byte-for-byte during Android CI.
- Run `cd server && npm test` for CORS/URL security tests.
- No application can be guaranteed unhackable. Production still requires managed secrets, database backups, monitoring, dependency updates, email verification, password recovery, dispute workflows, file storage and an independent security review.


Support requests are stored in PostgreSQL. Users can review ticket status; moderators and administrators can process the support queue. The client includes explanations of task/project payment workflows and warnings against sharing passwords or payment credentials.

The Compose proxy obtains and renews TLS certificates through ACME. CORS is not wildcarded: set `CORS_ORIGIN` to your exact public web origin plus `https://appassets.androidplatform.net`. PostgreSQL is not exposed directly to the internet.
