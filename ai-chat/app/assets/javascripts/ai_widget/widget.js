/*
 * AiWidget chat widget.
 *
 * Vanilla JS, no framework/build step. Talks only to this engine's own
 * same-origin controller endpoint (never an external LLM API directly).
 *
 * Request contract (POST to the element's data-ai-widget-endpoint):
 *   body:    { "message": "<text>", "conversation_id": "<id>" | null }
 *   headers: Content-Type: application/json, X-CSRF-Token: <token>
 *
 * Response contract (AiWidget::MessagesController):
 *   success: 200 { "action": "<name>", "result": <handler return value> }
 *   error:   4xx/5xx { "error": "<message>" }
 *   headers: X-AiWidget-Conversation-Id - id to send back on the next message
 */
(function () {
  "use strict";

  function csrfToken() {
    var meta = document.querySelector('meta[name="csrf-token"]');
    return meta ? meta.content : null;
  }

  function initWidget(root) {
    if (root.dataset.aiWidgetInitialized) return;
    root.dataset.aiWidgetInitialized = "true";

    var endpoint = root.dataset.aiWidgetEndpoint;
    var launcher = root.querySelector("[data-ai-widget-launcher]");
    var panel = root.querySelector("[data-ai-widget-panel]");
    var closeButton = root.querySelector("[data-ai-widget-close]");
    var form = root.querySelector("[data-ai-widget-form]");
    var input = root.querySelector("[data-ai-widget-input]");
    var messages = root.querySelector("[data-ai-widget-messages]");
    var sendButton = root.querySelector("[data-ai-widget-send]");
    var conversationId = null;

    function setOpen(open) {
      if (!launcher || !panel) return;
      panel.hidden = !open;
      launcher.setAttribute("aria-expanded", open ? "true" : "false");
      if (open) input.focus();
    }

    if (launcher && panel) {
      launcher.addEventListener("click", function () {
        setOpen(panel.hidden);
      });
    }

    if (closeButton) {
      closeButton.addEventListener("click", function () {
        setOpen(false);
      });
    }

    function appendMessage(role, text) {
      var bubble = document.createElement("div");
      bubble.className = "ai-widget__message ai-widget__message--" + role;
      bubble.textContent = text;
      messages.appendChild(bubble);
      messages.scrollTop = messages.scrollHeight;
      return bubble;
    }

    function setBusy(busy) {
      input.disabled = busy;
      sendButton.disabled = busy;
    }

    function parseJSON(text) {
      try {
        return JSON.parse(text);
      } catch (e) {
        return null;
      }
    }

    function displayTextFor(parsed, rawBody) {
      if (!parsed) return rawBody;
      if (parsed.error) return parsed.error;
      if (typeof parsed.result === "string") return parsed.result;
      if (parsed.result && typeof parsed.result.message === "string") return parsed.result.message;
      if (typeof parsed.result !== "undefined") return JSON.stringify(parsed.result);
      return rawBody;
    }

    function handleSubmit(event) {
      event.preventDefault();

      var text = input.value.trim();
      if (!text || !endpoint) return;

      appendMessage("user", text);
      input.value = "";
      setBusy(true);

      var assistantBubble = appendMessage("assistant", "");
      var headers = { "Content-Type": "application/json", Accept: "application/json" };
      var token = csrfToken();
      if (token) headers["X-CSRF-Token"] = token;

      fetch(endpoint, {
        method: "POST",
        headers: headers,
        credentials: "same-origin",
        body: JSON.stringify({ message: text, conversation_id: conversationId }),
      })
        .then(function (response) {
          var responseConversationId = response.headers.get("X-AiWidget-Conversation-Id");
          if (responseConversationId) conversationId = responseConversationId;

          return response.text().then(function (body) {
            var parsed = parseJSON(body);
            var displayText = displayTextFor(parsed, body);

            if (!response.ok) {
              throw new Error(displayText || "Request failed (" + response.status + ")");
            }

            assistantBubble.textContent = displayText;
            messages.scrollTop = messages.scrollHeight;
          });
        })
        .catch(function (error) {
          assistantBubble.className += " ai-widget__message--error";
          assistantBubble.textContent = error.message || "Something went wrong.";
        })
        .finally(function () {
          setBusy(false);
          input.focus();
        });
    }

    form.addEventListener("submit", handleSubmit);
  }

  function initAll() {
    var roots = document.querySelectorAll("[data-ai-widget]");
    for (var i = 0; i < roots.length; i++) initWidget(roots[i]);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", initAll);
  } else {
    initAll();
  }
})();
