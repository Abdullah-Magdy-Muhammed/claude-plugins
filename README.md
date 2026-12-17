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
| `Environment` | Name from the environment picker | Uses the one currently open |
| `Language` | `Arabic`, `French`… or an LCID like `1025` | Arabic |
| `Scope` | `new labels only` · `all labels` · `only my words` · `only tables: Work Order, Booking` | `new labels only` |
| `My words` | One per line: `English = Translation` | Glossary + Claude's choice |
| `Terms file` | Path to a CSV of words (see below) | Not used |
| `Auto-approve` | `all`, or any of `export, import, publish` | Claude asks **once**, with a yes/no button |

**How your words are applied:** they win over everything else (My words → Terms file → team glossary → Claude's choice). Labels that were *already* translated but contain your words are corrected too, so the whole app stays consistent.

Send just `/d365-translate:translate` with nothing after it, and Claude replies with an empty template to fill in.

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
