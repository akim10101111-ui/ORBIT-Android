import "dotenv/config";
import Fastify from "fastify";
import cors from "@fastify/cors";
import helmet from "@fastify/helmet";
import jwt from "@fastify/jwt";
import rateLimit from "@fastify/rate-limit";
import { z, ZodError } from "zod";
import argon2 from "argon2";
import { prisma } from "./db.js";
import { authenticate, requireRole } from "./auth.js";
import { isHttpsUrl, parseCorsOrigins } from "./security.js";

const env = z.object({
  DATABASE_URL: z.string().min(1),
  JWT_SECRET: z.string().min(32),
  PORT: z.coerce.number().default(8080),
  CORS_ORIGIN: z.string().default("http://localhost:5173"),
  NODE_ENV: z.enum(["development", "test", "production"]).default("development")
}).parse(process.env);
const allowedOrigins = parseCorsOrigins(env.CORS_ORIGIN, env.NODE_ENV);

const app = Fastify({ logger: true, trustProxy: env.NODE_ENV === "production", bodyLimit: 1024 * 1024 });
await app.register(helmet);
await app.register(cors, { origin: allowedOrigins, credentials: true });
await app.register(rateLimit, { max: 120, timeWindow: "1 minute" });
await app.register(jwt, { secret: env.JWT_SECRET, sign: { expiresIn: "30m" } });

const money = z.number().finite().positive().max(10000000);
const id = z.string().min(1).max(64);
const auth = { preHandler: authenticate };
const fail = (reply: any, code: number, error: string) => reply.code(code).send({ error });
const safeUser = { id: true, displayName: true, avatarUrl: true, bio: true, createdAt: true } as const;

app.get("/health", async () => ({ status: "ok", service: "taskora-api", time: new Date().toISOString() }));
app.get("/ready", async (_req, reply) => {
  try {
    await prisma.$queryRawUnsafe("SELECT 1");
    return { status: "ready", database: "connected" };
  } catch {
    return reply.code(503).send({ status: "not_ready", database: "unavailable" });
  }
});
app.get("/v1/stats", async () => {
  const [openTasks, openProjects, completedTasks, completedContracts, paid] = await Promise.all([
    prisma.task.count({ where: { status: "OPEN" } }),
    prisma.project.count({ where: { status: "OPEN" } }),
    prisma.task.count({ where: { status: "COMPLETED" } }),
    prisma.contract.count({ where: { status: "APPROVED" } }),
    prisma.walletEntry.aggregate({ where: { type: "ESCROW_RELEASE", status: "POSTED" }, _sum: { amount: true } })
  ]);
  return { openTasks, openProjects, completedWork: completedTasks + completedContracts, paidOut: Number(paid._sum.amount ?? 0) };
});

app.post("/v1/auth/register", { config: { rateLimit: { max: 5, timeWindow: "1 hour" } } }, async (req, reply) => {
  const input = z.object({ email: z.string().email().max(254), password: z.string().min(10).max(128), displayName: z.string().trim().min(2).max(48) }).parse(req.body);
  const email = input.email.toLowerCase();
  if (await prisma.user.findUnique({ where: { email }, select: { id: true } })) return fail(reply, 409, "EMAIL_IN_USE");
  const passwordHash = await argon2.hash(input.password, { type: argon2.argon2id });
  try {
    const user = await prisma.user.create({ data: { email, passwordHash, displayName: input.displayName, wallet: { create: {} } }, select: { ...safeUser, email: true, role: true } });
    const token = app.jwt.sign({ id: user.id, email: user.email, role: user.role });
    return reply.code(201).send({ user, token, tokenType: "Bearer", expiresIn: 1800 });
  } catch (error: any) {
    if (error.code === "P2002") return fail(reply, 409, "EMAIL_IN_USE");
    throw error;
  }
});

