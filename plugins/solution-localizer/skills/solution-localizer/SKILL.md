---
name: solution-localizer
description: Translate a Dynamics 365 / Power Apps (Dataverse) solution's labels into another language end to end, letting the user pick from the languages installed in the environment (Arabic, French, ...) - export translations from make.powerapps.com in the built-in browser, translate the CrmTranslations.xml with Claude using the glossary, import the result and publish. Use when the user asks to translate, localize or add Arabic (or any language) to a Power Apps / Dynamics 365 / Dataverse solution, or hands over a CrmTranslations zip.
---

# Dynamics 365 / Power Apps solution translation

Round trip: **Export translations → extract untranslated texts (each different text once) → Claude translates → apply (checks, builds the import file and an undo file) → Import translations → Publish all**.
Scripts are PowerShell (no Python needed) in `scripts/` next to this file. `<skill>` below means this skill's base directory (shown as "Base directory for this skill" when it loads; inside the plugin it is `${CLAUDE_PLUGIN_ROOT}/skills/solution-localizer`). Always run the scripts with the PowerShell tool (`& "<skill>\scripts\<name>.ps1" ...`), not by starting a new powershell.exe from Bash: the app's PowerShell tool is already allowed to run them. If it still says "running scripts is disabled" (a company group policy), stop and tell the user to ask IT; never change the execution policy yourself. Work in a fresh folder per run (the session's working folder), never inside Downloads.

## First run for a new user
Check quickly, and tell the user what is missing instead of failing later:
- Running in the Claude desktop app (Code tab) on Windows with the built-in browser tools (`mcp__Claude_Browser__*`) and the PowerShell tool. If either is missing, switch to **Manual mode** (below) instead of refusing: say in one line that the automatic export/import needs the Code tab, then translate.
- `powershell -NoProfile -Command "$PSVersionTable.PSVersion"` works (Windows PowerShell 5.1+).
- The user has System Customizer or System Administrator in the target environment.
- On first browser use they sign in to Microsoft themselves in the browser pane; it is remembered afterwards.
- Team terms live in `glossary.md`; if the user wants their own additions, suggest a PR to the plugin repo so everyone gets them.

## 0. Run with as few stops as possible
The request may arrive via the `/solution-localizer:translate` template (fields: Environment, Solution, Table names, Run mode, Language, Scope, My words, Terms file) or as free text; read the same fields from either. Whatever is filled in is never asked again; a complete request runs with no questions.

**Guided start: always in this order, environment → solution → language → table names → run mode.** Solutions belong to an environment, so never ask for, search for or open a solution before the environment is settled. Skip every step the user already answered. Ask only with `AskUserQuestion` (clickable choices read from the page, never free text) and start each question with its step number, so the user sees where they are.

- **Step 1 of 5: environment** (header `Environment`). Open make.powerapps.com, open the **Environment** picker and read the list. If the user named one, match it loosely by name, URL or ID. If they named none, **always ask, never assume the one currently selected**; only when the account can see exactly one environment, use it and say so. Show up to 4 choices with the currently selected one first; the description gives its type (Production / Sandbox / Developer / Default) when the page shows it. If there are more than 4, first list all names in a short message, and tell the user to choose **Other** and type a name for the rest.
- **Step 2 of 5: solution** (header `Solution`). End the question text with "I'll read its labels right after this (nothing changes in the environment)." Switch to that environment first, then read its Solutions list. If the user named one, match it loosely (display or unique name). Otherwise, or if several match, show up to 4 unmanaged solutions, most recently modified first, with version and modified date in the description; **Other** is for typing another name. If the named solution isn't there, say it isn't in <environment> and show the choices from that environment.
- **Step 3 of 5: language** (header `Language`). As soon as the solution is settled, do section 1 (export), then read the installed languages as described in **Language** below. Never assume Arabic.
- **Step 4 of 5: table names.** List the solution's tables in the chosen language, then ask for each table's name and plural as described in **Table names** below.
- **Step 5 of 5: how far to go** (header `Run mode`). Ask as below. In this same form add a question for each of these the user left out, but only when the request was empty or nearly empty: `Scope` (new labels only (Recommended) / all labels / only my words) and `My words` (Use the glossary (Recommended) / I have a terms file; Other = type `Case = طلب`). Otherwise use the defaults silently: new labels only, glossary. The language is never a silent default.

**Language (step 3).** Run `& "<skill>\scripts\languages.ps1" -ZipPath in.zip -OutFile languages.json`. The export has one column per language installed in the environment, so this list is exactly what can be a target; each entry has `lcid`, `name`, `nativeName`, `isBase`, `labels`, `translated`. Call the chosen target's LCID `<target>` and the `isBase` LCID `<base>`, and pass **both** to every script (`-Source <base> -Target <target>`).
- Ask with one `AskUserQuestion`: "Step 3 of 5: Translate **<solution>** into which language?" One option per installed language except the base: label `Arabic (1025)` (plain language name, no region unless two entries share the language), description `<nativeName>: <translated> of <labels> labels already translated`. More than 4: list all in a short message first, show the 4 with the fewest translated labels, and tell the user to choose **Other** for the rest.
- Only one installed target: still ask, with it as the first option and `Another language` as the second ("Not installed in this environment yet. I'll show you how to add it").
- `Another language`, a language that isn't installed, or no target at all: say which languages are installed, and that a System Administrator adds one in Power Platform admin center → Environments → <environment> → Settings → Product → Languages (10-30 minutes). Offer the installed ones, or stop. After a language is added, export again: the old file has no column for it. Never enable a language yourself.
- Language given in the message (name in any language, or LCID): match it to the list and don't ask. If only the region differs (French (Canada) asked, French (France) installed), ask.
- One language per run. For a second one, copy `in.zip` into a new folder and start again from this step there, so each language keeps its own `undo.zip`.

**Table names (step 4).** Run `& "<skill>\scripts\tables.ps1" -ZipPath in.zip -Source <base> -Target <target> -OutFile tables.json`. It lists every table with `name`, `plural`, `currentName`, `currentPlural` and their ids, tables with the most labels first. Cover **every** table in it, not just some; the user skips the ones they don't need.
- First say in one line how many tables there are and how to answer: "Pick a suggestion, click Skip, or choose Other and type your own as `singular / plural`."
- One `AskUserQuestion` question per table, 4 tables per form, form after form until all are done or the user skips the rest. Header `Table 3/12`. Text: "Step 4 of 5: <language> for **Work Order** (plural: **Work Orders**)?" Options:
  1. The suggestion as `<singular> / <plural>`, from the user's words → terms file → glossary → your judgment. Description: `Suggested: singular / plural`. Leave this option out if it equals the current translation.
  2. `Skip`: "Leave this table's name as it is", plus "now: <currentName> / <currentPlural>" or "now: no <language>".
  3. `Skip all the rest`: "Don't ask about the remaining tables". If chosen for any table in a form, still use that form's other answers, then stop asking.
- More than 12 tables: first ask one question, "This solution has 30 tables. Which ones do you want to name?": `All of them` / `Only tables without <language>` (leave out if none) / `Skip this step`.
- Typed answers: accept `/`, `,`, `|` or a new line between singular and plural. If only one form is given, derive the plural yourself and show it. Apply **Check the words before starting** to them too.
- After the last form, show the chosen names once as a table (English, Singular, Plural), without a question.
- **Using the answers:** write both names to `translations.json` under `nameId` and `pluralId`, exactly as given. Also treat each pair as `My words` with the highest priority, so the table is called the same in views, forms and messages (match the longest name first: "Inspection Template" before "Inspection"). A table the user skipped keeps its two name rows exactly as they are, even with scope `all labels`: pass its `nameId` and `pluralId` to extract.ps1 as `-ExcludeIds`. `Skip this step` or `Table names: skip` means no names were given: handle those rows by the normal scope.
- `Table names:` lines in the message (`Work Order = أمر عمل / أوامر العمل`) answer those tables; ask only about the others. `Table names: skip` skips the step. No tables in the list (e.g. a solution with only choices or reports): say so in one line and go on.

**Run mode question.** Text: "Step 5 of 5: How far should I go with <solution> in <environment>?" Exactly these options, in this order, each with its `preview`:

| Label | Description | Preview |
|---|---|---|
| `Export only` | Safest. Get the translated file, not the original. Nothing changes in the environment. | `✓ Export  ✓ Translate  ✗ Import  ✗ Publish` + "You get: review.csv and a ready-to-import zip" |
| `Export + import` | Also load the translations into the environment. Users may not see them until you publish. | `✓ Export  ✓ Translate  ✓ Import  ✗ Publish` + "You get: labels in the environment, waiting for publish" |
| `Export + import + publish` | Do everything. Users see the new labels when it finishes. | `✓ Export  ✓ Translate  ✓ Import  ✓ Publish` + "You get: labels live for all users. Publishes ALL pending customizations in the environment" |

Mark `Export only` as (Recommended) when the environment is Production or the solution has not been translated in this session; otherwise mark none.

**The chosen run mode IS the approval** for exactly the steps it contains: do them without asking again, and never do a step it doesn't contain. The same holds when the mode is written in the message (`Run mode: ...`, or plainly "import and publish it"). The older `Auto-approve` line still works: `all` = Export + import + publish; `export, import` = Export + import; `export` = Export only. Say in one line which mode you took from it.

Choosing the solution (or naming it in the message) covers only the export download: every run mode needs it, and it changes nothing in the environment.

**Before starting, show one line:** `Environment: <env> → Solution: <solution> → Mode: <mode> → <language>, <scope>`. It is information, not a question.

**Offer the next step at the end.** After `Export only`, finish the report, then ask with one `AskUserQuestion`: "Import now?" (Import / Import + publish / Not now). After `Export + import`: "Publish now?" (Publish / Not now). Continue from the files already made; never export or translate again. If the user edited `review.csv`, run apply again with `-Translations review.csv` (no `-Groups`; it reads the `new` column) before importing.

**Words.** Merge, highest priority first: `My words` in the message → `Terms file` CSV (`English,Translation,Notes`; UTF-8) → `glossary.md` → your judgment. Accept `A = B`, `A -> B`, `A: B` or a pasted table. Whenever the user gives words, also correct labels that ALREADY have a translation containing those words (one extract run: `-Words <their English words> -PlusNew`), so the app ends up consistent. Scope `only my words` = `-Words` without `-PlusNew`; `only tables: X, Y` = `-Entity`.

**Check the words before starting** (no stop when they are clean). Problems to catch: the translation side contains a note or status text (e.g. "تم الترجمة" = "translated", "done", "OK", "?"), quotes, a trailing period, both languages mixed, or two different translations for the same English word. If any, list them in ONE `AskUserQuestion` with the cleaned value as the first option ("Use أمر عمل (Recommended)"), and continue with the answer. If a singular is given but labels use the plural (e.g. "Work Order" given, "Work Orders" labels exist), derive the plural yourself and mention it in the report.

Scope reference: only empty cells (default), everything (`-All`), **only specific words** (`-Words`), **only specific tables** (`-Entity`).
Source is always the environment's base language (`<base>`, usually 1033 English), target is the language chosen in step 3 (`<target>`).

**Glossary and language.** The word pairs in `glossary.md` are **Arabic**: use them only when the target is Arabic. For another language use `glossary.<target>.md` next to it if it exists (e.g. `glossary.1036.md`), otherwise your judgment with the standard Microsoft Dynamics 365 terms of that language. "Do not translate" and the acronym rule in `glossary.md` apply to every language. If the given words or terms file are clearly in a different language than the target, ask before using them.

Keep the user informed with one short line per stage, numbered by the steps in the chosen mode (e.g. for Export + import: `1/3 Exporting…`, `2/3 Translating 240 labels…`, `3/3 Importing…`), not questions.

The scripts' examples below use `<base>` and `<target>`; always replace them with the LCIDs from step 3.

## 1. Export in the built-in browser
Use the built-in browser (`mcp__Claude_Browser__*`; read the built-in-browser skill first). The user's Microsoft sign-in persists there; if a login.microsoftonline.com page appears, show the pane and ask the user to sign in, never type credentials.

1. `preview_start` url `https://make.powerapps.com`, and select the environment settled in step 0 via the top bar **Environment** picker. Check the picker shows that name before going on.
2. Only then go to **Solutions** (`/environments/<envId>/solutions`). Use `find` with the solution name to get its row.
3. Click the row's **⋮ (More actions)** button → hover **Translations** → **Export translations**. A confirm dialog may appear → **Export**.
4. Exporting downloads a file (`CrmTranslations_<Solution>_<version>.zip`, from their own environment): choosing the solution already covers this download, so **never ask the user about it**, and don't ask them to save or open it. It is the untranslated original, only a working input. Note the time just before clicking Export. Export of big solutions takes a minute; poll Downloads every ~10 s instead of waiting on the page.
5. Find the file: newest `CrmTranslations_*.zip` in `%USERPROFILE%\Downloads`:
   `Get-ChildItem $env:USERPROFILE\Downloads\CrmTranslations_*.zip | Sort LastWriteTime -Desc | Select -First 3`
   Take only a file for this solution written after the time you noted. **Move** it (`Move-Item`) into the working folder as `in.zip`, so nothing untranslated stays in Downloads. Never move or delete older `CrmTranslations_*` files; those are the user's. If it isn't there after about 2 minutes, ask the user for the path. A zip the user supplied themselves is **copied**, not moved.

(If the user already supplied a zip, skip to step 2.)

## 2. Extract what needs translating
```powershell
& "<skill>\scripts\extract.ps1" -ZipPath in.zip -Source <base> -Target <target> -OutFile pending.json   # add -All to re-translate everything
```
`pending.json` = one line per **different text**: `{ id, source, current, usedIn["<entity> / <column> x<count>", ...] }`. A text used by 40 labels is listed once. It also writes `pending.groups.json`, which tells apply.ps1 which labels share each text: pass that file on, never read or edit it. `current` is a list when the labels are translated in different ways today.

**Specific words only** (e.g. "change every label that says Case to طلب", or "translate just Work Order and Booking"):
```powershell
& "<skill>\scripts\extract.ps1" -ZipPath in.zip -Source <base> -Target <target> -Words 'Case','Work Order' -OutFile pending.json
```
Matches whole words, any case, inside longer labels too ("Case Priority Level"); includes labels that already have a translation, so they can be corrected. Rewrite each matched label so the dictated term is used and the rest reads naturally; show the user the list (source → old → new) in the report.
**New labels plus corrections:** add `-PlusNew` to `-Words`. **Leave labels alone:** `-ExcludeIds '<id>','<id>'` (table names the user skipped).
**Table names:** `tables.ps1` (step 4 of the guided start) uses the same ids, so chosen names go straight into `translations.json`.
**Specific tables only:** `-Entity 'Work Order','msdyn_workorder'` (value as it appears in the Entity name column; combine with `-Words` or `-All`).

## 3. Translate (Claude does this itself - no API key needed)
Read `glossary.md` (next to this file) and follow it strictly, for the target language only (see **Glossary and language** in step 0). Then go through `pending.json` in chunks of ~150 items and write **one** `translations.json` object `{ "<id>": "<translation>", ... }` (UTF-8). Each translation goes to every label with that text. Rules:
- **Same text, different meaning:** check `usedIn`. If one table needs another wording (e.g. "Open" as a status in one and a button in another), add an extra entry `"<id>@<entity>": "<translation>"`, entity as written in `usedIn`.
- Use `usedIn` to pick wording: the part before `/` is the table/component; the part after it, `displayname`/`name` → short UI label (title-like, no trailing period); `description` → full sentence; Display Strings → UI messages.
- Keep placeholders and tokens exactly: `{0}`, `{1}`, `%s`, `&amp;`, line breaks, leading/trailing spaces that matter.
- Don't translate: product/brand names, schema names (`new_xxx`, prefixes like `abc_`), GUIDs, codes, emails, URLs. Leave a label as-is if it is one of those.
- Keep labels about as short as the source. Dataverse refuses to import any text over 500 characters.
- If a source string is clearly a typo/test value (e.g. "asdf"), still translate sensibly or copy it, and list it in the report.
For very large files (>1,500 items), use subagents per chunk only if the user agrees; give each the glossary and rules above, then merge the JSON.

## 4. Check and apply
```powershell
& "<skill>\scripts\apply.ps1" -ZipPath in.zip -Translations translations.json -Groups pending.groups.json -Source <base> -Target <target> -OutZip CrmTranslations_<Solution>_<target>.zip
```
It writes four files; don't create any of them yourself:
- `check.json`: the automatic check. **ERROR** (empty translation, placeholder missing or changed, over 500 characters, unknown id) stops it and no zip is written: read `check.json`, fix `translations.json`, run again. Never import without a passed check. **Review** (same as the source, not in the target language, very long name, same text translated in different ways, texts not translated) doesn't stop it: fix what is really wrong, leave product names as they are, and put the rest in the report.
- the import zip
- `undo.zip`: the previous text of every label this run changes (not made when no label had a translation). See **Undo** below. Running apply again in the same folder replaces it, so **once a file was imported, never run apply in that folder again**: for more changes, start a new folder with a fresh export.
- `review.csv`: every label with source, old and new text, for a native-speaker check in Excel. Do NOT stop for review when the run mode includes import; just mention the file in the final report.

By default the import zip keeps **only the rows that change** (header rows stay). Dataverse leaves every row not in the file unchanged, and the small file imports in seconds instead of timing out. Use `-Full` only if the user explicitly wants the complete file (e.g. to keep as a backup).

## 5. Import and publish (changes the environment)
Only the steps in the chosen run mode: `Export only` skips this whole section, `Export + import` stops after step 4. Never ask a second time. Before clicking Import, check that the **Environment** picker still shows the chosen environment; if not, switch back first.
1. Solutions → row **⋮** → **Translations** → **Import translations**.
2. In the dialog, upload the output zip with `mcp__Claude_Browser__file_upload` on the file input (find it with `find` "file" / read_page), then click **Import**.
3. **Don't sit on the import page waiting** - that is what times out. After clicking Import, poll with short calls only (`computer` wait ≤10 s, then `find` "success" / "error" / "imported"), at most ~6 times. If the page is still busy or a tool call times out, **do not click Import again** (a second import queues behind the first). Instead check progress in a **new tab** (`tabs_create` + `navigate`) with this read-only URL, using the environment URL (make.powerapps.com → ⚙ → Session details → Instance url):
   `https://<org>.crm<N>.dynamics.com/api/data/v9.2/importjobs?$select=name,solutionname,progress,startedon,completedon&$orderby=createdon desc&$top=3`
   `progress` 100 with a `completedon` = done. Read it with `get_page_text`; re-check every ~30 s.
4. If the import keeps timing out even with the trimmed file, split `review.csv` into parts of ~500 rows (keep the header), run apply.ps1 once per part with `-Translations <part>.csv` and its own `-OutZip` and `-UndoZip`, and import the parts one after another (each only after the previous finished).
5. Publish: open the solution → **Publish all customizations**, or with Power Platform CLI if installed (no browser wait): `pac solution publish --environment <environment url> --async`. Publishing can take minutes on big environments; poll the same way, never re-click.
6. Tell the user how to verify: switch their personal language (Settings → Personalization → Languages → User Interface Language) to the target language and open the app.

## Undo
When the user asks to undo or restore a run: confirm once with `AskUserQuestion`, naming the environment, solution and number of labels (Undo + publish / Undo only / Cancel). Then import that run's `undo.zip` as in section 5, and publish if chosen. Tell the user two limits: labels that had no translation before keep the new one, and changes someone made to the same labels after the run are overwritten too.

## Report back
End with ONE short summary: a status line (Exported ✓ Translated N ✓ Imported ✓ Published ✓; write `Not run` for steps outside the run mode, e.g. `Import: not run (Export only)`), the environment and solution, a table of up to 15 sample labels (source → chosen language, your words marked ★), the table names set in this run (and how many skipped tables still have no name in that language), counts (translated / corrected with user words / skipped existing / left as-is and why), clickable paths to review.csv and the **translated** output zip (never present `in.zip`, the untranslated original, as a result), one line for `undo.zip` when an import ran ("To go back to the old texts, say: undo this translation"), anything left from the check worth a look, and, only if published, the 2-line how-to-check (⚙ → Personalization → Languages → <language> → Ctrl+F5). End with the next-step question from step 0 when the mode stopped early. Before that question, mention anything this file can't cover:
- Canvas apps (need a translation table + `Language()`), JS web resources (use RESX web resources), email templates, Power Automate texts, Copilot/Power Pages content, data records - offer to handle those separately.

## Troubleshooting
- "Sheet has no <target> column": language not enabled, or export made before enabling it → enable, re-export.
- Import error "file is not valid": make sure the zip was produced by apply.ps1 from an unmodified export of the same solution and that it contains `[Content_Types].xml` and `CrmTranslations.xml` at the root.
- Labels didn't change after import: publish all customizations, then hard-refresh the app (Ctrl+F5).
- Import "timed out" in the browser: the job usually keeps running on the server. Check the importjobs URL above before retrying; import a trimmed (default) file, or split it (step 5.4).

## Manual mode (no Code tab: claude.ai chat, mobile, no browser or PowerShell)
Do the translation, let the user do the Power Apps parts. Never refuse outright.
1. Tell the user in 3 short steps how to export: make.powerapps.com → Solutions → ⋮ → Translations → Export translations, then upload the zip (or `CrmTranslations.xml`).
2. Once uploaded: if you can run code, parse the SpreadsheetML the same way the scripts do (sheets "Localized Labels" and "Display Strings", header row with the LCID columns, cells may use `ss:Index`), ask which of those languages to translate into (base language from the Information sheet), fill the target column, and return a zip with only the changed rows (keep `[Content_Types].xml`). If you cannot run code, return a table `Entity | Column | <base language> | <target language>` the user can paste into the target column in Excel.
3. Apply the same words, glossary and checks as the automatic flow.
4. Finish with the import steps: Solutions → ⋮ → Translations → Import translations → Publish all customizations → set UI language to the target language, Ctrl+F5.
