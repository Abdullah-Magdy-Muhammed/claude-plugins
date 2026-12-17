---
name: d365-translate
description: Translate a Dynamics 365 / Power Apps (Dataverse) solution's labels into another language (e.g. Arabic 1025) end to end - export translations from make.powerapps.com in the built-in browser, translate the CrmTranslations.xml with Claude using the glossary, import the result and publish. Use when the user asks to translate, localize or add Arabic (or any language) to a Power Apps / Dynamics 365 / Dataverse solution, or hands over a CrmTranslations zip.
---

# Dynamics 365 / Power Apps solution translation

Round trip: **Export translations → extract untranslated labels → Claude translates → apply → Import translations → Publish all**.
Scripts are PowerShell (no Python needed) in `scripts/` next to this file. `<skill>` below means this skill's base directory (shown as "Base directory for this skill" when it loads; inside the plugin it is `${CLAUDE_PLUGIN_ROOT}/skills/d365-translate`). Always run the scripts with the PowerShell tool (`& "<skill>\scripts\<name>.ps1" ...`), not by starting a new powershell.exe from Bash: the app's PowerShell tool is already allowed to run them. If it still says "running scripts is disabled" (a company group policy), stop and tell the user to ask IT; never change the execution policy yourself. Work in a fresh folder per run (the session's working folder), never inside Downloads.

## First run for a new user
Check quickly, and tell the user what is missing instead of failing later:
- Running in the Claude desktop app (Code tab) on Windows with the built-in browser tools (`mcp__Claude_Browser__*`) and the PowerShell tool. If either is missing, switch to **Manual mode** (below) instead of refusing: say in one line that the automatic export/import needs the Code tab, then translate.
- `powershell -NoProfile -Command "$PSVersionTable.PSVersion"` works (Windows PowerShell 5.1+).
- The user has System Customizer or System Administrator in the target environment.
- On first browser use they sign in to Microsoft themselves in the browser pane; it is remembered afterwards.
- Team terms live in `glossary.md`; if the user wants their own additions, suggest a PR to the plugin repo so everyone gets them.

## 0. Run with as few stops as possible
The goal is **one message from the user, then a finished, published translation**. The request may arrive via the `/d365-translate:translate` template (fields: Solution, Environment, Language, Scope, My words, Terms file, Auto-approve) or as free text; read the same fields from either.

**Fill gaps yourself before asking.** Environment: the one currently selected in make.powerapps.com if the user named none and only one fits. Solution: match the name loosely in the Solutions list (display or unique name). Language: Arabic (1025) unless stated. Scope: new labels only.
**If something is still missing or ambiguous, ask ONCE with a single `AskUserQuestion` form** (all missing fields together, real choices you read from the page, e.g. the 4 most recently modified matching solutions). Never ask in free text, never ask field by field.

**Approvals.** Downloading the export, importing and publishing need the user's OK. If their message says `Auto-approve: all` (or lists `export` / `import` / `publish`, or plainly says "and import and publish it"), that IS the approval: do those steps without asking again. Otherwise collect every missing approval in ONE yes/no `AskUserQuestion` right before the first of those steps ("Export, translate, import and publish <solution> in <env>?"), and don't ask again for the others.

**Words.** Merge, highest priority first: `My words` in the message → `Terms file` CSV (`English,Translation,Notes`; UTF-8) → `glossary.md` → your judgment. Accept `A = B`, `A -> B`, `A: B` or a pasted table. Whenever the user gives words, also correct labels that ALREADY have a translation containing those words (run extract twice: normal scope + `-Words <their English words>`, merge by id), so the app ends up consistent. Scope `only my words` = just the `-Words` run; `only tables: X, Y` = `-Entity`.

**Check the words before starting** (no stop when they are clean). Problems to catch: the translation side contains a note or status text (e.g. "تم الترجمة" = "translated", "done", "OK", "?"), quotes, a trailing period, both languages mixed, or two different translations for the same English word. If any, list them in ONE `AskUserQuestion` with the cleaned value as the first option ("Use أمر عمل (Recommended)"), and continue with the answer. If a singular is given but labels use the plural (e.g. "Work Order" given, "Work Orders" labels exist), derive the plural yourself and mention it in the report.

Scope reference: only empty cells (default), everything (`-All`), **only specific words** (`-Words`), **only specific tables** (`-Entity`).
Language LCIDs: 1025 Arabic, 1036 French, 1031 German, 3082 Spanish, 1055 Turkish, 1065 Persian, 1056 Urdu. Source is the base language, usually 1033.

Keep the user informed with one short line per stage (Exporting… / Translating 240 labels… / Importing… / Publishing…), not questions.

The target language must be enabled in the environment (Power Platform admin center → Environment → Settings → Product → Languages). If the export has no column for the target LCID, stop and tell the user to enable it.

## 1. Export in the built-in browser
Use the built-in browser (`mcp__Claude_Browser__*`; read the built-in-browser skill first). The user's Microsoft sign-in persists there; if a login.microsoftonline.com page appears, show the pane and ask the user to sign in, never type credentials.

1. `preview_start` url `https://make.powerapps.com`, switch environment via the top bar **Environment** picker if needed.
2. Go to **Solutions** (`/environments/<envId>/solutions`). Use `find` with the solution name to get its row.
3. Click the row's **⋮ (More actions)** button → hover **Translations** → **Export translations**. A confirm dialog may appear → **Export**.
4. Exporting downloads a file (`CrmTranslations_<Solution>_<version>.zip`, from their own environment): proceed if `export` was auto-approved, otherwise it is covered by the single approval question in step 0. Export of big solutions takes a minute; poll Downloads every ~10 s instead of waiting on the page.
5. Find the file: newest `CrmTranslations_*.zip` in `%USERPROFILE%\Downloads`:
   `Get-ChildItem $env:USERPROFILE\Downloads\CrmTranslations_*.zip | Sort LastWriteTime -Desc | Select -First 3`
   If it isn't there, ask the user for the path. Copy it into the working folder as the input.

(If the user already supplied a zip, skip to step 2.)

## 2. Extract what needs translating
```powershell
& "<skill>\scripts\extract.ps1" -ZipPath in.zip -Target 1025 -OutFile pending.json   # add -All to re-translate everything
```
`pending.json` = array of `{ id, context{Entity name, Object Column Name, ...}, source, current }`.

**Specific words only** (e.g. "change every label that says Case to طلب", or "translate just Work Order and Booking"):
```powershell
& "<skill>\scripts\extract.ps1" -ZipPath in.zip -Target 1025 -Words 'Case','Work Order' -OutFile pending.json
```
Matches whole words, any case, inside longer labels too ("Case Priority Level"); includes labels that already have a translation, so they can be corrected. Rewrite each matched label so the dictated term is used and the rest reads naturally; show the user the list (source → old → new) before applying.
**Specific tables only:** `-Entity 'Work Order','msdyn_workorder'` (value as it appears in the Entity name column; combine with `-Words` or `-All`).

## 3. Translate (Claude does this itself - no API key needed)
Read `glossary.md` (next to this file) and follow it strictly. Then go through `pending.json` in chunks of ~150 items and write **one** `translations.json` object `{ "<id>": "<translation>", ... }` (UTF-8). Rules:
- Use `context` to pick wording: `Entity name` tells the table/component; `Object Column Name` = `displayname`/`name` → short UI label (title-like, no trailing period); `description` → full sentence; Display Strings → UI messages.
- Keep placeholders and tokens exactly: `{0}`, `{1}`, `%s`, `&amp;`, line breaks, leading/trailing spaces that matter.
- Don't translate: product/brand names, schema names (`new_xxx`, prefixes like `abc_`), GUIDs, codes, emails, URLs. Leave a label as-is if it is one of those.
- Keep labels about as short as the source (labels max 100 chars for displayname, Display Strings may be longer).
- Same source text in the same context → same translation everywhere (consistency matters more than variety).
- If a source string is clearly a typo/test value (e.g. "asdf"), still translate sensibly or copy it, and list it in the report.
For very large files (>1,500 items), use subagents per chunk only if the user agrees; give each the glossary and rules above, then merge the JSON.

Then write `review.csv` (UTF-8 with BOM so Excel shows Arabic; columns id, entity, column, source, old, new) for a native-speaker check. Do NOT stop for review when import is approved; just mention the file in the final report.

## 4. Apply
```powershell
& "<skill>\scripts\apply.ps1" -ZipPath in.zip -Translations translations.json -Target 1025 -OutZip CrmTranslations_<Solution>_1025.zip
```
By default the output keeps **only the rows translated in this run** (header rows stay). Dataverse leaves every row not in the file unchanged, and the small file imports in seconds instead of timing out. Use `-Full` only if the user explicitly wants the complete file (e.g. to keep as a backup).
Check: `extract.ps1 -ZipPath <out> -Target 1025 -All` lists exactly the rows you translated, each with its new text.

## 5. Import and publish (changes the environment - confirm first)
Import only when approved (auto-approve or the single approval in step 0); never ask a second time.
1. Solutions → row **⋮** → **Translations** → **Import translations**.
2. In the dialog, upload the output zip with `mcp__Claude_Browser__file_upload` on the file input (find it with `find` "file" / read_page), then click **Import**.
3. **Don't sit on the import page waiting** - that is what times out. After clicking Import, poll with short calls only (`computer` wait ≤10 s, then `find` "success" / "error" / "imported"), at most ~6 times. If the page is still busy or a tool call times out, **do not click Import again** (a second import queues behind the first). Instead check progress in a **new tab** (`tabs_create` + `navigate`) with this read-only URL, using the environment URL (make.powerapps.com → ⚙ → Session details → Instance url):
   `https://<org>.crm<N>.dynamics.com/api/data/v9.2/importjobs?$select=name,solutionname,progress,startedon,completedon&$orderby=createdon desc&$top=3`
   `progress` 100 with a `completedon` = done. Read it with `get_page_text`; re-check every ~30 s.
4. If the import keeps timing out even with the trimmed file, split `translations.json` into parts of ~500 items, run apply.ps1 once per part, and import the parts one after another (each only after the previous finished).
5. Publish: open the solution → **Publish all customizations**, or with Power Platform CLI if installed (no browser wait): `pac solution publish --environment <environment url> --async`. Publishing can take minutes on big environments; poll the same way, never re-click.
6. Tell the user how to verify: switch their personal language (Settings → Personalization → Languages → User Interface Language) to the target language and open the app.

## Report back
End with ONE short summary: a status line (Exported ✓ Translated N ✓ Imported ✓ Published ✓), a table of up to 15 sample labels (English → Arabic, your words marked ★), counts (translated / corrected with user words / skipped existing / left as-is and why), clickable paths to review.csv and the output zip, and the 2-line how-to-check (⚙ → Personalization → Languages → Arabic → Ctrl+F5). Then anything this file can't cover:
- Canvas apps (need a translation table + `Language()`), JS web resources (use RESX web resources), email templates, Power Automate texts, Copilot/Power Pages content, data records - offer to handle those separately.

## Troubleshooting
- "Sheet has no 1025 column": language not enabled, or export made before enabling it → enable, re-export.
- Import error "file is not valid": make sure the zip was produced by apply.ps1 from an unmodified export of the same solution and that it contains `[Content_Types].xml` and `CrmTranslations.xml` at the root.
- Labels didn't change after import: publish all customizations, then hard-refresh the app (Ctrl+F5).
- Import "timed out" in the browser: the job usually keeps running on the server. Check the importjobs URL above before retrying; import a trimmed (default) file, or split it (step 5.4).

## Manual mode (no Code tab: claude.ai chat, mobile, no browser or PowerShell)
Do the translation, let the user do the Power Apps parts. Never refuse outright.
1. Tell the user in 3 short steps how to export: make.powerapps.com → Solutions → ⋮ → Translations → Export translations, then upload the zip (or `CrmTranslations.xml`).
2. Once uploaded: if you can run code, parse the SpreadsheetML the same way the scripts do (sheets "Localized Labels" and "Display Strings", header row with the LCID columns, cells may use `ss:Index`), fill the target column, and return a zip with only the changed rows (keep `[Content_Types].xml`). If you cannot run code, return a table `Entity | Column | English | Arabic` the user can paste into the target column in Excel.
3. Apply the same words, glossary and checks as the automatic flow.
4. Finish with the import steps: Solutions → ⋮ → Translations → Import translations → Publish all customizations → set UI language to Arabic, Ctrl+F5.
