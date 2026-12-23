---
description: Translate a Dynamics 365 / Power Apps solution. Send it empty for a 5-step guided start (environment → solution → language → table names → run mode), or with a filled-in template
argument-hint: (empty = guided) or Environment, Solution, Language, Table names, Run mode, Scope, My words, Terms file
---

Run the **solution-localizer** skill (load it with the Skill tool first) for this request. The user may have filled in the template below, partly or fully, or left it empty.

<request>
$ARGUMENTS
</request>

How to read it:
- Order is always `Environment` → `Solution` → `Language` → `Table names` → `Run mode`, whatever order the user wrote them in. Anything missing: ask with the guided start in SKILL.md section 0, one clickable step at a time, never a free-text question.
- `Environment`: name, URL or ID. Empty → always ask (step 1 of 5); never assume the one currently open.
- `Solution`: as shown in that environment's Solutions list. Empty → ask (step 2 of 5) with solutions from the chosen environment.
- `Table names`: one `English = singular / plural` per line, or `skip`. Empty → go through every table in the solution (step 4 of 5), each with a Skip option.
- `Run mode`: `Export only` | `Export + import` | `Export + import + publish`. This is the user's approval for exactly those steps; do them without asking again. Empty → ask (step 5 of 5).
- `Language`: name or LCID of a language installed in that environment (Arabic = 1025). Empty → ask (step 3 of 5) with the installed languages read from the export; never assume Arabic.
- `Scope`: `new labels only` (default) | `all labels` | `only my words` | `only tables: <names>`.
- `My words`: one `English = Translation` per line, translation only (a note like "تم الترجمة" after `=` is a mistake: check words as SKILL.md says) (also accept `English -> Translation`, `English: Translation`, or a pasted 2-column table). These override glossary.md. With scope `new labels only`, ALSO fix already-translated labels that contain one of these words, so the whole app is consistent.
- `Terms file`: path to a CSV (`English,Translation,Notes`) – merge it with `My words` (My words win on conflict).
- `Auto-approve` (older templates): `all` = Export + import + publish, `export, import` = Export + import, `export` = Export only.

If `$ARGUMENTS` is empty, start the guided start right away at step 1 (environment). Do not reply with a template.

Only if the user asks for the template, show this:

```
/solution-localizer:translate
Environment: 
Solution: 
Language: Arabic
Table names:
- Work Order = أمر عمل / أوامر العمل
Run mode: Export only
Scope: new labels only
My words:
- Case = طلب
Terms file: 
```
