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
- User reports, moderation queue and audit records.
- Request validation, per-route rate limits, explicit HTTPS production CORS allowlists, security headers, HTTPS-only external profile/proof URLs, database readiness checks and structured logging.

## Deploy the website\n\nThe root client assets (`index.html`, `styles.css`, `app.js`, `api.js`, `manifest.webmanifest`, `sw.js`) are mirrored byte-for-byte in the Android assets directory. They can be deployed as a static site (for example, GitHub Pages, Cloudflare Pages, or Vercel). After deployment, open Profile → Server connection and set the public HTTPS API URL. Configure `CORS_ORIGIN` on the API to the exact website origin; the Android WebView origin is `https://appassets.androidplatform.net`.\n\nA static-site deployment alone does not make the marketplace live: the API and PostgreSQL database must also be deployed.\n\n## Run locally
Requirements: Docker Compose or PostgreSQL 16, Node.js 22+.

1. Copy `.env.example` to `.env`.
2. Set strong unique `POSTGRES_PASSWORD` and `JWT_SECRET` values (at least 32 characters).
3. Set `CORS_ORIGIN` to the exact web origin that will call the API.
4. Start the stack:

```bash
docker compose up --build -d
```

5. Check `http://localhost:8080/health`.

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

The Android WebView opens the same modular client from local assets. Configure the deployed API origin under Profile → Server connection before shared accounts and server-backed data can be used. Never place database credentials, JWT signing secrets or payment-provider secrets in the client. Never put database credentials or payment secrets in the Android app.

GitHub Actions runs **TASKORA Android APK** and **TASKORA API CI** independently.


## Client and security checks

- The client contains no sample task feed, sample projects or fabricated wallet figures; marketplace data comes from the API.
- API requests time out after 15 seconds. The PWA caches only its application shell; protected actions still require the API.
- Web and Android client assets are compared byte-for-byte during Android CI.
- Run `cd server && npm test` for CORS/URL security tests.
- No application can be guaranteed unhackable. Production still requires managed secrets, database backups, monitoring, dependency updates, email verification, password recovery, dispute workflows, file storage and an independent security review.
