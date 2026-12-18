import type { FastifyRequest, FastifyReply } from "fastify";
import { prisma } from "./db.js";

export type SessionUser = { id: string; email: string; role: "USER" | "MODERATOR" | "ADMIN" };
declare module "@fastify/jwt" {
  interface FastifyJWT { user: SessionUser }
}
export async function authenticate(req: FastifyRequest, reply: FastifyReply) {
  try {
    await req.jwtVerify();
    const user = await prisma.user.findUnique({ where: { id: req.user.id }, select: { id: true, email: true, role: true, status: true } });
    if (!user || user.status !== "ACTIVE") return reply.code(401).send({ error: "ACCOUNT_UNAVAILABLE" });
    req.user = { id: user.id, email: user.email, role: user.role };
  } catch {
    return reply.code(401).send({ error: "UNAUTHORIZED" });
  }
}
export function requireRole(...roles: SessionUser["role"][]) {
  return async (req: FastifyRequest, reply: FastifyReply) => {
    if (!roles.includes(req.user.role)) return reply.code(403).send({ error: "FORBIDDEN" });
  };
}