app.post("/v1/auth/login", { config: { rateLimit: { max: 8, timeWindow: "15 minutes" } } }, async (req, reply) => {
  const input = z.object({ email: z.string().email(), password: z.string().min(1).max(128) }).parse(req.body);
  const user = await prisma.user.findUnique({ where: { email: input.email.toLowerCase() } });
  if (!user || user.status !== "ACTIVE" || !(await argon2.verify(user.passwordHash, input.password))) return fail(reply, 401, "INVALID_CREDENTIALS");
  const token = app.jwt.sign({ id: user.id, email: user.email, role: user.role });
  return { user: { id: user.id, email: user.email, displayName: user.displayName, avatarUrl: user.avatarUrl, bio: user.bio, role: user.role }, token, tokenType: "Bearer", expiresIn: 1800 };
});

app.get("/v1/me", auth, async req => {
  const user = await prisma.user.findUnique({ where: { id: req.user.id }, select: { ...safeUser, email: true, role: true, status: true, wallet: { select: { currency: true, balance: true, heldBalance: true } } } });
  return { user };
});
app.patch("/v1/me", auth, async (req, reply) => {
  const input = z.object({ displayName: z.string().trim().min(2).max(48).optional(), bio: z.string().max(500).optional(), avatarUrl: z.string().url().max(2048).refine(isHttpsUrl, "HTTPS_URL_REQUIRED").nullable().optional() }).strict().parse(req.body);
  const user = await prisma.user.update({ where: { id: req.user.id }, data: input, select: { ...safeUser, email: true, role: true } });
  return { user };
});

app.get("/v1/me/activity", auth, async req => {
  const [applications, proposals, ownedTasks, ownedProjects] = await Promise.all([
    prisma.taskApplication.findMany({ where: { userId: req.user.id }, orderBy: { updatedAt: "desc" }, take: 100, include: { task: { select: { id: true, title: true, reward: true, status: true, category: true, ownerId: true, owner: { select: safeUser } } } } }),
    prisma.proposal.findMany({ where: { userId: req.user.id }, orderBy: { updatedAt: "desc" }, take: 100, include: { project: { select: { id: true, title: true, budgetMin: true, budgetMax: true, status: true, category: true, ownerId: true } } } }),
    prisma.task.findMany({ where: { ownerId: req.user.id }, orderBy: { createdAt: "desc" }, take: 100, include: { applications: { orderBy: { createdAt: "asc" }, include: { user: { select: safeUser } } } } }),
    prisma.project.findMany({ where: { ownerId: req.user.id }, orderBy: { createdAt: "desc" }, take: 100, include: { proposals: { orderBy: { createdAt: "asc" }, include: { user: { select: safeUser } } } } })
  ]);
  const contracts = await prisma.contract.findMany({ where: { OR: [{ clientId: req.user.id }, { freelancerId: req.user.id }] }, orderBy: { createdAt: "desc" }, take: 100, include: { project: { select: { id: true, title: true } } } });
  return { applications, proposals, ownedTasks, ownedProjects, contracts };
});

