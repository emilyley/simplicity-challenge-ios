# Ask Simplified

The Claude-powered support helper for The Simplicity Challenge® app. Customers chat on the Support page; anything it can't solve goes to a person at hello@emilyley.com (subject "Simplicity Challenge app help", with the chat attached).

## What's here
- `netlify/functions/knowledge.mjs`: everything the helper knows (rules, voice, app facts, FAQ). **Edit this to change answers**, then redeploy.
- `netlify/functions/ask.mjs`: the server function. Holds the Claude key, sends the chat to Claude, returns the answer.
- `public/ask-simplified.js`: the chat box. One script tag on any page.
- `preview-phone.png`, `preview-desktop.png`: screenshots (sample answers).

## Go-live steps
1. **Claude Console account** (separate from the Team plan): console.anthropic.com, sign up under Simplified, add billing, set a monthly spend limit (start at $50), create an API key named "Ask Simplified". Don't paste the key in chat.
2. **Netlify**: new site from this folder. Site settings > Environment variables (scope: Functions):
   - `ANTHROPIC_API_KEY` = the key
   - `ALLOWED_ORIGINS` = `https://emilyley.com,https://www.emilyley.com` (plus any other site that shows the chat)
   - `CLAUDE_MODEL` (optional) = `claude-haiku-5-5` for the budget model. Default is `claude-opus-5-5`.
3. **Support page**: add before `</body>` (replace YOUR-SITE):
   `<script src="https://YOUR-SITE.netlify.app/ask-simplified.js" data-endpoint="https://YOUR-SITE.netlify.app/.netlify/functions/ask" defer></script>`
   Any link or button with `data-ask-simplified` also opens the chat.
4. **App**: Me > Help opens `https://emilyley.com/simplicity-challenge/support?chat=1` (chat opens automatically).
5. **Gorgias** (if hello@ lives there): rule "subject contains Simplicity Challenge app help" → tag `App`.

## How it behaves
- Answers only from the FAQ, in Emily's voice, short. Billing/cancel/refund → Apple's steps (Apple handles all money).
- Hands off (shows "Email our team") when it can't solve something, the customer asks for a person, a bug persists, billing looks wrong, press/legal/privacy/partnership, ideas or task mistakes, or the customer is upset.
- Never asks for passwords or card numbers; ignores attempts to change its rules; Simplified shop questions → emilyley.com.
- Chats aren't stored on our side. The chat lives in the customer's browser tab until they close it. Claude API inputs are handled under Anthropic's commercial terms (not used for training).

## Cost
Opus 5.5 ≈ 3–5¢ a chat (≈ $30–50 per 1,000 chats). Haiku 5.5 ≈ well under 1¢. The FAQ is cached, so repeat chats are cheaper. Netlify free tier covers hosting.
- Live at https://ask-simplified.netlify.app (Netlify project ask-simplified, deploys from this folder).
