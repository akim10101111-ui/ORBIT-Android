import { describe, expect, it } from "vitest";
import { isHttpsUrl, parseCorsOrigins } from "./security.js";

describe("parseCorsOrigins", () => {
  it("accepts HTTPS website and Android origins", () => { expect(parseCorsOrigins("https://site.example,https://appassets.androidplatform.net", "production")).toHaveLength(2); });
  it("rejects wildcard origins", () => { expect(() => parseCorsOrigins("*", "production")).toThrow(); });
  it("rejects non-HTTPS production origins", () => { expect(() => parseCorsOrigins("http://site.example", "production")).toThrow(); });
  it("allows localhost HTTP only in development", () => { expect(parseCorsOrigins("http://localhost:5173", "development")).toEqual(["http://localhost:5173"]); expect(() => parseCorsOrigins("http://localhost:5173", "production")).toThrow(); });
  it("rejects paths and credentials", () => { expect(() => parseCorsOrigins("https://site.example/path", "production")).toThrow(); expect(() => parseCorsOrigins("https://user:pass@site.example", "production")).toThrow(); });
});
describe("isHttpsUrl", () => {
  it("accepts HTTPS", () => { expect(isHttpsUrl("https://files.example/result.png")).toBe(true); });
  it("rejects HTTP, javascript and malformed values", () => { expect(isHttpsUrl("http://files.example/a")).toBe(false); expect(isHttpsUrl("javascript:alert(1)")).toBe(false); expect(isHttpsUrl("no url")).toBe(false); });
});
