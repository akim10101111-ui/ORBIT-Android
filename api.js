(() => {
  const BASE_KEY = "taskora.api.base";
  const TOKEN_KEY = "taskora.api.token";
  const USER_KEY = "taskora.api.user";
  const defaultBase = (() => {
    if (location.hostname === "localhost" || location.hostname === "127.0.0.1") return "http://localhost:8080";
    if (location.protocol === "https:" && location.hostname !== "appassets.androidplatform.net") return location.protocol + "//api." + location.hostname;
    return "";
  })();
  const getBase = () => (localStorage.getItem(BASE_KEY) || defaultBase).replace(/\/+$/, "");
  const getToken = () => localStorage.getItem(TOKEN_KEY) || "";
  const getUser = () => {
    try { return JSON.parse(localStorage.getItem(USER_KEY) || "null"); }
    catch { return null; }
  };
  const setSession = data => {
    localStorage.setItem(TOKEN_KEY, data.token);
    localStorage.setItem(USER_KEY, JSON.stringify(data.user));
  };
  async function request(path, options = {}) {
    const base = getBase();
    if (!base) throw new Error("Сначала укажи адрес API-сервера");
    const headers = { "Content-Type": "application/json", ...(options.headers || {}) };
    if (getToken()) headers.Authorization = "Bearer " + getToken();
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 15000);
    let response;
    try {
      response = await fetch(base + path, {
        method: options.method || "GET",
        headers,
        signal: controller.signal,
        ...(options.body !== undefined ? { body: JSON.stringify(options.body) } : {})
      });
    } catch (error) {
      if (error?.name === "AbortError") throw new Error("Сервер не ответил за 15 секунд");
      throw new Error("Не удалось связаться с сервером");
    } finally { clearTimeout(timeout); }
    const data = await response.json().catch(() => ({}));
    if (!response.ok) {
      const messages = {
        INVALID_CREDENTIALS: "Неверная почта или пароль",
        EMAIL_IN_USE: "Этот адрес уже зарегистрирован",
        UNAUTHORIZED: "Сессия истекла. Войди снова",
        INSUFFICIENT_FUNDS: "Недостаточно средств на балансе"
      };
      throw new Error(messages[data.error] || data.error || "Ошибка сервера: " + response.status);
    }
    return data;
  }
  window.TaskoraAPI = {
    getBase,
    getToken,
    getUser,
    configure(value) {
      const url = String(value || "").trim().replace(/\/+$/, "");
      if (!/^https:\/\//i.test(url) && !/^http:\/\/localhost(?::\d+)?$/i.test(url)) {
        throw new Error("Нужен HTTPS-адрес API (для локальной разработки — http://localhost)");
      }
      localStorage.setItem(BASE_KEY, url);
      return url;
    },
    async login(email, password) {
      const data = await request("/v1/auth/login", { method: "POST", body: { email, password } });
      setSession(data);
      return data.user;
    },
    async register(displayName, email, password) {
      const data = await request("/v1/auth/register", { method: "POST", body: { displayName, email, password } });
      setSession(data);
      return data.user;
    },
    async me() {
      const data = await request("/v1/me");
      localStorage.setItem(USER_KEY, JSON.stringify(data.user));
      return data.user;
    },
    async updateProfile(payload) {
      const data = await request("/v1/me", { method: "PATCH", body: payload });
      localStorage.setItem(USER_KEY, JSON.stringify(data.user));
      return data.user;
    },
    async activity() { return request("/v1/me/activity"); },
    async stats() { return request("/v1/stats"); },
    async listTasks() { return request("/v1/tasks"); },
    async listProjects() { return request("/v1/projects"); },
    async createTask(payload) { return request("/v1/tasks", { method: "POST", body: payload }); },
    async applyTask(taskId, message = "") { return request("/v1/tasks/" + encodeURIComponent(taskId) + "/applications", { method: "POST", body: { message } }); },
    async acceptTaskApplication(applicationId) { return request("/v1/task-applications/" + encodeURIComponent(applicationId) + "/accept", { method: "POST", body: {} }); },
    async submitTaskApplication(applicationId, proofUrl, note = "") { return request("/v1/task-applications/" + encodeURIComponent(applicationId) + "/submit", { method: "POST", body: { proofUrl, note } }); },
    async approveTaskApplication(applicationId) { return request("/v1/task-applications/" + encodeURIComponent(applicationId) + "/approve", { method: "POST", body: {} }); },
    async propose(projectId, amount, message) { return request("/v1/projects/" + encodeURIComponent(projectId) + "/proposals", { method: "POST", body: { amount, message } }); },
    async acceptProposal(projectId, proposalId) { return request("/v1/projects/" + encodeURIComponent(projectId) + "/accept/" + encodeURIComponent(proposalId), { method: "POST", body: {} }); },
    async submitContract(contractId, note = "") { return request("/v1/contracts/" + encodeURIComponent(contractId) + "/submit", { method: "POST", body: { note } }); },
    async approveContract(contractId) { return request("/v1/contracts/" + encodeURIComponent(contractId) + "/approve", { method: "POST", body: {} }); },
    async createProject(payload) { return request("/v1/projects", { method: "POST", body: payload }); },
    async getWallet() { return request("/v1/wallet"); },
    async requestWithdrawal(payload) { return request("/v1/wallet/withdrawals", { method: "POST", body: payload }); },
    async conversations() { return request("/v1/conversations"); },
    async messages(conversationId) { return request("/v1/conversations/" + encodeURIComponent(conversationId) + "/messages"); },
    async sendMessage(conversationId, body) { return request("/v1/conversations/" + encodeURIComponent(conversationId) + "/messages", { method: "POST", body: { body } }); },
    async startConversation(recipientId, projectId, taskId) { return request("/v1/conversations", { method: "POST", body: { recipientId, ...(projectId ? { projectId } : {}), ...(taskId ? { taskId } : {}) } }); },
    async submitReport(targetType, targetId, reason, details = "") { return request("/v1/reports", { method: "POST", body: { targetType, targetId, reason, details } }); },
    async supportTickets() { return request("/v1/support/tickets"); },
    async createSupportTicket(payload) { return request("/v1/support/tickets", { method: "POST", body: payload }); },
    async updateSupportTicket(ticketId, status) { return request("/v1/support/tickets/" + encodeURIComponent(ticketId), { method: "PATCH", body: { status } }); },
    async adminReports() { return request("/v1/admin/reports"); },
    async updateReport(reportId, status) { return request("/v1/admin/reports/" + encodeURIComponent(reportId), { method: "PATCH", body: { status } }); },
    logout() {
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(USER_KEY);
    }
  };
})();
