/* Ask Simplified: chat helper for The Simplicity Challenge® Support page.
   Embed:
   <script src="https://YOUR-NETLIFY-SITE.netlify.app/ask-simplified.js"
           data-endpoint="https://YOUR-NETLIFY-SITE.netlify.app/.netlify/functions/ask" defer></script>
   Opens automatically when the page URL has ?chat=1 (use that link for Me → Help in the app). */
(function () {
  if (window.__askSimplified) return;
  window.__askSimplified = true;

  var script = document.currentScript;
  var ENDPOINT = (script && script.dataset.endpoint) || "/.netlify/functions/ask";
  var EMAIL = (script && script.dataset.email) || "hello@emilyley.com";
  var SUBJECT = "Simplicity Challenge app help";
  var STORE = "askSimplifiedChat";
  var GREETING = "Hi! I can help with your membership, reminders, streaks, syncing and more. What's going on?";
  var CHIPS = ["How do I cancel?", "Restore on a new phone", "Reminders stopped", "My progress is missing"];

  var css = `
  .asx, .asx *{box-sizing:border-box}
  .asx{--n:#375173;--nd:#022857;--sky:#E4ECF7;--rule:rgba(55,81,115,.16);font-family:"Helvetica Neue",Helvetica,Arial,sans-serif;color:var(--n);-webkit-font-smoothing:antialiased}
  .asx-launch{position:fixed;right:20px;bottom:20px;z-index:2147483000;display:flex;align-items:center;gap:10px;border:0;cursor:pointer;background:var(--n);color:#fff;border-radius:999px;padding:13px 20px 13px 16px;font:700 13px/1 "Brandon Grotesque","Helvetica Neue",Helvetica,Arial,sans-serif;letter-spacing:.14em;text-transform:uppercase;box-shadow:0 10px 30px rgba(2,40,87,.25)}
  .asx-launch svg{width:20px;height:20px;flex:none}
  .asx-launch:focus-visible,.asx button:focus-visible,.asx textarea:focus-visible{outline:2px solid #6D8CB0;outline-offset:2px}
  .asx-panel{position:fixed;right:20px;bottom:20px;z-index:2147483001;width:min(380px,calc(100vw - 24px));height:min(600px,calc(100vh - 40px));background:#fff;border-radius:18px;box-shadow:0 24px 60px rgba(2,40,87,.28);display:none;flex-direction:column;overflow:hidden}
  .asx.open .asx-panel{display:flex}
  .asx.open .asx-launch{display:none}
  .asx-head{background:var(--n);color:#fff;padding:18px 18px 16px;display:flex;align-items:flex-start;gap:12px}
  .asx-head h2{margin:0;font:300 24px/1.1 Butler,Georgia,"Times New Roman",serif;letter-spacing:.01em}
  .asx-head p{margin:5px 0 0;font-size:13px;line-height:1.4;opacity:.85}
  .asx-x{margin-left:auto;background:transparent;border:0;color:#fff;cursor:pointer;width:32px;height:32px;border-radius:50%;font-size:22px;line-height:1;flex:none}
  .asx-x:hover{background:rgba(255,255,255,.12)}
  .asx-log{flex:1;overflow-y:auto;padding:18px 16px 8px;display:flex;flex-direction:column;gap:10px;background:#fff}
  .asx-msg{max-width:86%;padding:10px 14px;border-radius:16px;font-size:15px;line-height:1.45;white-space:pre-wrap;word-wrap:break-word}
  .asx-bot{align-self:flex-start;background:var(--sky);border-bottom-left-radius:5px}
  .asx-me{align-self:flex-end;background:var(--n);color:#fff;border-bottom-right-radius:5px}
  .asx-msg a{color:inherit;text-decoration:underline}
  .asx-dots{display:inline-flex;gap:4px;padding:4px 0}
  .asx-dots i{width:7px;height:7px;border-radius:50%;background:var(--n);opacity:.35;animation:asxb 1s infinite}
  .asx-dots i:nth-child(2){animation-delay:.15s}.asx-dots i:nth-child(3){animation-delay:.3s}
  @keyframes asxb{0%,100%{opacity:.25;transform:translateY(0)}50%{opacity:.8;transform:translateY(-3px)}}
  .asx-chips{display:flex;flex-wrap:wrap;gap:8px;padding:2px 0 6px}
  .asx-chip{border:1px solid var(--rule);background:#fff;color:var(--n);border-radius:999px;padding:8px 12px;font:500 13px/1.1 "Helvetica Neue",Helvetica,Arial,sans-serif;cursor:pointer}
  .asx-chip:hover{background:var(--sky)}
  .asx-human{margin:0 16px 10px;display:none;align-items:center;justify-content:center;gap:8px;border:0;border-radius:999px;background:var(--nd);color:#fff;padding:12px 16px;font:700 12px/1 "Brandon Grotesque","Helvetica Neue",Helvetica,Arial,sans-serif;letter-spacing:.14em;text-transform:uppercase;cursor:pointer;text-decoration:none}
  .asx.handoff .asx-human{display:flex}
  .asx-form{display:flex;gap:8px;align-items:flex-end;padding:10px 12px 12px;border-top:1px solid var(--rule)}
  .asx-form textarea{flex:1;resize:none;border:1px solid var(--rule);border-radius:14px;padding:10px 12px;font:15px/1.4 "Helvetica Neue",Helvetica,Arial,sans-serif;color:var(--n);max-height:110px;min-height:42px}
  .asx-send{flex:none;width:42px;height:42px;border-radius:50%;border:0;background:var(--n);color:#fff;cursor:pointer;display:grid;place-items:center}
  .asx-send:disabled{opacity:.4;cursor:default}
  .asx-foot{padding:0 16px 12px;font-size:11.5px;line-height:1.4;color:#4d6283;text-align:center}
  .asx-foot a{color:inherit}
  .asx-foot button{background:none;border:0;padding:0;color:inherit;text-decoration:underline;cursor:pointer;font:inherit}
  @media (max-width:700px){.asx-launch{width:52px;height:52px;padding:0;justify-content:center;border-radius:50%}.asx-launch svg{width:22px;height:22px}.asx-label{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)}}
  @media (max-width:480px){.asx-panel{right:0;bottom:0;width:100vw;height:100dvh;border-radius:0}.asx-launch{right:14px;bottom:14px}}
  `;

  var style = document.createElement("style");
  style.textContent = css;
  document.head.appendChild(style);

  var root = document.createElement("div");
  root.className = "asx";
  root.innerHTML =
    '<button class="asx-launch" type="button" aria-haspopup="dialog">' +
      '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1-4.6A8 8 0 1 1 21 12z"/></svg>' +
      '<span class="asx-label">Ask Simplified</span></button>' +
    '<div class="asx-panel" role="dialog" aria-label="Ask Simplified">' +
      '<div class="asx-head"><div><h2>Ask Simplified</h2><p>Quick answers any time. A real person is one tap away.</p></div>' +
        '<button class="asx-x" type="button" aria-label="Close">&times;</button></div>' +
      '<div class="asx-log" aria-live="polite"></div>' +
      '<a class="asx-human" href="#">Email our team</a>' +
      '<form class="asx-form"><textarea rows="1" placeholder="Type your question" aria-label="Your question"></textarea>' +
        '<button class="asx-send" type="submit" aria-label="Send"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg></button></form>' +
      '<div class="asx-foot">Answers by AI, so double-check anything important. <button type="button" class="asx-mail">Email a person</button> · <button type="button" class="asx-reset">Start over</button></div>' +
    '</div>';
  document.body.appendChild(root);

  var $ = function (s) { return root.querySelector(s); };
  var log = $(".asx-log"), input = $("textarea"), send = $(".asx-send"), human = $(".asx-human");
  var history = [];
  var busy = false;

  try { history = JSON.parse(sessionStorage.getItem(STORE) || "[]"); } catch (e) { history = []; }
  function save() { try { sessionStorage.setItem(STORE, JSON.stringify(history.slice(-30))); } catch (e) {} }

  function linkify(el, text) {
    // safe: build text nodes, turn bare domains/urls and the email into links
    var re = /(https?:\/\/[^\s)]+|reportaproblem\.apple\.com|emilyley\.com|[\w.+-]+@[\w-]+\.[\w.]+)/g;
    var last = 0, m;
    while ((m = re.exec(text))) {
      el.appendChild(document.createTextNode(text.slice(last, m.index)));
      var a = document.createElement("a");
      var t = m[0].replace(/[.,]$/, "");
      a.textContent = t;
      a.href = t.indexOf("@") > 0 ? "mailto:" + t : (t.indexOf("http") === 0 ? t : "https://" + t);
      if (t.indexOf("@") < 0) { a.target = "_blank"; a.rel = "noopener"; }
      el.appendChild(a);
      last = m.index + t.length;
    }
    el.appendChild(document.createTextNode(text.slice(last)));
  }

  function bubble(role, text) {
    var d = document.createElement("div");
    d.className = "asx-msg " + (role === "user" ? "asx-me" : "asx-bot");
    linkify(d, text);
    log.appendChild(d);
    log.scrollTop = log.scrollHeight;
    return d;
  }

  function chips() {
    var wrap = document.createElement("div");
    wrap.className = "asx-chips";
    CHIPS.forEach(function (c) {
      var b = document.createElement("button");
      b.type = "button"; b.className = "asx-chip"; b.textContent = c;
      b.onclick = function () { wrap.remove(); ask(c); };
      wrap.appendChild(b);
    });
    log.appendChild(wrap);
  }

  function render() {
    log.innerHTML = "";
    bubble("assistant", GREETING);
    if (!history.length) chips();
    history.forEach(function (m) { bubble(m.role, m.content); });
    root.classList.toggle("handoff", history.some(function (m) { return m.handoff; }));
  }

  function mailtoHref() {
    var lines = history.map(function (m) { return (m.role === "user" ? "Me: " : "Ask Simplified: ") + m.content; });
    var device = navigator.userAgent.match(/iPhone OS [\d_]+|iPad; CPU OS [\d_]+|Android [\d.]+|Mac OS X [\d_]+|Windows NT [\d.]+/);
    var body = "Hi team,\n\n[Tell us what's going on here]\n\n" +
      "iPhone model: \nApp version (Me tab, bottom): \n" +
      (device ? "Device: " + device[0].replace(/_/g, ".") + "\n" : "") +
      (lines.length ? "\n--- My chat with Ask Simplified ---\n" + lines.join("\n\n") : "");
    if (body.length > 1700) body = body.slice(0, 1700) + "\n[chat shortened]";
    return "mailto:" + EMAIL + "?subject=" + encodeURIComponent(SUBJECT) + "&body=" + encodeURIComponent(body);
  }
  function openMail(e) { if (e) e.preventDefault(); window.location.href = mailtoHref(); }

  function ask(text) {
    text = (text || "").trim();
    if (!text || busy) return;
    busy = true; send.disabled = true;
    history.push({ role: "user", content: text });
    save();
    bubble("user", text);
    var wait = document.createElement("div");
    wait.className = "asx-msg asx-bot";
    wait.innerHTML = '<span class="asx-dots" aria-label="Typing"><i></i><i></i><i></i></span>';
    log.appendChild(wait); log.scrollTop = log.scrollHeight;

    fetch(ENDPOINT, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ messages: history.map(function (m) { return { role: m.role, content: m.content }; }) })
    })
      .then(function (r) { return r.json().catch(function () { return {}; }); })
      .then(function (data) {
        var reply = data.reply || "Sorry, I'm having trouble right now. Tap \"Email our team\" and a real person will help.";
        var handoff = !!data.handoff || !data.reply;
        history.push({ role: "assistant", content: reply, handoff: handoff });
        wait.remove(); bubble("assistant", reply);
        if (handoff) root.classList.add("handoff");
      })
      .catch(function () {
        wait.remove();
        var reply = "Hmm, I can't connect right now. Tap \"Email our team\" and a real person will help.";
        history.push({ role: "assistant", content: reply, handoff: true });
        bubble("assistant", reply); root.classList.add("handoff");
      })
      .then(function () { save(); busy = false; send.disabled = false; input.focus(); });
  }

  function open() { root.classList.add("open"); render(); setTimeout(function () { input.focus(); }, 50); }
  function close() { root.classList.remove("open"); }

  $(".asx-launch").onclick = open;
  $(".asx-x").onclick = close;
  human.onclick = openMail;
  $(".asx-mail").onclick = openMail;
  $(".asx-reset").onclick = function () { history = []; save(); root.classList.remove("handoff"); render(); };
  $("form").onsubmit = function (e) { e.preventDefault(); var t = input.value; input.value = ""; input.style.height = ""; ask(t); };
  input.addEventListener("keydown", function (e) { if (e.key === "Enter" && !e.shiftKey) { e.preventDefault(); $("form").requestSubmit(); } });
  input.addEventListener("input", function () { input.style.height = "auto"; input.style.height = Math.min(input.scrollHeight, 110) + "px"; });
  document.addEventListener("keydown", function (e) { if (e.key === "Escape" && root.classList.contains("open")) close(); });
  document.querySelectorAll("[data-ask-simplified]").forEach(function (el) { el.addEventListener("click", function (e) { e.preventDefault(); open(); }); });

  if (/[?&]chat=1\b/.test(location.search)) open();
  window.AskSimplified = { open: open, close: close };
})();
