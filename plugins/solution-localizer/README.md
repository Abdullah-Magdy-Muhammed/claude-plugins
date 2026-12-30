# Solution Localizer

Translate a Dynamics 365 / Power Apps (Dataverse) solution into any language installed in your environment (Arabic, French, …) with Claude. It exports the labels, translates them with your words, imports the result and publishes.

**Quick start:** send `/solution-localizer:translate` with nothing after it and click the answers.

[← All plugins](../../README.md)

**On this page**

- **Set up once:** [where it works](#read-first-where-it-works) · [1. Language](#step-1--turn-on-your-language-in-the-environment-one-time-per-environment) · [2. Install](#step-2--install-the-plugin-one-time)
- **Translate:** [3. Open a session](#step-3--open-a-code-session) · [4. Your words](#step-4--prepare-your-words) · [5. Start](#step-5--start-the-translation) · [6. Claude works](#step-6--claude-does-the-rest) · [7. Check](#step-7--check-the-result-in-the-app)
- **More:** [manual mode](#manual-mode-no-code-tab) · [reference](#reference) · [recipes](#common-recipes) · [troubleshooting](#troubleshooting)

## Requirements
Claude desktop app (Code tab) on Windows · Windows PowerShell 5.1+ (built in) · target language enabled in the environment · System Customizer role.

**Not covered by the translation file:** canvas apps, JS web resources, email templates, Power Automate texts, Copilot / Power Pages content, data records.

---

## Read first: where it works

| Where you run it | What works |
|---|---|
| **Claude desktop app → Code tab, on Windows** | ✅ **Everything, automatically:** export → translate → import → publish |
| claude.ai chat (web, desktop Chat tab, mobile) | ⚠️ **Translation only.** Chat has no built-in browser and no PowerShell, so you export and import by hand. See [Manual mode](#manual-mode-no-code-tab) |

If Claude replies *"I can't run this workflow in this chat"*, you are in a regular chat. Open the **Code** tab in the Claude desktop app and start a new session there.

---

## Step 1 – Turn on your language in the environment (one time per environment)

Claude can translate only into languages installed in the environment. If yours is already there, skip this step.

1. Go to **admin.powerplatform.microsoft.com** → **Manage → Environments** → choose your environment.
2. **Settings → Product → Languages** → tick your language, for example **Arabic (1025)** → **Apply**.
3. Wait 10–30 minutes while it installs. You need the **System Administrator** role.

## Step 2 – Install the plugin (one time)

**In the Claude app** (easiest):

1. Open **Customize** in the left sidebar → **Plugins**.
2. **Add → Add marketplace → Add from a repository**, and enter `Abdullah-Magdy-Muhammed/claude-plugins`.
3. Open **Discover**, select **solution-localizer**, and add it. You don't need solution-designer.

It is saved to your account, so it also appears in the **Code** tab when you sign in with the same account. On a Team or Enterprise plan, an owner may have to allow new marketplaces.

**In a terminal** (Claude Code):

```
/plugin marketplace add Abdullah-Magdy-Muhammed/claude-plugins
/plugin install solution-localizer@abdullah-magdy-plugins
```

**With a settings file** (if neither works for you). Open `%USERPROFILE%\.claude\settings.json` and add this inside the outer `{ }` (watch the commas):
```json
"extraKnownMarketplaces": {
  "abdullah-magdy-plugins": {
    "source": { "source": "github", "repo": "Abdullah-Magdy-Muhammed/claude-plugins" }
  }
},
"enabledPlugins": {
  "solution-localizer@abdullah-magdy-plugins": true
}
```

## Step 3 – Open a Code session

1. Claude desktop app → **Code** tab → **New session**. Plugins load only when a session starts.
2. Check the plugin loaded: ask *"Which skill would you use to translate a Power Apps solution?"* It should name **solution-localizer**.
3. The first time Claude opens Power Apps, **sign in with your Microsoft account** in the browser pane. It is remembered afterwards.

**Which projects can Claude see?** The email you sign in with decides which environments appear (your organization's tenant). You then pick the one to work on in the first question, or name it in the `Environment:` line. If a client gave you a separate email, sign in with that account to see their environments.

## Step 4 – Prepare your words

Tell Claude how specific words must be translated. Each line is **English = translation, and nothing else** (the examples here use Arabic):

```
- Case = طلب
- Work Order = أمر عمل
- Work Orders = أوامر العمل
```

| ✅ Do | ❌ Don't |
|---|---|
| `Work Order = أمر عمل` | `Work Order = تم الترجمة أمر عمل`. Everything after `=` goes into **every** label, notes included |
| Add plurals as separate lines: `Work Orders = أوامر العمل` | Expect Claude to guess the plural you want |
| Put notes in the terms file's **Notes** column | Put notes, quotes or a trailing `.` after the translation |

Where to put your words (highest priority first):
1. **`My words`** in the prompt: a few words, this run only.
2. **Terms file:** a CSV per client or project, reused every time ([how](#terms-file-a-saved-word-list)).
3. **Team glossary** [`glossary.md`](skills/solution-localizer/glossary.md): Arabic words for every project. For another language add `glossary.<LCID>.md` next to it, for example `glossary.1036.md` for French. Change it through a pull request.

Claude checks your words before it starts. If a translation looks like it contains a note (for example "تم الترجمة" = "translated"), it asks you to fix it first.

## Step 5 – Start the translation

### Option A: guided (easiest)

Send this with nothing after it:

```
/solution-localizer:translate
```

Claude guides you through 5 steps, and you click the answers:

| Step | You choose | What you see |
|---|---|---|
| **1 of 5** | **Environment** | The environments your account can access |
| **2 of 5** | **Solution** | The solutions **inside that environment**, most recent first |
| **3 of 5** | **Language** | The languages **installed in that environment**, with how many labels are already translated |
| **4 of 5** | **Table names** | Every table in the solution, with a suggested name and plural. Accept it, type your own, or click **Skip** ([explained](#table-names-name-and-plural-for-each-table)) |
| **5 of 5** | **How far to go** | The three run modes below |

| Run mode | Export | Translate | Import | Publish | Choose it when |
|---|:-:|:-:|:-:|:-:|---|
| **Export only** | ✅ | ✅ | – | – | You want to review the translation first. Nothing changes in the environment |
| **Export + import** | ✅ | ✅ | ✅ | – | You want the labels loaded, and will publish later |
| **Export + import + publish** | ✅ | ✅ | ✅ | ✅ | You want users to see the translation when it finishes |

If you stop early, Claude offers the next step at the end (*"Import now?"*, *"Publish now?"*) and continues from the same files.

### Option B: one message (no questions)

Copy this, fill in the lines, and send it. Claude asks only about `Environment`, `Solution`, `Language`, `Table names` or `Run mode` if you leave them empty:

```
/solution-localizer:translate
Environment: My Dev Environment
Solution: Customer Service Core
Language: Arabic
Table names: skip
Run mode: Export + import + publish
Scope: new labels only
My words:
- Case = طلب
- Work Order = أمر عمل
- Work Orders = أوامر العمل
Terms file:
```

| Field | What to write | If you leave it empty |
|---|---|---|
| `Environment` | Name from the environment picker, or its URL ([how to find it](#finding-your-environment-name-and-url)) | Claude shows you a list to pick from |
| `Solution` | Name as shown in Power Apps → Solutions | Claude shows you the solutions in that environment |
| `Language` | `Arabic`, `French`… or an LCID like `1025`. It must be installed in the environment | Claude shows you the installed languages to pick from |
| `Table names` | One per line: `Work Order = أمر عمل / أوامر العمل`, or `skip` ([explained](#table-names-name-and-plural-for-each-table)) | Claude goes through every table, and you can skip any of them |
| `Run mode` | `Export only` · `Export + import` · `Export + import + publish` ([explained](#run-mode-how-far-claude-goes)) | Claude asks you to pick one |
| `Scope` | `new labels only` · `all labels` · `only my words` · `only tables: Work Order, Booking` ([explained](#scope-which-labels-get-translated)) | `new labels only` |
| `My words` | One per line: `English = Translation` (see Step 4) | Glossary + Claude's choice |
| `Terms file` | Path to a CSV of words ([explained](#terms-file-a-saved-word-list)) | Not used |

Each run uses roughly 25k–150k tokens depending on solution size. See [Token usage and how to save tokens](#token-usage-and-how-to-save-tokens).

## Step 6 – Claude does the rest

Import and publish run only if your run mode includes them.

1. **Export:** opens make.powerapps.com → your environment → Solutions → ⋮ → Translations → Export translations. Power Apps gives the labels only as a downloaded file, so Claude needs this untranslated original to work from. It moves the file out of your Downloads folder into the session's folder; you don't need to do anything with it.
2. **Translate:** new labels, plus existing labels that contain your words, using your words → terms file → glossary.
   Repeated texts are translated once and copied to every label that uses them.
3. **Check:** looks for empty translations, missing placeholders such as `{0}`, and texts too long to import. If it finds one, Claude fixes it before anything is imported ([explained](#automatic-check-and-undo)).
4. **Import:** saves an undo file, builds a small file with only the changed rows (fast, no timeouts) → Import translations.
5. **Publish:** Publish all customizations.
6. **Summary:**

> **Exported ✓ Translated 214 ✓ Imported ✓ Published ✓**
>
> | English | Arabic |
> |---|---|
> | Case Priority Level ★ | مستوى أولوية الطلب |
> | Technician Arrival Notes | ملاحظات وصول الفني |
>
> ★ = your words. Full list: `review.csv` (opens in Excel)

## Step 7 – Check the result in the app

1. Open the app → **⚙ → Personalization Settings → Languages** → **User Interface Language = your language** → OK.
2. Press **Ctrl+F5**. Your labels now show in that language (Arabic also switches to right-to-left layout).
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
3. **Download** the translated file Claude gives back. If it can't create files there, it gives you a table to paste into that language's column in Excel.
4. **Import:** Solutions → **⋮** → **Translations** → **Import translations** → choose the file → **Import**.
5. **Publish:** open the solution → **Publish all customizations**.
6. Check the result as in [Step 7](#step-7--check-the-result-in-the-app).

---

## Reference

### Scope: which labels get translated
| Write | Claude translates |
|---|---|
| `new labels only` (default) | Only labels with **no translation yet** in the chosen language. Existing translations stay, except labels containing your words, which get corrected |
| `all labels` | **Every** label, re-translated from scratch, even ones that already have a translation |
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

1. Copy [`terms-template.csv`](templates/terms-template.csv) and rename it, for example `client-a-terms.csv`.
2. Fill it in Excel. **Translation** holds only the translation, in the language of this run; anything else goes in **Notes**.
3. Save as **CSV UTF-8**, otherwise Arabic and accented letters are lost.
4. Put its path in the prompt: `Terms file: C:\Users\<you>\Documents\client-a-terms.csv`

Keep one file per client and language: `client-a-terms.csv` (Case = طلب), `client-b-terms.csv` (Case = حالة).

### Table names: name and plural for each table
After you choose the language, Claude lists **every table in the solution** and asks for its name and plural in that language, four tables at a time:

| You click | What happens |
|---|---|
| **The suggestion** | Uses Claude's suggested name and plural |
| **Other** | Type your own as `singular / plural`, for example `طلب / طلبات`. If you type only the singular, Claude works out the plural |
| **Skip** | That table's name and plural stay exactly as they are now |
| **Skip all the rest** | Claude stops asking about the remaining tables |

- The names you choose are also used wherever the table is mentioned in views, forms and messages, so the app stays consistent.
- With more than 12 tables, Claude first asks whether to go through all of them, only those without a translation, or none.
- Only tables whose names are in the solution's translation file can be listed. If one is missing, add the table to the solution with its metadata, then run again.

### Run mode: how far Claude goes
The run mode is also your permission: Claude does exactly those steps without asking again, and nothing beyond them.

| Write | Claude does | You end up with |
|---|---|---|
| `Export only` | Gets the labels from Power Apps and translates them | The **translated** files: `review.csv` to check, and a zip ready to import |
| `Export + import` | The same, then uploads the translation into your environment | Labels loaded, waiting to be published |
| `Export + import + publish` | Everything | Labels live for users |

- **Publish** uses *Publish all customizations*, so it also publishes other unpublished changes in that environment. Check with your team first in a shared environment.
- **Tip:** use `Export only` the first time, or on Production. You can correct the `new` column in `review.csv`, then answer *"Import now?"*.
- **Older prompts** with `Auto-approve:` still work: `all` = Export + import + publish, `export, import` = Export + import, `export` = Export only.

### Automatic check and undo
**Check.** Before building the import file, the plugin checks every translation:

| Found | What happens |
|---|---|
| Empty translation, a missing or changed placeholder (`{0}`), or more than 500 characters (the Dataverse import limit) | **Stops.** Claude fixes it and checks again |
| Text still in English, a very long name, or the same text translated in different ways | Continues, and Claude fixes it or mentions it in the summary. Product names such as Bing Maps are fine |

**Undo.** Each run also saves `undo.zip` in the session's folder, holding the previous text of the labels it changes. If you don't like the result, say *"undo this translation"* and Claude imports that file after you confirm. You can also import it yourself: Solutions → ⋮ → Translations → Import translations, then publish.

- Labels that had **no translation before** keep the new one: undo restores old texts, it doesn't empty labels.
- Keep `undo.zip` somewhere safe if you may need it later. It is deleted when you delete the session.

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
| **Per different text** translated | Reading the text with where it's used + writing the translation. Repeated texts are counted once | ~120 |

#### Totals for one run

Count **different texts**, not labels: a real Field Service solution with 1,280 labels has only 572 different texts.

| Solution size | Total, about |
|---|---|
| Small (50 texts) | ~25k–40k |
| Medium (300 texts) | ~55k–70k |
| Large (1,000 texts) | ~140k–155k |
| Very large (3,000+ texts) | Done in chunks. Consider splitting by table (see tips) |

#### Tips to use fewer tokens

1. **Keep the default `Scope: new labels only`.** Labels that already have a translation are skipped and cost nothing. Use `all labels` only when you really want everything re-translated.
2. **For small fixes, use `Scope: only my words`.** Changing one word across the app touches only a handful of labels, so it's cheap.
3. **Start a new session for each translation run.** Earlier work in a long session stays in the context and is paid for again on every message.
4. **Already have the export zip? Give Claude the path** (for example `Use C:\Users\<you>\Downloads\CrmTranslations_X.zip`). The browser export is skipped, saving about 10k.
5. **Split very large solutions by table** (`Scope: only tables: Work Order, Booking`), one run per group of tables, each in a new session.
6. **Fill in the whole template.** When `Environment`, `Solution`, `Language` and `Run mode` are filled, Claude doesn't have to browse lists and ask you.
7. **Put recurring words in a terms file or the glossary** instead of explaining them in chat each time.
8. **Check your real usage** after a run: type `/usage`, or ask *"explain my usage"* for a breakdown.

### Common recipes

| I want to… | Template lines |
|---|---|
| Translate everything new | `Scope: new labels only` |
| Re-translate the whole solution | `Scope: all labels` |
| Only change one word everywhere | `Scope: only my words` + `My words: - Case = طلب` |
| Only some tables | `Scope: only tables: Work Order, Booking` |
| Review before importing | `Run mode: Export only` (Claude offers to import at the end) |
| Load now, publish later | `Run mode: Export + import` |

### Troubleshooting

| Problem | Fix |
|---|---|
| "I can't run this workflow in this chat" | You're in a regular chat: use the **Code** tab, or [Manual mode](#manual-mode-no-code-tab) |
| Plugin not found in a new session | Check it is on in **Customize → Plugins** (or check `settings.json`, commas!), then restart the app |
| A note like "تم الترجمة" shows up in labels | Fix that line in `My words` / terms file (Step 4) and run again with `Scope: only my words` |
| Environment not in the list | You're signed in with an account that can't see it. Sign in with the right email in the browser pane |
| Your language isn't in the list, or "Sheet has no … column" | Turn it on in the environment (Step 1), then run again so Claude exports a new file |
| I want the old translations back | Say *"undo this translation"*, or import `undo.zip` yourself ([explained](#automatic-check-and-undo)) |
| Import seems stuck or timed out | Don't re-import. Claude checks the import job in a new tab; small files are used by default |
| "Running scripts is disabled" | Company policy: ask IT |
| Labels still in English | Your UI language: ⚙ → Personalization → Languages → your language, then Ctrl+F5 |

**Renamed:** this plugin was called `d365-translate` before version 1.7.0. Existing installs move to the new name when they update; the command is now `/solution-localizer:translate`.

**Updates:** **In the app:** Customize → Plugins → **Check for updates** on the marketplace. **In a terminal:** `/plugin marketplace update abdullah-magdy-plugins`. Then start a new chat or session.

---

## Files
| File | Purpose |
|---|---|
| `commands/translate.md` | The `/solution-localizer:translate` command: guided start or one-message template |
| `templates/terms-template.csv` | Starter word list (English, Translation, Notes) – open in Excel, save as CSV UTF-8 |
| `skills/solution-localizer/SKILL.md` | The workflow Claude follows |
| `skills/solution-localizer/glossary.md` | Team terminology for Arabic (edit via PR). Other languages: add `glossary.<LCID>.md`, e.g. `glossary.1036.md` |
| `skills/solution-localizer/scripts/languages.ps1` | Lists the languages installed in the environment → `languages.json` |
| `skills/solution-localizer/scripts/extract.ps1` | Lists each different text to translate once (`-All`, `-Words`, `-PlusNew`, `-Entity`, `-ExcludeIds`) → `pending.json` |
| `skills/solution-localizer/scripts/tables.ps1` | Lists every table with its name, plural and current translation → `tables.json` |
| `skills/solution-localizer/scripts/apply.ps1` | Checks the translations, then writes the small import zip, `undo.zip` and `review.csv` (`-Full` for the whole file) |

Independent project, not made or endorsed by Microsoft. Dynamics 365, Power Apps and Dataverse are Microsoft products.

## License

[MIT](LICENSE) © 2026 Abdullah Magdy