app.get("/v1/tasks", async req => {
  const q = z.object({ category: z.string().max(40).optional(), cursor: id.optional(), limit: z.coerce.number().int().min(1).max(50).default(20) }).parse(req.query);
  const rows = await prisma.task.findMany({ where: { status: "OPEN", ...(q.category ? { category: q.category } : {}) }, take: q.limit + 1, ...(q.cursor ? { skip: 1, cursor: { id: q.cursor } } : {}), orderBy: { createdAt: "desc" }, include: { owner: { select: safeUser } } });
  const more = rows.length > q.limit;
  if (more) rows.pop();
  return { items: rows, nextCursor: more ? rows.at(-1)?.id ?? null : null };
});
app.post("/v1/tasks", auth, async (req, reply) => {
  const input = z.object({ title: z.string().trim().min(5).max(100), description: z.string().trim().min(20).max(5000), category: z.string().min(2).max(40), reward: money, estimatedMinutes: z.number().int().min(1).max(10080).optional(), requirements: z.string().max(3000).optional() }).parse(req.body);
  try {
    const task = await prisma.$transaction(async tx => {
      const wallet = await tx.wallet.findUnique({ where: { userId: req.user.id } });
      if (!wallet || Number(wallet.balance) < input.reward) throw new Error("INSUFFICIENT_FUNDS");
      await tx.wallet.update({ where: { id: wallet.id }, data: { balance: { decrement: input.reward }, heldBalance: { increment: input.reward } } });
      const created = await tx.task.create({ data: { ...input, ownerId: req.user.id }, include: { owner: { select: safeUser } } });
      await tx.walletEntry.create({ data: { walletId: wallet.id, type: "ESCROW_HOLD", amount: input.reward, description: "Резерв под мини-задание", referenceId: created.id } });
      return created;
    }, { isolationLevel: "Serializable" });
    return reply.code(201).send({ task });
  } catch (e: any) {
    if (e.message === "INSUFFICIENT_FUNDS") return fail(reply, 409, "INSUFFICIENT_FUNDS");
    throw e;
  }
});
app.get("/v1/tasks/:taskId/applications", auth, async (req, reply) => {
  const taskId = id.parse((req.params as any).taskId);
  const task = await prisma.task.findUnique({ where: { id: taskId }, select: { ownerId: true } });
  if (!task) return fail(reply, 404, "TASK_NOT_FOUND");
  if (task.ownerId !== req.user.id) return fail(reply, 403, "FORBIDDEN");
  const items = await prisma.taskApplication.findMany({ where: { taskId }, orderBy: { createdAt: "asc" }, include: { user: { select: safeUser } } });
  return { items };
});
app.post("/v1/tasks/:taskId/applications", auth, async (req, reply) => {
  const taskId = id.parse((req.params as any).taskId);
  const input = z.object({ message: z.string().max(1000).default("") }).parse(req.body ?? {});
  const task = await prisma.task.findUnique({ where: { id: taskId } });
  if (!task || task.status !== "OPEN") return fail(reply, 404, "TASK_NOT_AVAILABLE");
  if (task.ownerId === req.user.id) return fail(reply, 400, "CANNOT_APPLY_TO_OWN_TASK");
  try {
    const application = await prisma.taskApplication.create({ data: { taskId, userId: req.user.id, message: input.message } });
    return reply.code(201).send({ application });
  } catch (e: any) { if (e.code === "P2002") return fail(reply, 409, "ALREADY_APPLIED"); throw e; }
});

