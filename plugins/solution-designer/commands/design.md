---
description: Create, extend or review a Dynamics 365 / Power Platform technical design. Send it empty for a guided start (files → scope → sections → field naming → channels), or with a filled-in template
argument-hint: (empty = guided) or Prototype, Existing design, BRD, Template, Mode, Modules, Sections, Field naming, Channels, Exclude
---

Run the **solution-designer** skill (load it with the Skill tool first) for this request. The user may have filled in the template below, partly or fully, or left it empty.

<request>
$ARGUMENTS
</request>

How to read it:
- `Prototype`, `Existing design`, `BRD`, `Template`: attached file names or paths. At least one of the first three is needed. All empty and nothing attached → ask for a file.
- `Mode`: `Create or extend` (default) | `Review only`.
- `Modules`: `all`, or a list of module names. Empty → ask.
- `Sections`: `all`, or any of `Data model`, `BPF and business rules`, `Plug-ins and SLA`, `Security matrix`. Empty → ask.
- `Field naming`: `display and schema names` | `display names only`. Empty → ask.
- `Channels`: any of `Model-driven app`, `Field Service mobile`, `Custom mobile app`, `Portal`. Empty → take them from the files, and ask only if the files don't say.
- `Exclude`: shared components to leave out. Empty → `Notifications`. `none` → include everything.

Never ask again about anything filled in. If `$ARGUMENTS` is empty, start the guided start in SKILL.md section 1; do not reply with a template.

Only if the user asks for the template, show this:

```
/solution-designer:design
Prototype: 
Existing design: 
BRD: 
Template: 
Mode: Create or extend
Modules: all
Sections: all
Field naming: display and schema names
Channels: Model-driven app, Portal
Exclude: Notifications
```
