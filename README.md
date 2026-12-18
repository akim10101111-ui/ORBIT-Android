# TASKORA

TASKORA is being developed as a real marketplace for short paid tasks and freelance projects, with an Android client and a separately deployable API.

## Repository layout

- `app/` — Android WebView shell and bundled client.
- `server/` — Fastify + TypeScript API.
- `server/prisma/schema.prisma` — PostgreSQL data model.
- `docker-compose.yml` — local/self-hosted PostgreSQL and API stack.

## API capabilities in this backend foundation

- Email/password registration and login; Argon2id password hashing; short-lived JWT access tokens.
- User profiles and roles (user, moderator, administrator).
- Public task and project feeds with category filters and cursor pagination.
- Task posting, applications, selection, proof submission and escrow release.
- Project posting, proposals, contract creation, escrow reservation, work submission and approval.
- Wallet ledger with available and reserved balances; withdrawal requests are queued for review, not sent to a payment provider.
- Direct conversations and messages with membership checks.
- User reports, moderation queue and audit records.
- Request validation, rate limiting, security headers, CORS configuration and structured server logging.

## Run locally

Requirements: Docker Compose or PostgreSQL 16, Node.js 22+.

1. Copy `.env.example` to `.env`.
2. Set strong unique `POSTGRES_PASSWORD` and `JWT_SECRET` values (at least 32 characters).
3. Set `CORS_ORIGIN` to the exact web origin that will call the API.
4. Start the stack:

```bash
docker compose up --build -d
```

5. Check `http://localhost:8080/health`.

For API development without Docker:

```bash
cd server
npm install
npm run db:generate
npm run dev
```

Set `DATABASE_URL`, `JWT_SECRET`, `PORT`, `CORS_ORIGIN` in the environment first.

## API routes

- `POST /v1/auth/register`, `POST /v1/auth/login`, `GET/PATCH /v1/me`
- `GET/POST /v1/tasks`, `POST /v1/tasks/:taskId/applications`
- `POST /v1/task-applications/:applicationId/accept|submit|approve`
- `GET/POST /v1/projects`, `POST /v1/projects/:projectId/proposals`
- `POST /v1/projects/:projectId/accept/:proposalId`
- `POST /v1/contracts/:contractId/submit|approve`
- `GET /v1/wallet`, `POST /v1/wallet/withdrawals`
- `GET/POST /v1/conversations`, `GET/POST /v1/conversations/:conversationId/messages`
- `POST /v1/reports`, `GET/PATCH /v1/admin/reports/:reportId`

Protected routes require `Authorization: Bearer <access-token>`.

## Important production boundary

This repository now contains a real API and relational data model, but it is **not yet a publicly live marketplace**. It still needs deployment to a server, a production database, domain + HTTPS, email verification/password recovery, payment-provider onboarding and signed webhook processing, payout-provider integration, dispute workflows, file/object storage, monitoring, backups and legal/compliance review. No real card charging or bank payout is simulated or claimed.

The bundled Android WebView still opens its local asset. It must be configured with the deployed API origin and the client screens must be connected to these endpoints before the Android app uses shared accounts and server-backed data. Do not put database credentials or payment secrets in the Android app.

## Android build

GitHub Actions workflow: **TASKORA Android APK**.
API validation/build workflow: **TASKORA API CI**.