app.post("/v1/task-applications/:applicationId/accept", auth, async (req, reply) => {
  const applicationId = id.parse((req.params as any).applicationId);
  try {
    const application = await prisma.$transaction(async tx => {
      const current = await tx.taskApplication.findUnique({ where: { id: applicationId }, include: { task: true } });
      if (!current || current.task.ownerId !== req.user.id || current.task.status !== "OPEN" || current.status !== "PENDING") throw new Error("NOT_AVAILABLE");
      const accepted = await tx.taskApplication.update({ where: { id: applicationId }, data: { status: "ACCEPTED" } });
      await tx.taskApplication.updateMany({ where: { taskId: current.taskId, id: { not: applicationId }, status: "PENDING" }, data: { status: "REJECTED" } });
      await tx.task.update({ where: { id: current.taskId }, data: { status: "ASSIGNED" } });
      return accepted;
    }, { isolationLevel: "Serializable" });
    return { application };
  } catch { return fail(reply, 409, "APPLICATION_NOT_AVAILABLE"); }
});
app.post("/v1/task-applications/:applicationId/submit", auth, async (req, reply) => {
  const applicationId = id.parse((req.params as any).applicationId);
  const input = z.object({ proofUrl: z.string().url().max(2048).refine(isHttpsUrl, "HTTPS_URL_REQUIRED"), note: z.string().max(2000).default("") }).parse(req.body);
  try {
    const application = await prisma.$transaction(async tx => {
      const current = await tx.taskApplication.findUnique({ where: { id: applicationId }, include: { task: true } });
      if (!current || current.userId !== req.user.id || current.status !== "ACCEPTED" || current.task.status !== "ASSIGNED") throw new Error("NOT_AVAILABLE");
      const updated = await tx.taskApplication.update({ where: { id: applicationId }, data: { status: "SUBMITTED", submittedAt: new Date(), proofUrl: input.proofUrl } });
      await tx.task.update({ where: { id: current.taskId }, data: { status: "SUBMITTED" } });
      return updated;
    }, { isolationLevel: "Serializable" });
    return { application, note: input.note };
  } catch { return fail(reply, 409, "APPLICATION_NOT_AVAILABLE"); }
});
app.post("/v1/task-applications/:applicationId/approve", auth, async (req, reply) => {
  const applicationId = id.parse((req.params as any).applicationId);
  try {
    const application = await prisma.$transaction(async tx => {
      const current = await tx.taskApplication.findUnique({ where: { id: applicationId }, include: { task: true } });
      if (!current || current.task.ownerId !== req.user.id || current.status !== "SUBMITTED" || current.task.status !== "SUBMITTED") throw new Error("NOT_APPROVABLE");
      const payer = await tx.wallet.findUnique({ where: { userId: req.user.id } });
      const worker = await tx.wallet.findUnique({ where: { userId: current.userId } });
      const reward = current.task.reward;
      if (!payer || !worker || Number(payer.heldBalance) < Number(reward)) throw new Error("ESCROW_INCONSISTENT");
      await tx.wallet.update({ where: { id: payer.id }, data: { heldBalance: { decrement: reward } } });
      await tx.wallet.update({ where: { id: worker.id }, data: { balance: { increment: reward } } });
      await tx.walletEntry.create({ data: { walletId: worker.id, type: "ESCROW_RELEASE", amount: reward, description: "Оплата выполненного мини-задания", referenceId: current.taskId } });
      await tx.task.update({ where: { id: current.taskId }, data: { status: "COMPLETED" } });
      return tx.taskApplication.update({ where: { id: applicationId }, data: { status: "COMPLETED" } });
    }, { isolationLevel: "Serializable" });
    return { application, status: "PAID" };
  } catch { return fail(reply, 409, "SUBMISSION_NOT_APPROVABLE"); }
});

app.get("/v1/projects", async req => {
  const q = z.object({ category: z.string().max(40).optional(), cursor: id.optional(), limit: z.coerce.number().int().min(1).max(50).default(20) }).parse(req.query);
  const rows = await prisma.project.findMany({ where: { status: "OPEN", ...(q.category ? { category: q.category } : {}) }, take: q.limit + 1, ...(q.cursor ? { skip: 1, cursor: { id: q.cursor } } : {}), orderBy: { createdAt: "desc" }, include: { owner: { select: safeUser }, _count: { select: { proposals: true } } } });
  const more = rows.length > q.limit; if (more) rows.pop();
  return { items: rows, nextCursor: more ? rows.at(-1)?.id ?? null : null };
});
app.post("/v1/projects", auth, async (req, reply) => {
  const input = z.object({ title: z.string().trim().min(5).max(120), description: z.string().trim().min(30).max(8000), category: z.string().min(2).max(40), budgetMin: money, budgetMax: money, deadline: z.string().datetime().optional() }).refine(x => x.budgetMax >= x.budgetMin, "Invalid budget range").parse(req.body);
  const project = await prisma.project.create({ data: { ...input, ownerId: req.user.id, ...(input.deadline ? { deadline: new Date(input.deadline) } : {}) }, include: { owner: { select: safeUser } } });
  return reply.code(201).send({ project });
});
app.get("/v1/projects/:projectId/proposals", auth, async (req, reply) => {
  const projectId = id.parse((req.params as any).projectId);
  const project = await prisma.project.findUnique({ where: { id: projectId }, select: { ownerId: true } });
  if (!project) return fail(reply, 404, "PROJECT_NOT_FOUND");
  if (project.ownerId !== req.user.id) return fail(reply, 403, "FORBIDDEN");
  const items = await prisma.proposal.findMany({ where: { projectId }, orderBy: { createdAt: "asc" }, include: { user: { select: safeUser } } });
  return { items };
});
app.post("/v1/projects/:projectId/proposals", auth, async (req, reply) => {
  const projectId = id.parse((req.params as any).projectId);
  const input = z.object({ amount: money, message: z.string().trim().min(20).max(3000) }).parse(req.body);
  const project = await prisma.project.findUnique({ where: { id: projectId } });
  if (!project || project.status !== "OPEN") return fail(reply, 404, "PROJECT_NOT_AVAILABLE");
  if (project.ownerId === req.user.id) return fail(reply, 400, "CANNOT_PROPOSE_TO_OWN_PROJECT");
  if (input.amount < Number(project.budgetMin) || input.amount > Number(project.budgetMax)) return fail(reply, 400, "AMOUNT_OUTSIDE_BUDGET");
  try {
    const proposal = await prisma.proposal.create({ data: { ...input, projectId, userId: req.user.id } });
    return reply.code(201).send({ proposal });
  } catch (e: any) { if (e.code === "P2002") return fail(reply, 409, "ALREADY_PROPOSED"); throw e; }
});

