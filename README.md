# Claude Code plugins by Abdullah Magdy

Claude Code plugins for Dynamics 365 / Power Platform, by Abdullah Magdy.

| Plugin | What it does |
|---|---|
| [`d365-translate`](plugins/d365-translate/README.md) | Translates a Dynamics 365 / Power Apps solution to Arabic (or any language) **from one message**: export → translate with your words → import → publish. |

---

## ⚡ Quick start: translate a solution in one message

Copy this, fill in the lines, and send it to Claude:

```
/d365-translate:translate
Solution: Customer Service Core
Environment: My Dev Environment
Language: Arabic
Scope: new labels only
My words:
- Case = طلب
- Work Order = أمر عمل
Terms file:
Auto-approve: all
```

That's it. Claude exports, translates, imports and publishes, then shows a summary like this:

> **Exported ✓ Translated 214 ✓ Imported ✓ Published ✓**
>
> | English | Arabic |
> |---|---|
> | Case Priority Level ★ | مستوى أولوية الطلب |
> | Technician Arrival Notes | ملاحظات وصول الفني |
>
> ★ = your words. Full list: `review.csv`

**What you still do yourself:** sign in to Microsoft in the browser pane the first time, and allow make.powerapps.com if the app asks. Nothing else.

### Template fields

| Field | What to write | If you leave it empty |
|---|---|---|
| `Solution` | Name as shown in Power Apps → Solutions | Claude shows you a list to pick from |
| `Environment` | Name from the environment picker, or its URL ([how to find it](#finding-your-environment-name-and-url)) | Uses the one currently open |
| `Language` | `Arabic`, `French`… or an LCID like `1025` | Arabic |
| `Scope` | `new labels only` · `all labels` · `only my words` · `only tables: Work Order, Booking` | `new labels only` |
| `My words` | One per line: `English = Translation` | Glossary + Claude's choice |
| `Terms file` | Path to a CSV of words (see below) | Not used |
| `Auto-approve` | `all`, or any of `export, import, publish` | Claude asks **once**, with a yes/no button |

**How your words are applied:** they win over everything else (My words → Terms file → team glossary → Claude's choice). Labels that were *already* translated but contain your words are corrected too, so the whole app stays consistent.

Send just `/d365-translate:translate` with nothing after it, and Claude replies with an empty template to fill in.

### Scope, Terms file and Auto-approve explained

#### Scope: which labels get translated
| Write | Claude translates |
|---|---|
| `new labels only` (default) | Only labels with **no Arabic yet**. Existing Arabic stays, except labels containing your words, which get corrected |
| `all labels` | **Every** label, re-translated from scratch, even ones that already have Arabic |
| `only my words` | Only labels containing the words under `My words`. Nothing else changes |
| `only tables: Work Order, Booking` | Only labels from those tables |

**Example:** your solution has 300 labels, 250 already in Arabic.
- `new labels only` → translates the 50 missing ones.
- `only my words` with `Case = طلب` → changes only labels with "Case", for example the 12 that contain it.

#### Terms file: a saved word list
`My words` is for a few words typed straight into the prompt. A **terms file** is the same thing kept in an Excel/CSV file, so you don't retype the words each time:

| English | Translation | Notes |
|---|---|---|
| Case | طلب | Client A uses "request" |
| Work Order | أمر عمل | |
| Technician | فني | |

Write its path in the prompt:
```
Terms file: C:\Users\<you>\Documents\client-a-terms.csv
```
Keep one file per client: `client-a-terms.csv` (Case = طلب), `client-b-terms.csv` (Case = حالة). Pick the right file for each project.
To create one: copy [`terms-template.csv`](plugins/d365-translate/templates/terms-template.csv), fill it in Excel, and save it as **CSV UTF-8** (otherwise the Arabic is lost). If you only have 2–3 words, skip the file and use `My words`.

#### Auto-approve: which steps run without asking you
Normally Claude asks before steps that download or change things. This line gives permission up front:

| Write | Claude asks you before… |
|---|---|
| `all` | Nothing. It runs from start to finish |
| `export` | Importing and publishing, so you can check `review.csv` first |
| `export, import` | Publishing |
| *(empty)* | It asks **one** yes/no question before starting |

The steps it covers:
- **export**: downloading the translation file from Power Apps
- **import**: uploading the Arabic into your environment
- **publish**: making the changes live for users

**Tip:** use `export` while you're testing, so you can review the Arabic first. Use `all` once you trust it.

#### Full example
```
/d365-translate:translate
Solution: Customer Service Core
Environment: My Dev Environment
Language: Arabic
Scope: new labels only
My words:
- Case = طلب
Terms file: C:\Users\<you>\Documents\client-a-terms.csv
Auto-approve: all
```
This means: translate every label that has no Arabic yet, use your words and your client's word list, then import and publish without asking.

### Finding your environment name and URL

For the `Environment:` line you can write any of these:

| You can write | Example | Where to find it |
|---|---|---|
| **Environment name** (easiest) | `My Dev Environment` | make.powerapps.com → **Environment** picker at the top right |
| **Maker portal URL** | `https://make.powerapps.com/environments/<environment-id>/home` | The browser address bar, after you pick the environment in Power Apps |
| **Instance (org) URL** | `https://<org>.crm4.dynamics.com` | See below |

**How Claude uses them:** it opens make.powerapps.com, picks the environment from the picker, and reads the environment ID from the address bar (`/environments/<environment-id>/...`). It goes straight to `/environments/<environment-id>/solutions`. You never have to type the ID yourself.

**Instance (org) URL:** Claude needs this only to check import progress or to publish with `pac`, and it finds the URL itself. If you want to look it up:
1. **Power Apps:** make.powerapps.com → pick the environment → ⚙ (top right) → **Session details** → copy **Instance url**.
2. **Admin center:** admin.powerplatform.microsoft.com → **Manage → Environments** → click the environment → **Environment URL**.
3. **Inside a model-driven app:** the address bar shows it, for example `https://<org>.crm4.dynamics.com/main.aspx?appid=...`.
4. **Power Platform CLI:** `pac env list` lists every environment you can access, with its URL.

The `crm` number depends on the region: `crm` (North America), `crm4` (Europe), `crm15` (UAE), and others. Use whatever your URL shows.

### Common recipes

| I want to… | Template lines |
|---|---|
| Translate everything new | `Scope: new labels only` |
| Re-translate the whole solution | `Scope: all labels` |
| Only change one word everywhere | `Scope: only my words` + `My words: - Case = طلب` |
| Only some tables | `Scope: only tables: Work Order, Booking` |
| Review before importing | `Auto-approve: export` (Claude stops and asks before import) |

### Reusable word lists (per client / project)

For many words, or the same words every time, use a terms file:

1. Copy [`plugins/d365-translate/templates/terms-template.csv`](plugins/d365-translate/templates/terms-template.csv) and rename it, for example `client-x-terms.csv`.
2. Open it in Excel and fill in the columns **English | Translation | Notes**. When saving, choose **CSV UTF-8**, so the Arabic is kept.
3. Add it to the template: `Terms file: C:\Users\<you>\Documents\client-x-terms.csv`

Words that every project should use belong in the team glossary instead: [`glossary.md`](plugins/d365-translate/skills/d365-translate/glossary.md). Change it through a pull request.

---

## Install (one time, ~2 minutes)

**You need:** Claude desktop app (Code tab) on Windows, read access to this repo, and System Customizer (or System Administrator) in the Power Apps environment. The target language must be turned on in that environment (Power Platform admin center → Environment → Settings → Product → Languages).

**Option A – Claude CLI:**
```
/plugin marketplace add Abdullah-Magdy-Muhammed/claude-plugins
/plugin install d365-translate@abdullah-magdy-plugins
```

**Option B – settings file** (works for the desktop app). Add to `%USERPROFILE%\.claude\settings.json`, inside the outer `{ }`:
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

Then start a **new session**. Check: ask Claude *"Which skill would you use to translate a Power Apps solution?"* – it should name **d365-translate**.

**Updates:** start a new session. If you still get the old version: `/plugin marketplace update abdullah-magdy-plugins`.

## Troubleshooting

| Problem | Fix |
|---|---|
| Plugin not found in a new session | Check `settings.json` (commas!), then restart the app |
| "Sheet has no 1025 column" | Turn on Arabic in the environment, then run again |
| Import seems stuck or timed out | Don't re-import. Claude checks the import job in a new tab; small files are used by default |
| "Running scripts is disabled" | Company policy: ask IT |
| Labels still in English | Your UI language: ⚙ → Personalization → Languages → Arabic, then Ctrl+F5 |

---

## For maintainers

- Plugin lives in `plugins/d365-translate/`. Bump `version` in **both** `plugins/d365-translate/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` on every change, so users get the update.
- Command template: `plugins/d365-translate/commands/translate.md`. Workflow: `skills/d365-translate/SKILL.md`. Scripts: `skills/d365-translate/scripts/`.
- Team terminology: `skills/d365-translate/glossary.md` (change it through a pull request).
- Test locally before pushing: `/plugin marketplace add C:\path\to\this\folder`, then `/plugin install d365-translate@abdullah-magdy-plugins`.
