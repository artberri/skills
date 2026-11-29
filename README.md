# Made-to-Measure Skills

Agent skills for Claude Code, Codex and GitHub Copilot CLI that fit the project they run in, and get refitted with every lesson a session teaches.

These are the skills I use often enough to want in every project: to plan a change, build it in small steps, get it reviewed by someone who didn't write it, ship it, and make sure the next session doesn't repeat this one's mistakes.

Process frameworks like [GSD](https://github.com/gsd-build/get-shit-done), [BMAD](https://github.com/bmad-code-org/BMAD-METHOD) and [Spec-Kit](https://github.com/github/spec-kit) give the agent a whole method: a sequence of phases, documents in their format, sometimes a cast of personas. That's a real help when you want a method handed to you, or a team to share one, and they do more than these skills before any code exists: BMAD and GSD take you from a rough idea to requirements and a roadmap, and Spec-Kit keeps a spec that outlives the change. All three let you skip steps or take a shorter path, but each step reads the documents the one before it wrote, in the method's own format. When a step doesn't fit how your project works, you change your project or work around the method.

These skills go the other way. Each one does one job, works on its own, and stops at the decisions that are yours to make. They have opinions too (vertical slices, outside-in TDD, one topic per commit, a second reviewer who didn't write the code), but each opinion lives in one skill you can skip, edit or replace. The price is that you put the flow together yourself, though [how they fit together](#how-they-fit-together) suggests one.

Most of them deal with what happens after the code is written, where those frameworks have the least to say: a review by something that didn't write it, the pull request and its comments, shipping, and making sure the next session doesn't repeat this one's mistakes. They don't need a plan from `create-plan`, so they also work after one of the frameworks: plan with Spec-Kit or GSD, then review, ship and learn with these.

They come in two kinds:

- **Portable** skills work as they are, in any project, because everything they depend on can be found out at run time. You install them once.
- **Templates** depend on how a project works: its test command, where it keeps plans, whether it ships through pull requests or straight to `main`. You install one into a project, it gets filled in from what the project already has, and from then on the project owns it.

## Installation

The plugin ships the portable skills and the agents they use, and installs update when its version changes. Templates aren't part of it: you install each one into a project (step 3). Pick one route per agent, because the plugin and skills.sh in the same agent give you every skill twice.

### 1. Get the skills

<details>
<summary><strong>Claude Code</strong></summary>

```sh
claude plugin marketplace add artberri/claude-plugins
claude plugin install artberri-skills@artberri
```

The [artberri marketplace](https://github.com/artberri/claude-plugins) also lists my other Claude Code plugins. Update with `claude plugin update artberri-skills@artberri`.

</details>

<details>
<summary><strong>Codex</strong></summary>

```sh
codex plugin marketplace add artberri/skills
codex plugin add artberri-skills@artberri-skills
```

To update, run `codex plugin add artberri-skills@artberri-skills` again. (`codex plugin marketplace upgrade` only refreshes the marketplace, not the plugin.)

</details>

<details>
<summary><strong>GitHub Copilot CLI</strong></summary>

```sh
copilot plugin marketplace add artberri/skills
copilot plugin install artberri-skills@artberri-skills
```

Update with `copilot plugin update artberri-skills@artberri-skills`.

</details>

<details>
<summary><strong>Other agents</strong> (Gemini CLI, Cursor, OpenCode...)</summary>

[skills.sh](https://www.skills.sh/) copies the portable skills into a project, or with `-g` into your home folder:

```sh
npx skills add artberri/skills
```

Update with `npx skills update`, and run `add` again to get skills added since. This route installs skills only, with no agents or hooks, so `ocr-review` (which needs its reviewer agent) won't run.

</details>

Plugin skills keep their short names (`/commit`) unless another plugin uses the same one; then use `/artberri-skills:commit`. Agents always carry the prefix: `artberri-skills:ocr-reviewer`.

The plugin also registers optional hooks, all off until you turn them on with an environment variable. One is [git-guardrails](./hooks/git-guardrails/README.md), which blocks the git commands the skills forbid: staging everything, force-pushing, and skipping signing or hooks. [What works where](#what-works-where) says which agents run them.

### 2. Prepare the project for reviews

Two portable skills write the review docs and config that the reviewers and `deliver` read. Both are optional and safe to run again, but run them before adapting the templates:

- [`/setup-review-docs`](./skills/portable/setup-review-docs/SKILL.md) writes the project's known non-issues, pre-PR checklist and footguns, from its merged reviews and conventions.
- [`/setup-ocr`](./skills/portable/setup-ocr/SKILL.md) configures the repo for `ocr-review`, and creates the review docs with `setup-review-docs` when there are none.

The order matters for `deliver`: `adapt-skill` keeps its pre-PR self-review only if the project already has a checklist. If you add one later, run `/adapt-skill deliver` again to pick it up.

### 3. Adapt a template in a project

From inside the project, with the plugin or the `adapt-skill` skill installed, run [`/adapt-skill <skill>`](./skills/portable/adapt-skill/SKILL.md). It installs the template into the folder where the project keeps its skills (`.claude/skills/`, `.agents/skills/`, `.github/skills/` or `.gemini/skills/`), and, for Claude Code, any template agents it uses into `.claude/agents/`. It fills in every `CUSTOMIZE` marker from what it finds in the project and asks you about anything it can't work out. Run it again later to refresh the skill when the project's conventions or scripts change, or the template improves: it keeps your own edits.

Without an agent that can run `adapt-skill`, copy the template with the script and adapt it by hand:

```sh
scripts/add-template.sh <skill> path/to/project
```

It picks the skills folder the way `adapt-skill` does: the one the project already keeps skills in, otherwise `.agents/skills/` for a project with an `AGENTS.md` and no `CLAUDE.md`, otherwise `.claude/skills/`. Choose another with `--dir`, for example `--dir .github/skills` for Copilot. Template agents are copied only into a Claude Code project's `.claude/agents/`.

## Why these skills exist

Most of these skills are here because an agent kept failing in the same way.

### The skill doesn't know your project

A generic skill has to guess what varies between projects. It runs `npm test` in a project that uses `make check`, or asks you for the command every time.

**The fix** is a template with a `CUSTOMIZE` marker on every project-specific part. [`/adapt-skill <skill>`](./skills/portable/adapt-skill/SKILL.md) installs it into the project and fills in each marker from the code, config and conventions it finds, asking you only about what it can't work out. Run it again when the project or the template changes: it refreshes the skill and keeps your edits.

### The agent reviews its own work

The session that wrote the code has a mental model that justifies every line. Ask it to review and it finds what it expected to find.

**The fix** is a reviewer that starts with a fresh context and knows only what the change should do:

- [`adversarial-review`](./skills/portable/adversarial-review/SKILL.md) reviews local changes before they ship, with one reviewer or a council of them, each focused on one area. Findings are ranked by how many reviewers found them independently.
- [`ocr-review`](./skills/portable/ocr-review/SKILL.md) reviews a pull request (or unpushed commits) with [Open Code Review](https://github.com/alibaba/open-code-review) in a fresh subagent, on your Claude Code or Copilot subscription, and posts the findings as a GitHub review.
- [`address-pr-comments`](./skills/portable/address-pr-comments/SKILL.md) works through the review comments one at a time, agreeing or disagreeing with a reason, instead of applying all of them.
- [`setup-review-docs`](./skills/portable/setup-review-docs/SKILL.md) writes down the patterns that look like defects but are deliberate, and the defects the project keeps getting, so reviewers stop flagging the first and start catching the second.

### The same mistake, next session

You correct the agent, it does better, and tomorrow's session makes the same mistake. An agent's personal memory keeps the lesson where only that agent, on that machine, will find it.

**The fix** is to write it into the project, where every agent and teammate reads it:

- [`capture-learnings`](./skills/portable/capture-learnings/SKILL.md) pulls the corrections, gotchas and patterns out of a conversation, checks them against what's already documented and what the code does, and writes the ones you approve into `AGENTS.md`, a skill's references or the review docs. When a machine can catch the mistake, it proposes a check first: a rule in the project's linter, a test or a hook, whose failure message says what to do instead. It also corrects the docs the conversation proved wrong.
- [`retro`](./skills/portable/retro/SKILL.md) reads the last day or week of Claude Code, Codex and Copilot CLI sessions and proposes three to five concrete changes: a new skill, a rule, a check, a workflow change.

### Too much change to review

An agent can write a thousand lines before you've read ten, and a change too big to review gets approved unread.

**The fix** is small steps, with a stop between them:

- [`create-plan`](./skills/templates/create-plan/SKILL.md) splits the work into vertical-slice phases, each shippable and small enough to review in one sitting. Nothing is written until you agree on the breakdown.
- [`execute-plan`](./skills/templates/execute-plan/SKILL.md) carries out one phase per run, with outside-in TDD and small commits, then stops and asks before the next.
- [`commit`](./skills/portable/commit/SKILL.md) makes one commit per topic, with a message that says why, and splits a file across commits when it mixes two. It never turns signing or hooks off to get a commit through.

### Two jobs in one folder

You ask for a quick fix while a feature sits half-done in the working tree, or while another session runs the dev server. The fix gets mixed into the feature, the port is taken, and the new copy of the project won't start without the env files and dependencies the first one has.

**The fix** is a worktree that is ready to run:

- [`worktree`](./skills/portable/worktree/SKILL.md) creates one from the base you mean (the remote's default branch, your local commits, a branch or a pull request), copies the local files, installs the dependencies and starts the app on free ports beside the main checkout. It suggests one when new work would collide with the current checkout, and asks before deleting a branch that holds unpushed work.
- [`setup-worktree`](./skills/portable/setup-worktree/SKILL.md) studies the project once, whatever its language, and writes what every worktree needs: `.worktreeinclude`, a setup script that installs as CI does, and a table of each server's ports and how to move them.

### Rules in prose get broken

"Never force-push" in `AGENTS.md` holds until the model slips.

**The fix** is the optional [git-guardrails](./hooks/git-guardrails/README.md) hook, which turns the git rules the skills state into hard denials: staging everything, force-pushing, skipping signing or hooks. `capture-learnings` and `retro` do the same for your project's rules: one that was written down and broken anyway becomes a lint rule, test or hook. And the skills that act on their own, like [`deliver`](./skills/templates/deliver/SKILL.md), stop for the calls that are yours: a secret in the diff, a rebase conflict, a review finding that needs a product decision.

### Tested like code

A skill is a prompt, and prompts regress quietly. Evals run a skill in a throwaway repository, with a `gh` stub that never reaches GitHub, and grade it on the commits, branches and pull requests it leaves behind, not only on what it says. Trigger tests check that a description picks its skill over the siblings that compete for the same request. So far `commit`, `deliver`, `create-plan`, `adversarial-review`, `adapt-skill`, `teach-me-why`, `capture-learnings`, `worktree` and `setup-worktree` have evals; the rest are still to come. CI validates every skill, agent and script, and behaviour in Codex and Copilot is tried in those agents, not assumed (see [what works where](#what-works-where)).

## Where this fits: harness engineering

The work these skills do has a name that caught on in 2026: harness engineering. [Mitchell Hashimoto](https://mitchellh.com/writing/my-ai-adoption-journey) describes it as engineering a fix whenever an agent makes a mistake, so that it never makes that mistake again. [Birgitta Böckeler](https://martinfowler.com/articles/exploring-gen-ai/harness-engineering.html) splits a harness into guides, which steer the agent before it acts, and sensors, which catch what it got wrong afterwards. [OpenAI's Codex team](https://openai.com/index/harness-engineering/) wrote up building a whole product that way.

In those terms:

- **Guides:** the skills themselves, and the docs they keep up to date: `AGENTS.md`, the review docs and the glossary.
- **Sensors:** the fresh-context reviewers in `adversarial-review` and `ocr-review`, and the git-guardrails hook. The reviewers are models, so they're slower, costlier and less predictable than a test; the hook is the only deterministic check the plugin ships.
- **The loop that improves the harness:** `capture-learnings`, `retro` and `setup-review-docs`, which turn what went wrong into a guide, and, when a machine can catch it, into a sensor in the project's own linter, tests or hooks.
- **Templates** have the problem Böckeler raises for harness templates: project copies fall behind as the template improves. `adapt-skill` refreshes a copy and keeps the project's edits.

What the skills don't give you are the sensors that matter most: your project's tests, types and linters. `capture-learnings` and `retro` add rules to them, `execute-plan` runs the tests at every step and `deliver` runs the checks the project picks before each push, but none of them can make up for checks the project doesn't have.

## How they fit together

A feature, start to finish. Each step works without the others, so use the ones you need:

1. [`research`](./skills/portable/research/SKILL.md) whether a library or approach is worth adopting, from its docs, GitHub issues, your codebase and the web.
2. [`write-acceptance-criteria`](./skills/templates/write-acceptance-criteria/SKILL.md) from the tickets, specs, designs and code, flagging the conflicts between them.
3. [`create-plan`](./skills/templates/create-plan/SKILL.md), then [`execute-plan`](./skills/templates/execute-plan/SKILL.md) phase by phase.
4. [`adversarial-review`](./skills/portable/adversarial-review/SKILL.md) before it leaves your machine.
5. [`deliver`](./skills/templates/deliver/SKILL.md): commit, rebase, run the checks, push, open the pull request and run the first [`ocr-review`](./skills/portable/ocr-review/SKILL.md) round.
6. [`address-pr-comments`](./skills/portable/address-pr-comments/SKILL.md) until the review is done.
7. [`capture-learnings`](./skills/portable/capture-learnings/SKILL.md) at the end, and [`retro`](./skills/portable/retro/SKILL.md) once a week.

## Skills

Templates are marked _template_.

**Plan**

- **[research](./skills/portable/research/SKILL.md)**: feasibility, integration cost and risks of adopting a library, tool or architectural change, as a structured report.
- **[write-acceptance-criteria](./skills/templates/write-acceptance-criteria/SKILL.md)** _template_: acceptance criteria cross-referenced from tickets, specs, designs and code, written back to the tickets.
- **[create-plan](./skills/templates/create-plan/SKILL.md)** _template_: a plan of vertical-slice phases, its domain terms settled with the project's glossary, revised with finished phases locked and audited against the code.

**Build and ship**

- **[execute-plan](./skills/templates/execute-plan/SKILL.md)** _template_: one phase at a time, with outside-in TDD and small commits.
- **[commit](./skills/portable/commit/SKILL.md)**: small, focused, signed commits in the repo's style. Never pushes.
- **[deliver](./skills/templates/deliver/SKILL.md)** _template_: from a dirty working tree to a pull request with its first review round, or to a reviewed push to `main`, in one move.

**Work in parallel**

- **[worktree](./skills/portable/worktree/SKILL.md)**: a worktree that is ready to run beside the main checkout, suggested when new work would collide with the current one, and cleaned up afterwards.
- **[setup-worktree](./skills/portable/setup-worktree/SKILL.md)**: the setup script, `.worktreeinclude` and port table a project's worktrees need.

**Review**

- **[adversarial-review](./skills/portable/adversarial-review/SKILL.md)**: fresh-context reviewers for local changes, alone or as a council.
- **[ocr-review](./skills/portable/ocr-review/SKILL.md)**: Open Code Review of a pull request or of unpushed commits, posted as a GitHub review or kept locally.
- **[address-pr-comments](./skills/portable/address-pr-comments/SKILL.md)**: evaluate, fix, reply to and resolve every open review thread.
- **[setup-review-docs](./skills/portable/setup-review-docs/SKILL.md)**: the project's known non-issues, pre-PR checklist and footguns, from its merged reviews.
- **[setup-ocr](./skills/portable/setup-ocr/SKILL.md)**: configure a repo for `ocr-review`.

**Learn**

- **[capture-learnings](./skills/portable/capture-learnings/SKILL.md)**: turn a conversation's corrections into project docs and checks.
- **[retro](./skills/portable/retro/SKILL.md)**: a retrospective over a day or week of agent sessions.
- **[teach-me-why](./skills/portable/teach-me-why/SKILL.md)**: a short HTML lesson on why the agent made one of this session's decisions.

**Templates**

- **[adapt-skill](./skills/portable/adapt-skill/SKILL.md)**: install a template into a project, or refresh it, filling in its markers from the project.

Some skills hand work to **agents** (subagents with their own prompt, tools and model). They're split into the same [portable](./agents/portable/README.md) and [template](./agents/templates/README.md) kinds, and adding a template brings in its template agents too. [Drafts](./skills/drafts/README.md) are skills in progress and are never installed.

### What works where

All three plugin installs load every portable skill. A few depend on the agent:

- `ocr-review` runs in Claude Code and Copilot CLI, which load its reviewer agent; Codex can't start named agents.
- `retro` reads Claude Code, Codex and Copilot CLI sessions.
- `worktree` moves the session into the worktree with Claude Code's `EnterWorktree`; in Codex and Copilot CLI it runs its commands there and tells you the folder.
- `setup-ocr`, `setup-review-docs`, `setup-worktree` and `teach-me-why` only run when you ask for them in Claude Code and Codex. Copilot CLI has no way to keep its model from starting a skill on its own.
- The optional hooks run in Claude Code and Copilot CLI, which both read them from the plugin. Codex doesn't run a plugin's hooks (tested with Codex 0.166.0).

## Contributing

[CONTRIBUTING.md](./CONTRIBUTING.md) covers setting up, trying a change in each agent, and sending it. Please follow the [code of conduct](./CODE_OF_CONDUCT.md).

## Credits

The layout and conventions, and this README's problem-first structure, draw on [mattpocock/skills](https://github.com/mattpocock/skills), and `teach-me-why`'s lessons on its `teach` skill. The description checklist in `AGENTS.md` comes from [eferro/skill-factory](https://github.com/eferro/skill-factory), and two checks in `capture-learnings`, testing a convention against the code and correcting docs proved wrong, from Emilio Carrión's [`compound`](https://gist.github.com/EmilioCarrion/efdfa5487963651bf65fc491f30fbeb4) skill, which I found through it.

## License

[MIT](./LICENSE)
