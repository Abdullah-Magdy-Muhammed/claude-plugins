---
description: Translate a Dynamics 365 / Power Apps solution end to end (export → translate → import → publish) from one filled-in template
argument-hint: Solution, Environment, Language, Scope, My words, Terms file, Auto-approve
---

Run the **d365-translate** skill (load it with the Skill tool first) for this request. The user filled in the template below; treat it as the complete brief.

<request>
$ARGUMENTS
</request>

How to read it:
- `Solution`, `Environment`: as shown in make.powerapps.com. Empty → find the choices yourself (environment picker, Solutions list) and ask with ONE `AskUserQuestion` form (up to 4 options each, most recently modified first), never a free-text question.
- `Language`: name or LCID (Arabic = 1025). Empty → Arabic.
- `Scope`: `new labels only` (default) | `all labels` | `only my words` | `only tables: <names>`.
- `My words`: one `English = Translation` per line, translation only (a note like "تم الترجمة" after `=` is a mistake: check words as SKILL.md says) (also accept `English -> Translation`, `English: Translation`, or a pasted 2-column table). These override glossary.md. With scope `new labels only`, ALSO fix already-translated labels that contain one of these words, so the whole app is consistent.
- `Terms file`: path to a CSV (`English,Translation,Notes`) – merge it with `My words` (My words win on conflict).
- `Auto-approve`: the listed steps (`export`, `import`, `publish`, or `all`) are approved by the user here, in this message – do them without asking again. Steps not listed: ask once, with a single yes/no `AskUserQuestion`.

If `$ARGUMENTS` is empty, show the user this template to copy, fill and send back, and stop:

```
/d365-translate:translate
Solution: 
Environment: 
Language: Arabic
Scope: new labels only
My words:
- Case = طلب
Terms file: 
Auto-approve: all
```