// Accepting a proposal atomically reserves the client's funded wallet balance.
app.post("/v1/projects/:projectId/accept/:proposalId", auth, async (req, reply) => {
  const { projectId, proposalId } = z.object({ projectId: id, proposalId: id }).parse(req.params);
  try {
    const contract = await prisma.$transaction(async tx => {
      const project = await tx.project.findUnique({ where: { id: projectId } });
      const proposal = await tx.proposal.findUnique({ where: { id: proposalId } });
      if (!project || project.ownerId !== req.user.id || project.status !== "OPEN" || !proposal || proposal.projectId !== projectId || proposal.status !== "PENDING") throw new Error("INVALID_ACCEPTANCE");
      const wallet = await tx.wallet.findUnique({ where: { userId: req.user.id } });
      if (!wallet || Number(wallet.balance) < Number(proposal.amount)) throw new Error("INSUFFICIENT_FUNDS");
      await tx.wallet.update({ where: { id: wallet.id }, data: { balance: { decrement: proposal.amount }, heldBalance: { increment: proposal.amount } } });
      await tx.walletEntry.create({ data: { walletId: wallet.id, type: "ESCROW_HOLD", amount: proposal.amount, description: "Средства зарезервированы по проекту", referenceId: projectId } });
      await tx.proposal.update({ where: { id: proposalId }, data: { status: "ACCEPTED" } });
      await tx.proposal.updateMany({ where: { projectId, id: { not: proposalId }, status: "PENDING" }, data: { status: "REJECTED" } });
      await tx.project.update({ where: { id: projectId }, data: { status: "IN_PROGRESS" } });
      return tx.contract.create({ data: { projectId, proposalId, clientId: req.user.id, freelancerId: proposal.userId, amount: proposal.amount } });
    }, { isolationLevel: "Serializable" });
    return reply.code(201).send({ contract });
  } catch (e: any) { return fail(reply, 409, e.message === "INSUFFICIENT_FUNDS" ? "INSUFFICIENT_FUNDS" : "PROJECT_OR_PROPOSAL_NOT_AVAILABLE"); }
});
app.post("/v1/contracts/:contractId/submit", auth, async (req, reply) => {
  const contractId = id.parse((req.params as any).contractId);
  const input = z.object({ note: z.string().max(2000).default("") }).parse(req.body ?? {});
  const contract = await prisma.contract.findUnique({ where: { id: contractId } });
  if (!contract || contract.freelancerId !== req.user.id || contract.status !== "ACTIVE") return fail(reply, 404, "CONTRACT_NOT_AVAILABLE");
  const updated = await prisma.contract.update({ where: { id: contractId }, data: { status: "SUBMITTED", submittedAt: new Date() } });
  return { contract: updated, note: input.note };
});
app.post("/v1/contracts/:contractId/approve", auth, async (req, reply) => {
  const contractId = id.parse((req.params as any).contractId);
  try {
    const contract = await prisma.$transaction(async tx => {
      const c = await tx.contract.findUnique({ where: { id: contractId } });
      if (!c || c.clientId !== req.user.id || c.status !== "SUBMITTED") throw new Error("NOT_APPROVABLE");
      const clientWallet = await tx.wallet.findUnique({ where: { userId: c.clientId } });
      const workerWallet = await tx.wallet.findUnique({ where: { userId: c.freelancerId } });
      if (!clientWallet || !workerWallet || Number(clientWallet.heldBalance) < Number(c.amount)) throw new Error("ESCROW_INCONSISTENT");
      await tx.wallet.update({ where: { id: clientWallet.id }, data: { heldBalance: { decrement: c.amount } } });
      await tx.wallet.update({ where: { id: workerWallet.id }, data: { balance: { increment: c.amount } } });
      await tx.walletEntry.create({ data: { walletId: workerWallet.id, type: "ESCROW_RELEASE", amount: c.amount, description: "Оплата выполненного проекта", referenceId: c.id } });
      await tx.project.update({ where: { id: c.projectId }, data: { status: "COMPLETED" } });
      return tx.contract.update({ where: { id: c.id }, data: { status: "APPROVED", completedAt: new Date() } });
    }, { isolationLevel: "Serializable" });
    return { contract };
  } catch { return fail(reply, 409, "CONTRACT_NOT_APPROVABLE"); }
});

