(() => {
  const API = "/api/v1";
  const STORAGE_KEY = "snapsense_web_session_v1";
  const CATEGORIES = [
    [null, "All"],
    ["NOTICE", "Notices"],
    ["DOCUMENT", "Documents"],
    ["RECEIPT", "Bills"],
    ["MEDICINE_LABEL", "Labels"],
    ["EDUCATIONAL", "Study"],
    ["PRODUCT", "Products"],
  ];

  const state = {
    accessToken: null,
    refreshToken: null,
    user: null,
    authMode: "login",
    selectedBlob: null,
    selectedName: "scan.jpg",
    previewObjectUrl: null,
    currentAnalysis: null,
    historyCategory: null,
    voiceReplies: false,
    theme: "system",
    recognition: null,
    isListening: false,
    blobUrls: [],
    installPromptEvent: null,
  };

  const $ = (id) => document.getElementById(id);

  function saveSession() {
    localStorage.setItem(
      STORAGE_KEY,
      JSON.stringify({
        accessToken: state.accessToken,
        refreshToken: state.refreshToken,
        theme: state.theme,
        voiceReplies: state.voiceReplies,
      })
    );
  }

  function loadSession() {
    try {
      const raw = JSON.parse(localStorage.getItem(STORAGE_KEY) || "{}");
      state.accessToken = raw.accessToken || null;
      state.refreshToken = raw.refreshToken || null;
      state.theme = raw.theme || "system";
      state.voiceReplies = Boolean(raw.voiceReplies);
    } catch {
      localStorage.removeItem(STORAGE_KEY);
    }
    applyTheme(state.theme);
  }

  function applyTheme(theme) {
    state.theme = theme;
    document.documentElement.setAttribute("data-theme", theme);
    if ($("setting-theme")) $("setting-theme").value = theme;
  }

  function clearSession() {
    state.accessToken = null;
    state.refreshToken = null;
    state.user = null;
    state.currentAnalysis = null;
    revokeBlobUrls();
    saveSession();
  }

  function revokeBlobUrls() {
    state.blobUrls.forEach((u) => URL.revokeObjectURL(u));
    state.blobUrls = [];
  }

  let toastTimer = null;
  function showToast(msg) {
    const el = $("toast");
    el.textContent = msg;
    el.classList.remove("hidden");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.add("hidden"), 2800);
  }

  function showView(name) {
    ["auth", "home", "result", "history", "settings"].forEach((v) => {
      $(`view-${v}`).classList.toggle("hidden", v !== name);
    });
    $("topbar-actions").classList.toggle("hidden", name === "auth");
  }

  async function apiFetch(path, options = {}, allowRetry = true) {
    const headers = new Headers(options.headers || {});
    if (state.accessToken) headers.set("Authorization", `Bearer ${state.accessToken}`);
    const res = await fetch(`${API}${path}`, { ...options, headers });

    if (res.status === 401 && allowRetry && state.refreshToken && !path.startsWith("/auth/")) {
      const ok = await tryRefreshToken();
      if (ok) return apiFetch(path, options, false);
      clearSession();
      showView("auth");
      throw new Error("Session expired. Please sign in again.");
    }
    return res;
  }

  async function tryRefreshToken() {
    try {
      const res = await fetch(`${API}/auth/refresh`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ refresh_token: state.refreshToken }),
      });
      if (!res.ok) return false;
      const data = await res.json();
      state.accessToken = data.access_token;
      state.refreshToken = data.refresh_token;
      state.user = data.user;
      saveSession();
      return true;
    } catch {
      return false;
    }
  }

  async function readError(res) {
    try {
      const body = await res.json();
      return body.detail || `Request failed (HTTP ${res.status})`;
    } catch {
      return `Request failed (HTTP ${res.status})`;
    }
  }

  async function loadProtectedImage(relativeUrl, imgEl) {
    try {
      const res = await fetch(relativeUrl, {
        headers: state.accessToken ? { Authorization: `Bearer ${state.accessToken}` } : {},
      });
      if (!res.ok) return;
      const blob = await res.blob();
      const url = URL.createObjectURL(blob);
      state.blobUrls.push(url);
      imgEl.src = url;
    } catch {
      // Leave placeholder background cleanly.
    }
  }

  function speakText(text) {
    if (!("speechSynthesis" in window)) {
      showToast("Text-to-speech is not supported in this browser.");
      return;
    }
    window.speechSynthesis.cancel();
    window.speechSynthesis.speak(new SpeechSynthesisUtterance(text));
  }

  async function checkHealth() {
    const pill = $("ai-status-pill");
    try {
      const res = await fetch(`${API}/health`);
      const data = await res.json();
      if (data.ai_configured) {
        pill.textContent = `Live · ${data.model}`;
        pill.className = "status-pill status-ok";
        $("ai-warning-banner").classList.add("hidden");
      } else {
        pill.textContent = "API Live · Add GEMINI_API_KEY";
        pill.className = "status-pill status-warn";
        $("ai-warning-banner").classList.remove("hidden");
      }
    } catch {
      pill.textContent = "Backend unreachable";
      pill.className = "status-pill status-warn";
    }
  }

  function formatBytes(n) {
    if (n >= 1024 * 1024) return `${(n / (1024 * 1024)).toFixed(2)} MB`;
    return `${Math.round(n / 1024)} KB`;
  }

  async function compressImage(file) {
    const bitmap = await createImageBitmap(file);
    const maxEdge = 1280;
    const scale = Math.min(1, maxEdge / Math.max(bitmap.width, bitmap.height));
    const width = Math.max(1, Math.round(bitmap.width * scale));
    const height = Math.max(1, Math.round(bitmap.height * scale));
    const canvas = document.createElement("canvas");
    canvas.width = width;
    canvas.height = height;
    const ctx = canvas.getContext("2d");
    ctx.drawImage(bitmap, 0, 0, width, height);
    bitmap.close();

    let quality = 0.85;
    let blob = await new Promise((r) => canvas.toBlob(r, "image/jpeg", quality));
    while (blob && blob.size > 600 * 1024 && quality > 0.4) {
      quality -= 0.1;
      blob = await new Promise((r) => canvas.toBlob(r, "image/jpeg", quality));
    }
    return { blob, width, height };
  }

  async function handleFileSelected(file) {
    if (!file) return;
    $("analyze-error").classList.add("hidden");
    try {
      const { blob, width, height } = await compressImage(file);
      if (state.previewObjectUrl) URL.revokeObjectURL(state.previewObjectUrl);
      state.selectedBlob = blob;
      state.selectedName = (file.name || "scan.jpg").replace(/\.[^.]+$/, "") + ".jpg";
      state.previewObjectUrl = URL.createObjectURL(blob);
      $("preview-img").src = state.previewObjectUrl;
      $("preview-meta").textContent = `Ready: ${formatBytes(file.size)} → ${formatBytes(blob.size)} · ${width}×${height} px`;
      $("preview-panel").classList.remove("hidden");
    } catch {
      showToast("Could not read this file. Please choose a JPEG, PNG, or WebP image.");
    }
  }

  function clearPreview() {
    if (state.previewObjectUrl) URL.revokeObjectURL(state.previewObjectUrl);
    state.previewObjectUrl = null;
    state.selectedBlob = null;
    $("input-camera").value = "";
    $("input-gallery").value = "";
    $("preview-ocr").value = "";
    $("preview-panel").classList.add("hidden");
    $("analyze-error").classList.add("hidden");
  }

  function renderAnalysisItemCard(item) {
    const card = document.createElement("div");
    card.className = "history-item";
    card.addEventListener("click", () => openAnalysis(item.id));

    const img = document.createElement("img");
    img.alt = item.title;
    loadProtectedImage(item.thumbnail_url, img);

    const body = document.createElement("div");
    body.className = "history-item-body";
    const cat = document.createElement("div");
    cat.className = "eyebrow";
    cat.textContent = item.category.replace(/_/g, " ");
    const title = document.createElement("div");
    title.className = "history-item-title";
    title.textContent = item.title;
    const sub = document.createElement("div");
    sub.className = "history-item-sub";
    sub.textContent = item.summary;

    body.append(cat, title, sub);
    card.append(img, body);
    return card;
  }

  async function refreshHome() {
    if (!state.user) return;
    $("greeting-name").textContent = `Hi, ${state.user.full_name}`;
    try {
      const res = await apiFetch("/analyses?limit=3&offset=0");
      if (!res.ok) return;
      const data = await res.json();
      const wrap = $("home-recent");
      wrap.replaceChildren();
      if (!data.items.length) {
        const empty = document.createElement("p");
        empty.className = "muted card";
        empty.textContent = "No saved analyses yet. Scan or upload an image above to get started.";
        wrap.appendChild(empty);
        return;
      }
      data.items.forEach((item) => wrap.appendChild(renderAnalysisItemCard(item)));
    } catch {
      // Handled by apiFetch.
    }
  }

  function renderResult(detail) {
    state.currentAnalysis = detail;
    loadProtectedImage(detail.image_url, $("result-img"));
    $("result-category").textContent = detail.category.replace(/_/g, " ");
    $("result-model").textContent = detail.model_used || "";
    $("result-title").textContent = detail.title;
    $("result-summary").textContent = detail.summary;

    const safety = $("result-safety");
    if (detail.safety_disclaimer) {
      safety.textContent = detail.safety_disclaimer;
      safety.classList.remove("hidden");
    } else {
      safety.classList.add("hidden");
    }

    const unc = $("result-uncertainty");
    if (detail.uncertainty_note) {
      unc.textContent = `Note: ${detail.uncertainty_note}`;
      unc.classList.remove("hidden");
    } else {
      unc.classList.add("hidden");
    }

    const factsWrap = $("result-facts-wrap");
    const factsEl = $("result-facts");
    factsEl.replaceChildren();
    if (detail.extracted_facts && detail.extracted_facts.length) {
      detail.extracted_facts.forEach((f) => {
        const box = document.createElement("div");
        box.className = "fact-card";
        const top = document.createElement("div");
        top.className = "fact-top";
        const lbl = document.createElement("strong");
        lbl.textContent = f.label;
        const tag = document.createElement("span");
        tag.className = "fact-tag";
        tag.textContent = `${f.source === "VISIBLE_TEXT" ? "Printed" : "Visual"} · ${f.confidence}`;
        top.append(lbl, tag);
        const val = document.createElement("div");
        val.textContent = f.value;
        box.append(top, val);
        factsEl.appendChild(box);
      });
      factsWrap.classList.remove("hidden");
    } else {
      factsWrap.classList.add("hidden");
    }

    const insWrap = $("result-insights-wrap");
    const insEl = $("result-insights");
    insEl.replaceChildren();
    if (detail.insights && detail.insights.length) {
      detail.insights.forEach((ins) => {
        const box = document.createElement("div");
        box.className = "fact-card";
        const top = document.createElement("div");
        top.className = "fact-top";
        const lbl = document.createElement("strong");
        lbl.textContent = ins.title;
        const tag = document.createElement("span");
        tag.className = "muted";
        tag.textContent = ins.is_inference ? "AI Inference" : "Grounded";
        top.append(lbl, tag);
        const val = document.createElement("div");
        val.textContent = ins.detail;
        box.append(top, val);
        insEl.appendChild(box);
      });
      insWrap.classList.remove("hidden");
    } else {
      insWrap.classList.add("hidden");
    }

    if (detail.ocr_text) {
      $("result-ocr").textContent = detail.ocr_text;
      $("result-ocr-wrap").classList.remove("hidden");
    } else {
      $("result-ocr-wrap").classList.add("hidden");
    }

    renderChat(detail.messages || [], detail.suggested_questions || []);
    showView("result");
  }

  function renderChat(messages, suggestions) {
    const list = $("chat-messages");
    list.replaceChildren();
    if (!messages.length) {
      const p = document.createElement("p");
      p.className = "muted small";
      p.textContent = "Ask a follow-up question grounded in this image.";
      list.appendChild(p);
    }
    messages.forEach((m) => {
      const b = document.createElement("div");
      b.className = `bubble ${m.role === "user" ? "bubble-user" : "bubble-ai"}`;
      const txt = document.createElement("div");
      txt.textContent = m.content;
      b.appendChild(txt);
      if (m.role !== "user") {
        const foot = document.createElement("div");
        foot.className = "bubble-foot";
        const flag = document.createElement("span");
        flag.textContent =
          m.uncertainty_flag && m.uncertainty_flag !== "NONE"
            ? `Uncertainty: ${m.uncertainty_flag.replace(/_/g, " ")}`
            : "";
        const listen = document.createElement("button");
        listen.type = "button";
        listen.className = "link-btn";
        listen.textContent = "Speak";
        listen.addEventListener("click", () => speakText(m.content));
        foot.append(flag, listen);
        b.appendChild(foot);
      }
      list.appendChild(b);
    });
    list.scrollTop = list.scrollHeight;

    const sugRow = $("chat-suggestions");
    sugRow.replaceChildren();
    suggestions.forEach((s) => {
      const chip = document.createElement("button");
      chip.type = "button";
      chip.className = "chip-btn";
      chip.textContent = s;
      chip.addEventListener("click", () => {
        $("chat-input").value = s;
        $("chat-input").focus();
      });
      sugRow.appendChild(chip);
    });
  }

  async function openAnalysis(id) {
    const res = await apiFetch(`/analyses/${id}`);
    if (!res.ok) {
      showToast(await readError(res));
      return;
    }
    renderResult(await res.json());
  }

  async function loadHistory(category = state.historyCategory) {
    state.historyCategory = category;
    const filters = $("history-filters");
    filters.replaceChildren();
    CATEGORIES.forEach(([val, label]) => {
      const b = document.createElement("button");
      b.type = "button";
      b.className = `chip-btn ${state.historyCategory === val ? "active" : ""}`;
      b.textContent = label;
      b.addEventListener("click", () => loadHistory(val));
      filters.appendChild(b);
    });

    const query = category ? `?limit=50&category=${encodeURIComponent(category)}` : "?limit=50";
    const res = await apiFetch(`/analyses${query}`);
    if (!res.ok) {
      showToast(await readError(res));
      return;
    }
    const data = await res.json();
    const list = $("history-list");
    list.replaceChildren();
    if (!data.items.length) {
      const p = document.createElement("p");
      p.className = "muted card";
      p.textContent = "No analyses match this filter yet.";
      list.appendChild(p);
      return;
    }
    data.items.forEach((item) => list.appendChild(renderAnalysisItemCard(item)));
  }

  function wireEvents() {
    $("tab-login").addEventListener("click", () => {
      state.authMode = "login";
      $("tab-login").classList.add("active");
      $("tab-register").classList.remove("active");
      $("field-name-wrap").classList.add("hidden");
      $("auth-submit").textContent = "Sign In";
      $("auth-error").classList.add("hidden");
    });

    $("tab-register").addEventListener("click", () => {
      state.authMode = "register";
      $("tab-register").classList.add("active");
      $("tab-login").classList.remove("active");
      $("field-name-wrap").classList.remove("hidden");
      $("auth-submit").textContent = "Create Account";
      $("auth-error").classList.add("hidden");
    });

    $("auth-form").addEventListener("submit", async (e) => {
      e.preventDefault();
      $("auth-error").classList.add("hidden");
      const email = $("auth-email").value.trim();
      const password = $("auth-password").value;
      const full_name = $("auth-name").value.trim();
      const endpoint = state.authMode === "register" ? "/auth/register" : "/auth/login";
      const body = state.authMode === "register" ? { email, full_name, password } : { email, password };

      $("auth-submit").disabled = true;
      try {
        const res = await fetch(`${API}${endpoint}`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(body),
        });
        if (!res.ok) throw new Error(await readError(res));
        const pair = await res.json();
        state.accessToken = pair.access_token;
        state.refreshToken = pair.refresh_token;
        state.user = pair.user;
        applyTheme(pair.user.theme_preference || "system");
        state.voiceReplies = Boolean(pair.user.voice_responses_enabled);
        saveSession();
        showView("home");
        refreshHome();
      } catch (err) {
        $("auth-error").textContent = err.message;
        $("auth-error").classList.remove("hidden");
      } finally {
        $("auth-submit").disabled = false;
      }
    });

    $("nav-home").addEventListener("click", () => { showView("home"); refreshHome(); });
    $("nav-history").addEventListener("click", () => { showView("history"); loadHistory(); });
    $("btn-view-all").addEventListener("click", () => { showView("history"); loadHistory(); });
    $("nav-settings").addEventListener("click", () => {
      if (state.user) {
        $("settings-name").textContent = state.user.full_name;
        $("settings-email").textContent = state.user.email;
        $("setting-theme").value = state.theme;
        $("setting-voice").checked = state.voiceReplies;
      }
      showView("settings");
    });

    $("input-camera").addEventListener("change", (e) => handleFileSelected(e.target.files[0]));
    $("input-gallery").addEventListener("change", (e) => handleFileSelected(e.target.files[0]));
    $("btn-retake").addEventListener("click", clearPreview);

    $("btn-analyze").addEventListener("click", async () => {
      if (!state.selectedBlob) return;
      $("analyze-error").classList.add("hidden");
      $("btn-analyze").disabled = true;
      $("btn-analyze").textContent = "Analyzing…";
      try {
        const form = new FormData();
        form.append("image", state.selectedBlob, state.selectedName);
        form.append("ocr_text", $("preview-ocr").value.trim());
        const res = await apiFetch("/analyses", { method: "POST", body: form });
        if (!res.ok) throw new Error(await readError(res));
        const detail = await res.json();
        clearPreview();
        renderResult(detail);
      } catch (err) {
        $("analyze-error").textContent = err.message;
        $("analyze-error").classList.remove("hidden");
      } finally {
        $("btn-analyze").disabled = false;
        $("btn-analyze").textContent = "Analyze Image";
      }
    });

    $("btn-back-from-result").addEventListener("click", () => { showView("home"); refreshHome(); });
    $("btn-speak-summary").addEventListener("click", () => {
      if (state.currentAnalysis) speakText(state.currentAnalysis.summary);
    });
    $("btn-copy-ocr").addEventListener("click", async () => {
      if (!state.currentAnalysis?.ocr_text) return;
      await navigator.clipboard.writeText(state.currentAnalysis.ocr_text);
      showToast("Copied extracted text");
    });

    $("btn-delete-analysis").addEventListener("click", async () => {
      if (!state.currentAnalysis) return;
      if (!confirm("Delete this analysis and its stored image?")) return;
      const res = await apiFetch(`/analyses/${state.currentAnalysis.id}`, { method: "DELETE" });
      if (res.ok) {
        showToast("Analysis deleted");
        showView("home");
        refreshHome();
      }
    });

    $("chat-form").addEventListener("submit", async (e) => {
      e.preventDefault();
      if (!state.currentAnalysis) return;
      const q = $("chat-input").value.trim();
      if (q.length < 2) return;
      $("chat-error").classList.add("hidden");
      $("btn-send-chat").disabled = true;
      try {
        const res = await apiFetch(`/analyses/${state.currentAnalysis.id}/messages`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ question: q }),
        });
        if (!res.ok) throw new Error(await readError(res));
        const data = await res.json();
        state.currentAnalysis.messages = [
          ...(state.currentAnalysis.messages || []),
          data.user_message,
          data.assistant_message,
        ];
        $("chat-input").value = "";
        renderChat(
          state.currentAnalysis.messages,
          data.suggested_followups?.length ? data.suggested_followups : state.currentAnalysis.suggested_questions || []
        );
        if (state.voiceReplies) speakText(data.assistant_message.content);
      } catch (err) {
        $("chat-error").textContent = err.message;
        $("chat-error").classList.remove("hidden");
      } finally {
        $("btn-send-chat").disabled = false;
      }
    });

    $("btn-mic").addEventListener("click", () => {
      const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
      if (!SR) {
        showToast("Speech input is not supported in this browser.");
        return;
      }
      if (state.isListening && state.recognition) {
        state.recognition.stop();
        return;
      }
      const sr = new SR();
      state.recognition = sr;
      sr.interimResults = true;
      sr.onstart = () => { state.isListening = true; $("btn-mic").textContent = "Stop"; };
      sr.onend = () => { state.isListening = false; $("btn-mic").textContent = "Mic"; };
      sr.onresult = (event) => {
        const text = Array.from(event.results).map((r) => r[0].transcript).join(" ");
        $("chat-input").value = text;
      };
      sr.start();
    });

    const clearAll = async () => {
      if (!confirm("Permanently clear ALL analyses and images?")) return;
      const res = await apiFetch("/analyses", { method: "DELETE" });
      if (res.ok) {
        showToast("History cleared");
        refreshHome();
        loadHistory();
      }
    };
    $("btn-clear-history").addEventListener("click", clearAll);
    $("btn-settings-clear").addEventListener("click", clearAll);

    $("setting-theme").addEventListener("change", async (e) => {
      applyTheme(e.target.value);
      saveSession();
      await apiFetch("/users/me", {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ theme_preference: e.target.value }),
      });
    });

    $("setting-voice").addEventListener("change", async (e) => {
      state.voiceReplies = e.target.checked;
      saveSession();
      await apiFetch("/users/me", {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ voice_responses_enabled: e.target.checked }),
      });
    });

    $("btn-logout").addEventListener("click", async () => {
      try {
        await apiFetch("/auth/logout", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ refresh_token: state.refreshToken }),
        });
      } catch {
        // Ignore logout network error.
      }
      clearSession();
      showView("auth");
    });

    $("btn-delete-account").addEventListener("click", async () => {
      if (!confirm("Permanently delete your account, history, and all images?")) return;
      const res = await apiFetch("/users/me", { method: "DELETE" });
      if (res.ok) {
        clearSession();
        showToast("Account deleted");
        showView("auth");
      }
    });

    const installBtn = $("btn-install-app");
    if (installBtn) {
      installBtn.addEventListener("click", async () => {
        if (!state.installPromptEvent) return;
        state.installPromptEvent.prompt();
        const choice = await state.installPromptEvent.userChoice.catch(() => null);
        state.installPromptEvent = null;
        installBtn.classList.add("hidden");
        if (choice && choice.outcome === "accepted") {
          showToast("SnapSense AI installed!");
        }
      });
    }

    window.addEventListener("beforeinstallprompt", (e) => {
      e.preventDefault();
      state.installPromptEvent = e;
      if (installBtn) installBtn.classList.remove("hidden");
    });

    window.addEventListener("appinstalled", () => {
      state.installPromptEvent = null;
      if (installBtn) installBtn.classList.add("hidden");
      showToast("SnapSense AI added to your home screen!");
    });
  }

  function registerServiceWorker() {
    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.register("/sw.js", { scope: "/" }).catch(() => {});
    }
  }

  async function init() {
    loadSession();
    wireEvents();
    registerServiceWorker();
    checkHealth();

    if (state.accessToken) {
      try {
        const res = await apiFetch("/users/me");
        if (res.ok) {
          state.user = await res.json();
          applyTheme(state.user.theme_preference || state.theme);
          state.voiceReplies = Boolean(state.user.voice_responses_enabled);
          showView("home");
          refreshHome();
          return;
        }
      } catch {
        // Fallback to auth view below.
      }
      clearSession();
    }
    showView("auth");
  }

  init();
})();
