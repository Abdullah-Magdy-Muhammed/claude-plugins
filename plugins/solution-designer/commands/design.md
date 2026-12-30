---
description: Create, extend or review a Dynamics 365 / Power Platform technical design. Send it empty for a friendly 5-step guided start (files → goal → modules → content → channels), or with a filled-in template
argument-hint: (empty = guided) or Prototype, Existing design, BRD, Template, Mode, Modules, Sections, Field naming, Channels, Exclude
---

Run the **solution-designer** skill (load it with the Skill tool first) for this request. The user may have filled in the template below, partly or fully, or left it empty.

<request>
$ARGUMENTS
</request>

How to read it:
- `Prototype`, `Existing design`, `BRD`, `Template`: attached file names or paths. At least one of the first three is needed. Empty and nothing attached → step 1 of 5.
- `Mode`: `Create or extend` | `Review only`. Empty → step 2 of 5, unless the message or the files make it clear.
- `Modules`: `all`, or a list of module names. Empty → step 3 of 5, with the module names found in the files.
- `Sections`: `all`, or any of `Data model`, `BPF and business rules`, `Plug-ins and SLA`, `Security matrix`. Empty → step 4 of 5.
- `Field naming`: `display and schema names` | `display names only`. Empty → step 4 of 5, same form.
- `Channels`: any of `Model-driven app`, `Field Service mobile`, `Custom mobile app`, `Portal`. Empty → take them from the files; step 5 of 5 only if the files don't say.
- `Exclude`: shared components to leave out. Empty → `Notifications`. `none` → include everything.

Never ask again about anything filled in. Ask everything else with the guided start in SKILL.md section 1, one clickable step at a time. If `$ARGUMENTS` is empty, begin it right away; do not reply with a template.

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