app.get("/v1/wallet", auth, async req => {
  const wallet = await prisma.wallet.findUnique({ where: { userId: req.user.id }, include: { entries: { orderBy: { createdAt: "desc" }, take: 50 } } });
  if (!wallet) return { wallet: null, earnedTotal: 0, earnedLast7Days: 0 };
  const lastWeek = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
  const [earnedTotal, earnedLast7Days] = await Promise.all([
    prisma.walletEntry.aggregate({
      where: { walletId: wallet.id, type: "ESCROW_RELEASE", status: "POSTED" },
      _sum: { amount: true }
    }),
    prisma.walletEntry.aggregate({
      where: { walletId: wallet.id, type: "ESCROW_RELEASE", status: "POSTED", createdAt: { gte: lastWeek } },
      _sum: { amount: true }
    })
  ]);
  return {
    wallet,
    earnedTotal: Number(earnedTotal._sum.amount ?? 0),
    earnedLast7Days: Number(earnedLast7Days._sum.amount ?? 0)
  };
});
app.post("/v1/wallet/topups", auth, async (_req, reply) =>
  fail(reply, 503, "PAYMENT_PROVIDER_NOT_CONFIGURED")
);
app.post("/v1/wallet/withdrawals", auth, async (_req, reply) =>
  fail(reply, 503, "PAYOUT_PROVIDER_NOT_CONFIGURED")
);

