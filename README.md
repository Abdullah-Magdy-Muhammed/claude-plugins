# Claude Code plugins by Abdullah Magdy

Claude Code plugins for Dynamics 365 / Power Platform, by Abdullah Magdy.

| Plugin | What it does |
|---|---|
| [`d365-translate`](plugins/d365-translate/README.md) | Translates a Dynamics 365 / Power Apps solution to Arabic (or any language) **from one message**: export → translate with your words → import → publish. |

---

## ⚠️ Read first: where it works

| Where you run it | What works |
|---|---|
| **Claude desktop app → Code tab, on Windows** | ✅ **Everything, automatically:** export → translate → import → publish |
| claude.ai chat (web, desktop Chat tab, mobile) | ⚠️ **Translation only.** Chat has no built-in browser and no PowerShell, so you export and import by hand. See [Manual mode](#manual-mode-no-code-tab) |

If Claude replies *"I can't run this workflow in this chat"*, you are in a regular chat. Open the **Code** tab in the Claude desktop app and start a new session there.

---

## Step 1 – Turn on Arabic in the environment (one time per environment)

1. Go to **admin.powerplatform.microsoft.com** → **Manage → Environments** → choose your environment.
2. **Settings → Product → Languages** → tick **Arabic (1025)** → **Apply**.
3. Wait 10–30 minutes while it installs. You need the **System Administrator** role.

## Step 2 – Install the plugin (one time)

**Option A – Claude CLI:**
```
/plugin marketplace add Abdullah-Magdy-Muhammed/claude-plugins
/plugin install d365-translate@abdullah-magdy-plugins
```

**Option B – settings file** (for the desktop app). Open `%USERPROFILE%\.claude\settings.json` and add this inside the outer `{ }` (watch the commas):
```json
"extraKnownMarketplaces": {
  "abdullah-magdy-plugins": {
    "source": { "source": "github", "repo": "Abdullah-Magdy-Muhammed/claude-plugins" }
  }
},
"enabledPlugins": {
  "d365-translate@abdullah-magdy-plugins": true
}
```

## Step 3 – Open a Code session

1. Claude desktop app → **Code** tab → **New session**. Plugins load only when a session starts.
2. Check the plugin loaded: ask *"Which skill would you use to translate a Power Apps solution?"* It should name **d365-translate**.
3. The first time Claude opens Power Apps, **sign in with your Microsoft account** in the browser pane. It is remembered afterwards.

**Which projects can Claude see?** The email you sign in with decides which environments appear (your organization's tenant). The `Environment:` line in your prompt decides which one Claude works on. If a client gave you a separate email, sign in with that account to see their environments.

## Step 4 – Prepare your words

Tell Claude how specific words must be translated. Each line is **English = Arabic, and nothing else**:

```
- Case = طلب
- Work Order = أمر عمل
- Work Orders = أوامر العمل
```

| ✅ Do | ❌ Don't |
|---|---|
| `Work Order = أمر عمل` | `Work Order = تم الترجمة أمر عمل`. Everything after `=` goes into **every** label, notes included |
| Add plurals as separate lines: `Work Orders = أوامر العمل` | Expect Claude to guess the plural you want |
| Put notes in the terms file's **Notes** column | Put notes, quotes or a trailing `.` after the Arabic |

Where to put your words (highest priority first):
1. **`My words`** in the prompt: a few words, this run only.
2. **Terms file:** a CSV per client or project, reused every time ([how](#terms-file-a-saved-word-list)).
3. **Team glossary** [`glossary.md`](plugins/d365-translate/skills/d365-translate/glossary.md): words for every project. Change it through a pull request.

Claude checks your words before it starts. If a translation looks like it contains a note (for example "تم الترجمة" = "translated"), it asks you to fix it first.

## Step 5 – Send the prompt

Copy this, fill in the lines, and send it:

```
/d365-translate:translate
Solution: Customer Service Core
Environment: My Dev Environment
Language: Arabic
Scope: new labels only
My words:
- Case = طلب
- Work Order = أمر عمل
- Work Orders = أوامر العمل
Terms file:
Auto-approve: all
```

| Field | What to write | If you leave it empty |
|---|---|---|
| `Solution` | Name as shown in Power Apps → Solutions | Claude shows you a list to pick from |
| `Environment` | Name from the environment picker, or its URL ([how to find it](#finding-your-environment-name-and-url)) | Uses the one last open in Claude's browser. **Always fill it if you have several projects** |
| `Language` | `Arabic`, `French`… or an LCID like `1025` | Arabic |
| `Scope` | `new labels only` · `all labels` · `only my words` · `only tables: Work Order, Booking` ([explained](#scope-which-labels-get-translated)) | `new labels only` |
| `My words` | One per line: `English = Translation` (see Step 4) | Glossary + Claude's choice |
| `Terms file` | Path to a CSV of words ([explained](#terms-file-a-saved-word-list)) | Not used |
| `Auto-approve` | `all`, or any of `export, import, publish` ([explained](#auto-approve-which-steps-run-without-asking-you)) | Claude asks **once**, with a yes/no button |

Send just `/d365-translate:translate` with nothing after it, and Claude replies with an empty template to fill in.

Each run uses roughly 25k–150k tokens depending on solution size. See [Token usage and how to save tokens](#token-usage-and-how-to-save-tokens).

## Step 6 – Claude does the rest

1. **Export:** opens make.powerapps.com → your environment → Solutions → ⋮ → Translations → Export translations.
2. **Translate:** new labels, plus existing labels that contain your words, using your words → terms file → glossary.
3. **Import:** builds a small file with only the changed rows (fast, no timeouts) → Import translations.
4. **Publish:** Publish all customizations.
5. **Summary:**

> **Exported ✓ Translated 214 ✓ Imported ✓ Published ✓**
>
> | English | Arabic |
> |---|---|
> | Case Priority Level ★ | مستوى أولوية الطلب |
> | Technician Arrival Notes | ملاحظات وصول الفني |
>
> ★ = your words. Full list: `review.csv` (opens in Excel)

## Step 7 – Check the result in the app

1. Open the app → **⚙ → Personalization Settings → Languages** → **User Interface Language = Arabic** → OK.
2. Press **Ctrl+F5**. Your labels now show in Arabic, with right-to-left layout.
3. Switch back to English the same way.

---

## Manual mode (no Code tab)

In a regular claude.ai chat, Claude can only translate, so you do the Power Apps parts yourself:

1. **Export:** make.powerapps.com → Solutions → your solution's **⋮** → **Translations** → **Export translations**. You get a `CrmTranslations_<Solution>_<version>.zip`.
2. **Upload** that zip (or the `CrmTranslations.xml` inside it) to the chat, with your words:
   ```
   Translate this to Arabic.
   My words:
   - Case = طلب
   - Work Order = أمر عمل
   ```
3. **Download** the translated file Claude gives back. If it can't create files there, it gives you a table to paste into the Arabic column in Excel.
4. **Import:** Solutions → **⋮** → **Translations** → **Import translations** → choose the file → **Import**.
5. **Publish:** open the solution → **Publish all customizations**.
6. Check the result as in [Step 7](#step-7--check-the-result-in-the-app).

---

## Reference

### Scope: which labels get translated
| Write | Claude translates |
|---|---|
| `new labels only` (default) | Only labels with **no Arabic yet**. Existing Arabic stays, except labels containing your words, which get corrected |
| `all labels` | **Every** label, re-translated from scratch, even ones that already have Arabic |
| `only my words` | Only labels containing the words under `My words`. Nothing else changes |
| `only tables: Work Order, Booking` | Only labels from those tables |

**Example:** your solution has 300 labels, 250 already in Arabic.
- `new labels only` → translates the 50 missing ones.
- `only my words` with `Case = طلب` → changes only labels with "Case", for example the 12 that contain it.

### Terms file: a saved word list
`My words` is for a few words typed straight into the prompt. A **terms file** is the same thing kept in an Excel/CSV file, so you don't retype the words each time:

| English | Translation | Notes |
|---|---|---|
| Case | طلب | Client A uses "request" |
| Work Order | أمر عمل | |
| Work Orders | أوامر العمل | Plural |

1. Copy [`terms-template.csv`](plugins/d365-translate/templates/terms-template.csv) and rename it, for example `client-a-terms.csv`.
2. Fill it in Excel. **Translation** holds only the Arabic; anything else goes in **Notes**.
3. Save as **CSV UTF-8**, otherwise the Arabic is lost.
4. Put its path in the prompt: `Terms file: C:\Users\<you>\Documents\client-a-terms.csv`

Keep one file per client: `client-a-terms.csv` (Case = طلب), `client-b-terms.csv` (Case = حالة).

### Auto-approve: which steps run without asking you
Normally Claude asks before steps that download or change things. This line gives permission up front:

| Write | Claude asks you before… |
|---|---|
| `all` | Nothing. It runs from start to finish |
| `export` | Importing and publishing, so you can check `review.csv` first |
| `export, import` | Publishing |
| *(empty)* | It asks **one** yes/no question before starting |

- **export**: downloading the translation file from Power Apps
- **import**: uploading the Arabic into your environment
- **publish**: making the changes live for users

**Tip:** use `export` while you're testing, so you can review the Arabic first. Use `all` once you trust it.

### Finding your environment name and URL

For the `Environment:` line you can write any of these:

| You can write | Example | Where to find it |
|---|---|---|
| **Environment name** (easiest) | `My Dev Environment` | make.powerapps.com → **Environment** picker at the top right |
| **Maker portal URL** | `https://make.powerapps.com/environments/<environment-id>/home` | The browser address bar, after you pick the environment in Power Apps |
| **Instance (org) URL** | `https://<org>.crm4.dynamics.com` | See below |

**How Claude uses them:** it opens make.powerapps.com in its own browser (not yours), opens the **Environment** picker, which lists every environment your signed-in account can access, and picks the one you named. The address bar then shows `/environments/<environment-id>/...`, and Claude uses that ID. Which tabs you have open in your own browser doesn't matter.

**Instance (org) URL:** Claude needs this only to check import progress or to publish with `pac`, and it finds the URL itself. If you want to look it up:
1. **Power Apps:** make.powerapps.com → pick the environment → ⚙ (top right) → **Session details** → copy **Instance url**.
2. **Admin center:** admin.powerplatform.microsoft.com → **Manage → Environments** → click the environment → **Environment URL**.
3. **Inside a model-driven app:** the address bar shows it, for example `https://<org>.crm4.dynamics.com/main.aspx?appid=...`.
4. **Power Platform CLI:** `pac env list` lists every environment you can access, with its URL.

The `crm` number depends on the region: `crm` (North America), `crm4` (Europe), `crm15` (UAE), and others. Use whatever your URL shows.

### Token usage and how to save tokens

The plugin itself is small. Most tokens go to **the labels being translated** and **the browser steps**. The numbers below are estimates: about 4 characters per token for English, and Arabic text uses more tokens per character.

#### What costs tokens

| When | What | Tokens (about) |
|---|---|---|
| **Every session**, even unused | Skill and command descriptions | ~150 |
| **Each run** (fixed) | Workflow (`SKILL.md`) + glossary + template | ~4,500 |
| **Each run** (fixed) | Browser: open Power Apps, find the solution, export, import, publish | ~15,000–30,000 |
| **Per label** translated | Reading the label with its context + writing the translation | ~120 |

#### Totals for one run

| Solution size | Total, about |
|---|---|
| Small (50 labels) | ~25k–40k |
| Medium (300 labels) | ~55k–70k |
| Large (1,000 labels) | ~140k–155k |
| Very large (3,000+ labels) | Done in chunks. Consider splitting by table (see tips) |

#### Tips to use fewer tokens

1. **Keep the default `Scope: new labels only`.** Labels that already have Arabic are skipped and cost nothing. Use `all labels` only when you really want everything re-translated.
2. **For small fixes, use `Scope: only my words`.** Changing one word across the app touches only a handful of labels, so it's cheap.
3. **Start a new session for each translation run.** Earlier work in a long session stays in the context and is paid for again on every message.
4. **Already have the export zip? Give Claude the path** (for example `Use C:\Users\<you>\Downloads\CrmTranslations_X.zip`). The browser export is skipped, saving about 10k.
5. **Split very large solutions by table** (`Scope: only tables: Work Order, Booking`), one run per group of tables, each in a new session.
6. **Fill in the whole template.** When `Solution` and `Environment` are filled, Claude doesn't have to browse lists and ask you.
7. **Put recurring words in a terms file or the glossary** instead of explaining them in chat each time.
8. **Check your real usage** after a run: type `/usage`, or ask *"explain my usage"* for a breakdown.

### Common recipes

| I want to… | Template lines |
|---|---|
| Translate everything new | `Scope: new labels only` |
| Re-translate the whole solution | `Scope: all labels` |
| Only change one word everywhere | `Scope: only my words` + `My words: - Case = طلب` |
| Only some tables | `Scope: only tables: Work Order, Booking` |
| Review before importing | `Auto-approve: export` (Claude stops and asks before import) |

### Troubleshooting

| Problem | Fix |
|---|---|
| "I can't run this workflow in this chat" | You're in a regular chat: use the **Code** tab, or [Manual mode](#manual-mode-no-code-tab) |
| Plugin not found in a new session | Check `settings.json` (commas!), then restart the app |
| A note like "تم الترجمة" shows up in labels | Fix that line in `My words` / terms file (Step 4) and run again with `Scope: only my words` |
| Environment not in the list | You're signed in with an account that can't see it. Sign in with the right email in the browser pane |
| "Sheet has no 1025 column" | Turn on Arabic in the environment (Step 1), then run again |
| Import seems stuck or timed out | Don't re-import. Claude checks the import job in a new tab; small files are used by default |
| "Running scripts is disabled" | Company policy: ask IT |
| Labels still in English | Your UI language: ⚙ → Personalization → Languages → Arabic, then Ctrl+F5 |

**Updates:** start a new session. If you still get the old version: `/plugin marketplace update abdullah-magdy-plugins`.

---

## For maintainers

- Plugin lives in `plugins/d365-translate/`. Bump `version` in **both** `plugins/d365-translate/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` on every change, so users get the update.
- Command template: `plugins/d365-translate/commands/translate.md`. Workflow: `skills/d365-translate/SKILL.md`. Scripts: `skills/d365-translate/scripts/`.
- Team terminology: `skills/d365-translate/glossary.md` (change it through a pull request).
- Test locally before pushing: `/plugin marketplace add C:\path\to\this\folder`, then `/plugin install d365-translate@abdullah-magdy-plugins`.