app.post("/v1/conversations", { ...auth, config: { rateLimit: { max: 20, timeWindow: "1 hour" } } }, async (req, reply) => {
  const input = z.object({
    recipientId: id,
    projectId: id.optional(),
    taskId: id.optional()
  }).strict().refine(value => Boolean(value.projectId) !== Boolean(value.taskId), "A conversation must reference exactly one project or task").parse(req.body);
  if (input.recipientId === req.user.id) return fail(reply, 400, "INVALID_RECIPIENT");
  const recipient = await prisma.user.findUnique({
    where: { id: input.recipientId, status: "ACTIVE" },
    select: { id: true }
  });
  if (!recipient) return fail(reply, 404, "USER_NOT_FOUND");

  if (input.projectId) {
    const project = await prisma.project.findUnique({
      where: { id: input.projectId },
      select: {
        ownerId: true,
        proposals: {
          where: { userId: { in: [req.user.id, input.recipientId] } },
          select: { userId: true }
        },
        contract: { select: { clientId: true, freelancerId: true } }
      }
    });
    if (!project) return fail(reply, 404, "PROJECT_NOT_FOUND");
    const proposalUsers = project.proposals.map(item => item.userId);
    const contractPair = Boolean(project.contract &&
      [project.contract.clientId, project.contract.freelancerId].includes(req.user.id) &&
      [project.contract.clientId, project.contract.freelancerId].includes(input.recipientId));
    const ownerApplicantPair =
      (req.user.id === project.ownerId && proposalUsers.includes(input.recipientId)) ||
      (input.recipientId === project.ownerId && proposalUsers.includes(req.user.id));
    if (!contractPair && !ownerApplicantPair) return fail(reply, 403, "PROJECT_CONVERSATION_FORBIDDEN");
  }

  if (input.taskId) {
    const task = await prisma.task.findUnique({
      where: { id: input.taskId },
      select: {
        ownerId: true,
        applications: {
          where: { userId: { in: [req.user.id, input.recipientId] } },
          select: { userId: true }
        }
      }
    });
    if (!task) return fail(reply, 404, "TASK_NOT_FOUND");
    const applicantIds = task.applications.map(item => item.userId);
    const ownerApplicantPair =
      (req.user.id === task.ownerId && applicantIds.includes(input.recipientId)) ||
      (input.recipientId === task.ownerId && applicantIds.includes(req.user.id));
    if (!ownerApplicantPair) return fail(reply, 403, "TASK_CONVERSATION_FORBIDDEN");
  }

  const includeMembers = { members: { include: { user: { select: safeUser } } } };
  const existing = await prisma.conversation.findFirst({
    where: {
      projectId: input.projectId ?? null,
      taskId: input.taskId ?? null,
      AND: [
        { members: { some: { userId: req.user.id } } },
        { members: { some: { userId: input.recipientId } } }
      ]
    },
    include: includeMembers
  });
  if (existing) return { conversation: existing, reused: true };

  const conversation = await prisma.conversation.create({
    data: {
      projectId: input.projectId,
      taskId: input.taskId,
      members: { create: [{ userId: req.user.id }, { userId: input.recipientId }] }
    },
    include: includeMembers
  });
  return reply.code(201).send({ conversation, reused: false });
});
app.get("/v1/conversations", auth, async req => {
  const items = await prisma.conversation.findMany({ where: { members: { some: { userId: req.user.id } } }, orderBy: { updatedAt: "desc" }, include: { members: { include: { user: { select: safeUser } } }, messages: { take: 1, orderBy: { createdAt: "desc" } } } });
  return { items };
});
app.get("/v1/conversations/:conversationId/messages", auth, async (req, reply) => {
  const conversationId = id.parse((req.params as any).conversationId);
  const member = await prisma.conversationMember.findUnique({ where: { conversationId_userId: { conversationId, userId: req.user.id } } });
  if (!member) return fail(reply, 403, "NOT_A_CONVERSATION_MEMBER");
  const items = await prisma.message.findMany({ where: { conversationId }, orderBy: { createdAt: "asc" }, take: 100, include: { sender: { select: safeUser } } });
  return { items };
});
app.post("/v1/conversations/:conversationId/messages", { ...auth, config: { rateLimit: { max: 40, timeWindow: "1 minute" } } }, async (req, reply) => {
  const conversationId = id.parse((req.params as any).conversationId);
  const input = z.object({ body: z.string().trim().min(1).max(4000) }).parse(req.body);
  const member = await prisma.conversationMember.findUnique({ where: { conversationId_userId: { conversationId, userId: req.user.id } } });
  if (!member) return fail(reply, 403, "NOT_A_CONVERSATION_MEMBER");
  const message = await prisma.$transaction(async tx => {
    const created = await tx.message.create({ data: { conversationId, senderId: req.user.id, body: input.body }, include: { sender: { select: safeUser } } });
    await tx.conversation.update({ where: { id: conversationId }, data: { updatedAt: new Date() } });
    return created;
  });
  return reply.code(201).send({ message });
});

app.post("/v1/reports", { ...auth, config: { rateLimit: { max: 5, timeWindow: "1 hour" } } }, async (req, reply) => {
  const input = z.object({ targetType: z.enum(["USER", "TASK", "PROJECT", "MESSAGE"]), targetId: id, reason: z.string().min(3).max(100), details: z.string().max(2000).default("") }).parse(req.body);
  const report = await prisma.report.create({ data: { ...input, authorId: req.user.id } });
  return reply.code(201).send({ report });
});

app.get("/v1/support/tickets", auth, async req => {
  const staff = req.user.role === "MODERATOR" || req.user.role === "ADMIN";
  const items = await prisma.supportTicket.findMany({
    where: staff ? { status: { in: ["OPEN", "IN_PROGRESS"] } } : { userId: req.user.id },
    orderBy: { updatedAt: "desc" },
    take: 100,
    include: { user: { select: safeUser } }
  });
  return { items };
});

app.post("/v1/support/tickets", { ...auth, config: { rateLimit: { max: 5, timeWindow: "1 hour" } } }, async (req, reply) => {
  const input = z.object({
    title: z.string().trim().min(5).max(120),
    category: z.enum(["ACCOUNT", "TASK", "PROJECT", "PAYMENT", "SAFETY", "OTHER"]),
    message: z.string().trim().min(20).max(4000)
  }).strict().parse(req.body);
  const ticket = await prisma.supportTicket.create({
    data: { ...input, userId: req.user.id },
    select: { id: true, title: true, category: true, message: true, status: true, createdAt: true, updatedAt: true }
  });
  return reply.code(201).send({ ticket });
});

app.patch("/v1/support/tickets/:ticketId", {
  ...auth,
  preHandler: [authenticate, requireRole("MODERATOR", "ADMIN")]
}, async (req, reply) => {
  const ticketId = id.parse((req.params as any).ticketId);
  const input = z.object({ status: z.enum(["IN_PROGRESS", "RESOLVED", "CLOSED"]) }).strict().parse(req.body);
  const ticket = await prisma.supportTicket.update({
    where: { id: ticketId },
    data: input,
    include: { user: { select: safeUser } }
  });
  await prisma.auditLog.create({
    data: { actorId: req.user.id, action: "SUPPORT_TICKET_STATUS_CHANGED", entity: "SupportTicket", entityId: ticketId, metadata: input }
  });
  return { ticket };
});
app.get("/v1/admin/reports", { ...auth, preHandler: [authenticate, requireRole("MODERATOR", "ADMIN")] }, async req => {
  const items = await prisma.report.findMany({ where: { status: { in: ["OPEN", "REVIEWING"] } }, orderBy: { createdAt: "asc" }, take: 100, include: { author: { select: safeUser } } });
  return { items };
});
app.patch("/v1/admin/reports/:reportId", { ...auth, preHandler: [authenticate, requireRole("MODERATOR", "ADMIN")] }, async (req, reply) => {
  const reportId = id.parse((req.params as any).reportId);
  const input = z.object({ status: z.enum(["REVIEWING", "RESOLVED", "DISMISSED"]) }).parse(req.body);
  const report = await prisma.report.update({ where: { id: reportId }, data: input });
  await prisma.auditLog.create({ data: { actorId: req.user.id, action: "REPORT_STATUS_CHANGED", entity: "Report", entityId: reportId, metadata: input } });
  return { report };
});

app.setErrorHandler((error, _req, reply) => {
  if (error instanceof ZodError) return reply.code(400).send({ error: "VALIDATION_ERROR", details: error.issues.map(i => ({ path: i.path.join("."), message: i.message })) });
  app.log.error(error);
  return reply.code(500).send({ error: "INTERNAL_SERVER_ERROR" });
});
app.addHook("onClose", async () => { await prisma.$disconnect(); });
await app.listen({ port: env.PORT, host: "0.0.0.0" });
