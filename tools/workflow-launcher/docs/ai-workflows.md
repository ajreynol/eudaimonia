# What we are learning, and what of it is teachable

This is the register of **claims about our own practice**: things the Eunoia
ecosystem appears to be doing that are not obvious, are not widely done, and
might be worth somebody else copying — and, in the same list and on the same
footing, the things that are wrong with it.

It is not a report card. The ecosystem's report card is kanon's, kept in
`tools/stathmos/`, and it is where a reader's judgement of whether the work is
good is written down — paragraphs somebody can disagree with, produced by a
reader rather than by a job, because the shared vision says adherence to it may
never be tracked mechanically and nobody has the authority to settle it. This
asks a different question: **what, if anything, have we found out that
generalises?**

Two disciplines, because the failure mode of a document like this written by an
agent is a list of flattering observations:

- **Every claim carries what would falsify it.** A claim with no falsifier is a
  slogan and is marked as one.
- **The criticisms are in the same list as the discoveries**, not in a section
  at the end where they can be skipped. Several of the entries below are about
  this repository and its parent.

Measured across six checkouts on 2026-09-01: anoieu `f1eac5b`, logos `6cb59db5`,
eudaimonia `a93fbec`, dokimasia `355edf2`, koine `dfb0dd0`, ethos `7f4482b7`.
Everything below is a grep or a read over those trees.

---

## The central claim, and the correction it needs

**The claim.** The lever is infrastructure that makes it cheap to say *fill this
repository with a vision and the tooling that will let an agent maintain it with
the rigor I use elsewhere*. Rigor, on this claim, is portable, and porting it is
the thing that scales.

**The half that holds.** Rigor is portable, and the mechanism is a program
rather than a document. `policy_check.py --root <path>` runs against a
repository that is not its own and decides a set of layout claims without an
opinion; a workflow installs it pinned to a commit; six repositories have
converged on one layout and one front-page shape. The interface is tested at
home rather than trusted. That is a working demonstration that a standard can be
handed to another project as an executable rather than as a page somebody has to
read and agree with.

**The half that does not.** Rigor makes an agent-maintained repository
*legible and auditable*. It does not make it *productive*, and the evidence that
these come apart is in the tree.

> **koine** is a declared member of the ecosystem. It has four commits, four
> files, and no line of anything but Markdown and one CI workflow. Its README is
> 7.4 KB and is genuinely good: it states what the tool is for, names its two
> customers by name, refuses to invent features neither has asked for, and draws
> the boundary that makes it cheap to depend on. The tool does not exist.

**Re-read 2026-09-20, and the exhibit has moved.** koine now has 58 commits and
a command surface — `eo_cmd/` with a dozen commands, `bug_db_manager/`,
`scripts/install_eo` — so *the tool does not exist* is a true record of
2026-09-01 and a false description of that repository today. What the exhibit
established is unchanged and is about the **interval**: rigorous and
well-governed came first and by some weeks, which is the bias this section
names. What it can no longer be used for is the stronger claim that the
accountability half arrives *instead of* the other one. The block above stays as
written, because a claim quietly edited once the world moved under it was never
checkable in the first place.

Nothing went wrong there. The infrastructure worked exactly as designed and
produced, quickly, a rigorous and well-governed account of software nobody had
written. That is the shape of the risk: **agents are excellent at the
accountability half and ordinary at the other half, so infrastructure that
lowers the cost of the accountability half biases the whole system toward
well-governed emptiness.** The bias is not hypothetical and it is not confined
to koine — anoieu's own grading of itself says a stretch of work producing
thousands of lines of governance changed nothing about what its analyzer finds.

**So the defensible form of the claim is narrower**: the infrastructure makes it
cheap to bring a new repository up to a standard of *accountability*, and says
nothing about whether it has anything to be accountable for. That is still a
strong claim and still worth teaching. It is a different claim from the one that
sounds like it.

*Falsified by:* a repository launched this way that ships something a person
outside the ecosystem uses, within a month, without the launch machinery having
been edited for it. Nothing has done this yet. Until one does, the lever is
demonstrated for governance and undemonstrated for product.

---

## What looks novel

### N1 — A self-improving loop that publishes its own regression

The most developed thing in the ecosystem and the least like anything else in
it. The outbound prompt that an agent runs *inside the project a finding is
about* ends by asking for feedback on the reporting process itself: where the
time went, what a row should have carried, what was unclear or untrue, and what
is worth looking for that the analyzer does not do. That feedback comes back in
a designated field, is processed by a second workflow at home, and lands in a
postmortem log with one entry per round.

The feedback request is not the novel part; asking for feedback is cheap and
common. Three things around it are:

**The loop's own cost is measured, and the measurement says it is losing.** A
standing rule holds that every round leaves the prompts clearer and *shorter*. A
table in the postmortem records prompt length by round: 60 → 54 → 56 → 59 for
the outbound prompt, 39 → 63 → 63 → 67 for the follow-up. Three rounds, three
increases, and the log says so in those words, names which addition paid for
itself and which did not, and carries a named removal candidate that is
"two rounds overdue."

A self-improving process is a common claim. **A self-improving process that
keeps a metric on itself, reports the metric going the wrong way, and does not
quietly retire the metric is rare**, and it is the part to teach.

**Every rule in the loop names the incident that produced it**, on the grounds
that a rule with no incident behind it is a preference. The table of standing
rules has a *from* column. Several entries read "standing" — those are the
preferences, and they are visibly marked as such rather than dressed as
findings.

**A person approves every prompt change**, because a template that rewrites
itself from its own experience drifts with nobody agreeing to the direction.
This is the correct answer to the obvious failure of a process-feedback loop and
it is stated as a rule with its reason attached.

*Falsified by:* the prompt-size table being deleted, or the rule being weakened
to match the numbers rather than the numbers being brought to the rule.

### N2 — The loop has one participant, and calling it mutual overstates it

Filed here rather than under what is wrong, because the correction is more
interesting than the defect.

Feedback runs one way. The far-end agent tells us how to report better; nothing
tells the far end how to respond better. The clearest case is the round where
nineteen rows came back with ten declined and none of the declines pushed back
on — a process defect that arguably sat at the far end, and the fix was *we ask
for confirmation*. Every process improvement to date has been absorbed by the
side that raised the finding.

That is probably correct behaviour: you have no standing over somebody else's
process, and claiming some would be the fastest way to lose a correspondent. But
it means the accurate description is **an agent-run tool that improves its own
outbound process from the replies it receives** — which is true, narrower, and
still unusual — rather than agents critiquing each other's processes, which is
not what exists.

*Falsified by:* one instance of the far end changing how it works because of
something we sent, that we did not have to fix on our side instead.

### N3 — Publishing the coverage gap on every run

The policy checker prints, on every invocation, every rule it **cannot** decide,
with the honest reason: *intent; no artifact records who asked*; *a claim about
tone, not about the tree*; *absence of an action cannot be observed here*.
Twelve such entries today against nineteen checks.

Nearly every quality gate silently implies that its coverage is its scope, and a
green tick is read as *checked* by exactly the readers least able to know
better. Publishing the uncheckable list on every run costs one array and
inverts that. It is the cheapest idea in the system and the most portable — it
needs no policy, no ecosystem and no agent to be worth copying.

*Falsified by:* nothing; this one is a mechanism rather than a claim. The
question is whether anybody reads it, and nobody has measured that.

### N4 — Refusing to automate the judgement half, and drawing the line mechanically

The governing split is that a program checks policy and never checks vision,
because a checker returning a verdict on *is this tool fruitful* would
manufacture an authority that does not exist. What makes this more than a
sentiment is the test that comes with it: *can a program decide it from the tree
without an opinion?* If yes it is policy, move it and check it; if no it must
never acquire a checker. The asymmetry is stated to run both ways — a judgement
somebody works out how to check mechanically was probably policy all along.

The transferable part is that the boundary is **decidable and movable**, rather
than a standing claim about what machines may judge.

*Falsified by:* a check appearing that decides a vision question, or a policy
rule sitting undecidable for several rounds with nobody moving it.

### N5 — Speculative work is quarantined by construction, and may not borrow credibility

Work about a tool that does not exist goes in a subdirectory of the parent,
where it reads whatever it likes, writes only inside itself, imports nothing and
is imported by nothing, and **is not advertised** — no row on the front page, no
line in the documentation index. The stated reason is not secrecy. It is a
refusal to borrow the host tool's credibility for work that has not earned any
of its own, because a speculative account carrying an established tool's name is
read as that tool's position and withdrawing the impression later costs more
than the work is worth.

The deletion test is what makes it real: if removing the directory changes what
the tool does or what CI says, it was never an island.

The reason this matters more in an agent-run ecosystem than elsewhere is a rate
argument. Speculative work is what agents produce most readily and most
plausibly, and the binding constraint on it is a person's ability to triage. A
convention that keeps it *visible, committed, and structurally unable to be
mistaken for the product* is a triage mechanism, not a filing rule.

*Falsified by:* a child project's conclusions being cited as the parent's
position by somebody outside, despite the quarantine.

### N6 — A named exception beats an unnamed one

When a child project becomes genuinely useful it starts breaking the island
rules, because being useful means being depended on. The system's answer is not
to forbid that and not to ignore it: the project stays where it is and its
README must state what it delivered, **which of the rules have stopped being
true of it**, and that the promotion decision is open and with whom. The checker
enforces the shape — an island break with no declared exception is a failure; an
island break with one is printed and passed.

*A named exception is a decision somebody made and can defend; an unnamed one is
drift.* That sentence generalises well past this ecosystem and past AI, and it
is the best governance idea in the system.

*Falsified by:* an exception block that has sat unchanged while the project's
couplings kept growing — the mechanism converting into a permanent waiver.

### N7 — The safety argument is about composition, not capability

The best-reasoned paragraph in the ecosystem, and the one most worth taking
outside it. On why creating a repository must have a person in it: the workflow
can notice a gap, argue that a tool should exist, audit that argument against a
standard it also maintains, take a name from a register it also maintains, and
write the new tool's README. **Every one of those steps is defensible. The
composition is not** — if it could also create the repository, the whole path
from an idea to a public artifact under somebody's account would run with no
person in it anywhere.

Almost all discussion of agent autonomy is about individual capabilities. This
locates the risk in the *closure* of a capability set, and then places the break
at the step that is irreversible and outward-facing rather than at the step that
is most alarming. That is a better analysis than the subject usually gets, and
it is why this project refuses to create a repository.

*Falsified by:* the break being routed around in practice — a launch that ends
with a person mechanically approving something they did not read, which is the
same composition with a rubber stamp in it.

### N8 — Two registers of address, chosen by a declared fact

Every front page must end with a note saying how the repository's development is
currently run, and **that note decides how the ecosystem addresses it.** A
project run by people gets an observation and no imperative, because a person
made choices for reasons that need not be visible in the tree. A project run by
agents gets an instruction and no apology, because there is nobody to offend, no
accumulated judgement to defer to, and hedging is expensive at the rate an agent
produces work.

Deliberate etiquette design for a mixed human-and-agent ecosystem, keyed on a
fact the addressee declares rather than on a guess. I have not seen this
anywhere else.

*Falsified by:* the register being chosen by impression rather than by the
declared note — which the policy anticipates and forbids, so the falsifier is
that the forbidding stopped working.

### N9 — The prompt is a document; drift from its executable copy fails the build

A workflow is written out in prose in a document, the scripts hold copies so
nobody has to paste one, and a test asserts the copies still say what the
document says — comparing whole bodies rather than anchoring part way down,
because a stale paragraph once survived a rewrite of the text above it. A copy
that has drifted is worse than no copy, since the drift is invisible from the
side that matters: somebody in another repository reading a prompt they were
sent.

The stronger form is to have one copy — a script that reads its prompt from a
file cannot drift from it — which is what this project does and which is free.
Both repositories that hold the weaker form hold it for a real reason: their
scripts are single self-contained files that can be handed to somebody and run
in a checkout that has none of the rest.

*Falsified by:* the test being narrowed to a substring match, which is how this
class of check usually dies.

---

### N10 — The same middle category, invented three times, with three names

The governing split is *a program decides it* against *nobody can*. Underneath
it, three trees independently arrived at a third class and none cites the
others: the compiler tree grades its passes *provable / checkable per run /
needs a semantics*; the solver-side analyzer ends a five-rung ladder at *only
observable on an input*; this repository grades generated files *GENERATED /
PROVEN / FINISHED / OPEN* and profile answers *derived / declared*. All three
mean the same thing — a claim that is neither proved nor unsettleable, and is
re-established on every run.

Convergence from three directions, for three different subjects, is the evidence
that the category is real rather than a convenience. The transferable part is
that the two-valued split most projects use — checked or not — has no room for
the class that most of a real system actually falls into.

*Falsified by:* a fourth tree drawing the line two-valued and not needing the
middle, or any of the three collapsing theirs back into two.

### N11 — A check ships with the thing that makes it fail

Four trees, four independent discoveries, one shape: a profile check that
"could only ever answer `yes`" and was retracted; a trusted-base measure that
"returns the same answer for every seed measures nothing", demoted and made to
warn; a modularity harness given a canary — *a declaration that must be
rejected* — so it cannot degrade into a no-op; and a partition held by
arithmetic rather than discipline, exiting non-zero when its columns stop
summing.

**The failure mode of a check is not being wrong, it is being vacuous, and
vacuity is silent.** A green tick from a check that cannot fail is worse than no
check, because it reads as coverage. The practice that follows is cheap and
mechanical: every check ships with a canary, an injected error, a reconciliation
sum, or a discrimination test — in the same commit.

*Falsified by:* a vacuous check surviving in a tree that adopted this, or the
canaries turning out to cost more than the defects they catch. **Wrong with it
today:** only two of the four do it deliberately; the other two found their
vacuous check by accident and did not generalise from it.

### N12 — Powerful analysis, held unambitious in implementation on purpose

The rule adopted for the tool that audits this family's evolution, and the
argument generalises past it: **ambitious in functionality, unambitious in
implementation** — with the implementation limits *counted* rather than
preferred.

What makes it more than a taste for small things is the failure mode it names.
**An analysis tool goes wrong by absorbing judgement into code, where nobody can
argue with it, and a tool that has done so looks better rather than worse.**
Four cases from one week: a matcher that returned 982 matches from 105 claims,
where a smarter one would have returned a plausible number and hidden that its
window exceeded four subjects' entire histories; a classifier that filed a
750-line program as neither code nor prose, where a cleverer one would have
guessed right and been unfalsifiable; a refusal to let a model read commit
messages, which is the most tempting available improvement; and a flag raised
when a threshold is edited after the evidence exists, because a threshold fitted
to the answer is a judgement that has moved into a constant. **In each case the
dumber implementation is the one whose errors were visible.**

The counted form is what makes it work: a line ceiling, prose that may not
outgrow the tool, zero third-party and zero network imports, and — the load
bearing one — **two subprocess call sites, both git wrappers**, so that no
model, service or other program can structurally enter the derivation path. On
breach the first move is to delete a detector or move a judgement into the
report; raising a limit is a person's decision, taken last.

The other half is the part most likely to be dropped in transmission: *this
cannot establish that* is an acceptable result, and *it answers a smaller
question instead* is not. A budget with no such clause becomes an argument for
weaker questions.

*Falsified by:* a case where the cleverer implementation was also the more
checkable one, or a budget that stopped a real improvement rather than a
disguised judgement. **Wrong with it today:** it has governed one tool for one
day, and the line ceiling is a number somebody chose, not one derived from
anything.

### N13 — Standing by exposure: a tool's credential is being impeachable

The question arrived concretely. The tool that audits this family's evolution
would have something to say about a build system the ecosystem's chief executive
role is designing, and *why should what it says count for anything* had to be
answered before it said anything.

**The answer taken is that the question dissolves on contact with results.** An
argument for one's own authority is only needed where the evidence is missing:
where evidence exists it is redundant, and where it does not it is what a tool
offers *instead* of findings. So no case for standing was written. What was
written instead is a posture — **expert witness, never advocate**. A witness
testifies to what they observed, does not argue for the verdict, and draws
standing not from being right but from being **examinable**.

That converts machinery already built into the credential, and the conversion is
the transferable part, because none of it was built for this argument:

1. **Separate what was observed from what was concluded, at the file level and
   not the paragraph level.** Then a disagreement is about the writing, and
   everybody can see that it is.
2. **Fix the questions before the evidence is seen and hash them into the run**,
   so a question written to fit an answer stops being invisible.
3. **Publish each instrument's failure mode beside it.** An instrument trusted
   uniformly is trusted exactly where it is wrong.
4. **Make the flattering result structurally unavailable** — a self-assessment
   is void without negative findings — rather than trusting anybody to resist
   it.
5. **Attach the falsifier to the position, not to a section at the end.**

**Every one of those makes the tool easier to impeach, and that is the point:
the exposure is the credential.** The corollary is the half most likely to be
dropped in transmission. Being taken seriously **moves the cost onto whoever
relies on you**, which makes it a duty and not a rank — and a duty that obliges
volunteering exactly as much as it obliges hedging. A tool that stays quiet to
stay safe has failed the same rule as one that overclaims.

*Falsified by:* a report believed because of who wrote it rather than because
its evidence was rebuilt. Check by asking a reader whether they ever reran the
derivation; if nobody ever does, every safeguard above was decoration.
**Wrong with it today:** the section making this argument became the longest in
the charter carrying it — longer than that charter's own statement of purpose,
on a tool with one run — and the prose budget from `N12` refused it twice and
forced it back under. The safeguard worked. What it caught was this entry's own
subject arguing at length that argument is unnecessary.

### N14 — EXT-1: a feature-by-feature scan of an external repository index

**The code name, and why it is deliberately not Greek.** `EXT-1` is
[inspect.software](https://inspect.software), methodology
[v2.10.0](https://inspect.software/methodology), which approached cvc5 in
[`cvc5/cvc5#12858`](https://github.com/cvc5/cvc5/pull/12858) offering a health
badge; its report on that project is
[here](https://inspect.software/software/cvc5/cvc5). It needs a stable referent
because it is now cited across several documents, and it must **not** get a name
from this ecosystem's register: those describe what a member does to its
subject, allocating one is kanon's to do, and a Greek name would read as
membership. `EXT` numbers external parties in the order they found us, which is
the only fact about it we are certain of.

**Why scan it at all.** It is the only worked example available of the thing
several projects here are building — an automated assessment of a repository —
and its features are a menu somebody has already paid to discover. Reading the
menu is cheaper than deriving it.

| `EXT-1` feature | weight | our reading |
| --- | --- | --- |
| Development activity | 21x60% | **we do better.** `panel` measures each prefix against **its own** median gap; a population-calibrated activity score cannot separate a project that always committed monthly from one that just stopped |
| Release discipline | 21x40% | **useful check, wrong implementation, half ours.** Signing and provenance are real and are platform-only. *Recency* is readable from tags, is in our scope, and we would not have produced the 1,603-day error |
| Popularity & adoption | 17x40% | **not a check.** Attention is not health, and it is the most gameable input in the set |
| Community health | 17x35% | **we do better, barely.** File presence is derivable, and our `governance` detector already publishes why it is weak: the fact of a document is not evidence anybody followed it |
| Ecosystem adoption | 17x25% | **out of scope, and legitimately useful.** Registry data answers a real question for a library. We cannot and should not |
| Maintainer resilience | 23x30% | **refused by us, and the refusal costs something.** Bus factor is per-person and out by our schema. *Does this project have one maintainer* is a fair question from a consumer, and we will not answer it |
| Issue & PR responsiveness | 23x25% | **out of scope by design.** Tracker data is not reproducible from a pin. cvc5 scores 97 here; we would report nothing at all |
| Stewardship, package maintenance | 23x45% | **we could not determine what it reads.** Recorded as unknown rather than guessed |
| Engineering practices | 19x60% | **we do better on one axis only.** Presence is a snapshot; `apparatus` gives *when* CI, tests and manifests arrived relative to the code they check, which no snapshot can |
| Documentation | 19x40% | **we do better and differently.** `ratio` measures prose against tool per month and can be wrong in a stated way; a documentation score cannot |
| Security posture (OpenSSF Scorecard) | 16x80% | **useful, and do not rebuild.** Somebody else's reviewed instrument. Citing it is the compiler optimisation this ecosystem already argues for |
| Dependency advisories (OSV) | 16x20% | **useful, and do not rebuild.** Same argument |
| Agent context | 4x30% | **we could do better, and this is the overlap that matters.** Whether agent-guidance files exist is a snapshot; when they appeared and whether they moved with the code is history |
| Verify loop | 4x40% | **overlaps `apparatus`**, at lower resolution |
| Code legibility | 4x15% | **not a check we will make.** A quality metric wearing a 1–100 face. Our catalogue refuses these because a number that looks like a grade is read as one |
| Machine-readable interfaces | 4x15% | **shallow.** cvc5 scores 100/100, which tells a reader nothing they could act on |
| Composite over 7 bands | — | **not a check.** This is the machinery in which Development Activity 99 and release recency 0/36 became Vitality 81 |
| Missing-data renormalisation | — | **not a check, and actively harmful.** *"When a component's underlying data is unavailable, it is excluded and the remaining weights renormalized"*: absence never costs and can raise a score, and two repositories showing the same number may have been scored on different category sets |
| Calibration against the public distribution | — | **unknown magnitude.** It makes the number a rank, so it moves when other repositories move. We cannot say how much |
| Red flags as multipliers | — | **unknown, and the largest lever.** *"A finding that does not score into a value but adjusts one"*, with no stated bound |
| Versioning (v2.10.0) | — | **useful, and better than we first credited.** Any formula, weight or band change bumps the version. It is still not a thing a README can pin |

**The honest limit on all of the above, stated because it is the thing most
likely to be dropped: n = 1.** We have reproduced exactly one defect in `EXT-1`
— release recency read from a rolling pre-release slot frozen at 2022, giving
1,603 days where the truth is 118. One verified error does **not** establish that
an index is generally unreliable, and we have measured no error rate. Treating a
single reproduced bug as a character assessment is the move this register exists
to catch, and it would be especially cheap here because the bug is ours to
enjoy.

**The one defect has since been cross-examined and it held.** Three defences of
`EXT-1` were constructed and pressed: a stricter definition of *release* (dead —
35 stable releases, newest marked *Latest* by GitHub on 2026-05-07); a stale
report that was right when computed (**dead, and this is the strong one — the
largest gap between consecutive cvc5 stable releases across the project's whole
history, 2019 to now, is 479 days, so a 1,603-day drought has never occurred on
any date**); and API ambiguity making the error easy, which is true and is not a
defence of the number. The fourth defence — that our reading came through a summarising
fetch — has since **also died**: re-read for verbatim strings, the page carries
*"Release recency — latest release 1,603 days ago"* beside *"Push recency — last
push 0 days ago"*, with a stated **Last Updated of 2026-08-13 04:16 UTC** that
puts 1,603 days back within one day of the slot's frozen 2022-03-23 publish
time. Three independent sources their own methodology names — GitHub's canonical
latest-release endpoint, the package registry, and git tags — all return
2026-05-07.

**The same page also prints** *"Release cadence — a release every ~-74.8 days"*.
**A negative interval needs a *latest* earlier than members of its own series**,
which is the same frozen date seen a second time, and it is the more useful
artifact because **it refutes itself with no external check at all.** We account
for the sign and **not** the magnitude — our closest reconstruction is −75.3
against their −74.8 — so the formula is not established and is not claimed.

**None of this moves n off 1.** A defect that survives attack is a
better-established defect; two faces of one bug on one page are not two
failures; and an error *rate* remains unmeasured.

**The scan was run in one direction only, and running it in the other corrected
us.** Asked what `EXT-1` does *well*, the first thing found was that our own
sharpest criticism of it was false. We had written twice, in correspondence,
that a score which cannot be re-derived cannot be contested and that **there is
nowhere to send this.** `EXT-1` publishes a correction route naming our exact
finding class — *"a value that cannot be reproduced from its inputs"* — states
that *"confirmed data errors trigger a re-scan"*, and runs **a public repository
for the scanner** where a diagnosis can be reviewed. One fetch would have shown
it. **The party criticising an index for unfalsifiable assertions made an
unfalsifiable assertion about it, twice, in writing.**

What else survives the second direction: **they publish the decomposition and
not only the composite**, which is the sole reason the release defect was
findable at all — an index printing *86, Excellent* would be unfalsifiable, and
theirs handed us the instrument that caught it. The methodology is versioned
whole with a published history; the missing-data rule is published even though
it is the rule that makes scores non-comparable; AI Readiness is deliberately
sized so it cannot cost a project a perfect score; red flags exist as
multipliers because they diagnosed the same composite weakness we did; and they
compose OpenSSF Scorecard and OSV rather than reinventing them.

**Still unknown and recorded as unknown:** the calibration curve's magnitude,
the bound on red-flag multipliers, what Stewardship and Package maintenance
read, how Maintainer resilience is computed, the recompute cadence, whether raw
inputs are published, and the relationship between a *"Certification & pricing"*
tier and the claim that scores cannot be bought — which are compatible, and
turning that into an insinuation is the failure this entry is now an example of.

**The transferable rule, which is the actual finding here: a scan of a
competitor, run only in the fault-finding direction, by a party that has just
built a rival, will produce false criticisms and will not notice.** Run it in
both directions or do not trust it. We did not, and it took twenty minutes to
show.

*Falsified by:* a category above being reclassified once we actually build the
thing — most likely *we do better*, which is at present four claims resting on
one run each. **Wrong with it today:** the scan is of a competitor by a party
that has just built a rival, three of whose four *we do better* entries have
never been run against a subject outside this family.

### N15 — Who accepts an unsolicited badge, and whether they share the vision it scores

**Not an `epikrisis` run, and the distinction is load-bearing.** This reads pull
requests, which that tool's scope explicitly excludes as not reproducible from a
pin. It is research done by hand against a live platform, it will not reproduce
identically tomorrow, and it is filed here rather than as evidence.

**The campaign.** `EXT-1` (`N14`) opened **105 pull requests** offering its
health badge — **85 of them on a single day**, 2026-08-19. As of 2026-09-02:

| outcome | count | share |
| --- | --- | --- |
| merged | 15 | 14% |
| closed without merging | 52 | 50% |
| still open, no decision | 38 | 36% |
| **of the 67 decided** | **15 accepted** | **22%** |

**A correction against ourselves, recorded because it nearly went unnoticed.**
The first pass used a listing capped at 100 results, found 87 PRs and reported
16% acceptance. The cap was silent. Querying the total directly gives 105 and
22%. **A truncated denominator is the easiest way to be confidently wrong about
a rate**, and the only reason it was caught is that this register requires
saying what was dropped.

### The deeper question: do accepters share the vision being scored?

`EXT-1` scores an **AI Readiness** axis — agent context, verify loop, code
legibility, interfaces — which is a fair four-word summary of what this ecosystem
spends its time on. So: do the projects that accept the badge hold anything like
that position?

Proxy used, because a *vision* is not directly measurable: the presence of an
agent-context artifact, or of a vision/manifesto/principles document, in the
repository root. The filenames searched for, one per assistant convention:

```text
AGENTS.md   CLAUDE.md   .cursorrules   GEMINI.md   CONVENTIONS.md
```

| group | sampled | with agent-context file | with a vision document |
| --- | --- | --- | --- |
| accepted the badge | 9 of ~15 | **1** | **0** |
| declined the badge | 14 of 52 | **1** | **0** |

**The answer is no, and the more useful form is: there is no detectable
difference.** 1 in 9 against 1 in 14 is noise at these sizes, and **not one
repository in either group carries a vision, manifesto, principles or charter
document at all.** The projects accepting are ordinary infrastructure libraries
— a CLI, a linter, a rate limiter, a load tester, a WASM toolchain — with no
stated position on the axis they are being scored on.

### What that does to the argument it was tested against

The concern it tests is a real one raised elsewhere in this ecosystem: that an
outside index approaching members one at a time is how a standard gets adopted
without anybody deciding to adopt it, and that publishing a number against the
axis a vision is about **creates a gradient toward that axis**.

**The gradient is not visible in the data, and the mechanism is.** Nobody is
being pulled toward agent-readiness by this — accepters and decliners are
indistinguishable on it, and the axis carries 4% weight by design. But 15
projects did adopt a third party's rendering of themselves from one day's
outreach, and **38 more are sitting undecided**, which is neither acceptance nor
refusal and is how most of these will end. cvc5's is one of the 38.

So the honest revision is: **the worry was about the wrong mechanism at the right
scale.** What spreads is not a vision. It is a badge, into projects with no
position on what it measures, at roughly one in five of those who answer.

*Falsified by:* a larger sample separating the groups — 9 and 14 cannot detect a
modest effect and this table should not be cited as though they could; or a
second campaign whose accepters do cluster on agent tooling. **Wrong with it
today:** the proxy is crude (a project can hold a position without a file), the
"open" third is unresolved and may break either way, and one of the two
agent-context hits is `moby`, which **declined** — the single most agent-equipped
repository in the sample said no.

## What is wrong

### W1 — The system diagnoses precisely and does not treat

The ecosystem's own test of whether a tool is worth anything is that *something
outside it behaves differently because it exists*. By that test, and by its own
account: no other repository runs the analyzer, nothing anywhere consumes its
machine output, and the two fuzzer findings against the reference checker have
not been filed. Its own grading calls the low mark "a description of avoidance
rather than of difficulty" and says the machinery has been finished for a while.

That paragraph has been written. It has not been acted on. **A system that names
its failures precisely and does not fix them has substituted diagnosis for
treatment**, and this is a specifically agent-shaped failure, because writing the
diagnosis is the part an agent does well and enjoys. The quality of the
self-criticism in this ecosystem is genuinely unusual and it is currently
functioning as a substitute for the work rather than as a spur to it.

*The check:* count the entries in this ecosystem's various *outstanding* lists
that have survived more than one round. Seven suggestions from the far end,
none yet built. A removal from a prompt, two rounds overdue.

### W2 — There is no governance budget, and governance is the cheapest thing to produce

The front page has a clutter budget. Nothing else does. The policy is 941 lines;
the captured workflows are 1,637; there are separate documents for vision,
coherence, reporting policy, reporting workflow, postmortem, discussion and the
record — and the round that produced most of that introduced two silent defects
into the fuzzer, one of which would have let CI pass while verifying nothing.

The asymmetry is the mechanism: an agent can produce a well-argued page in
minutes, and every page is individually defensible. Nothing prices the total.
The one rule aimed at this — *every further page has to displace a check, a
finding, or an hour of somebody's reading* — is a rule with no counter attached,
which is the same failure the prompt-size table exists to fix in the other half
of the system. **The prompt-size table should have a document-count sibling.**

This entry is about this project too. It arrived with a README, two documents, a
form, an example and a script, and the honest question is which check or finding
it displaced. The answer today is none.

### W3 — The founding number is unfalsifiable and untracked

The implicit justification for the whole enterprise is a claim that the proof
development would have cost on the order of 25 expert person-years without
generative AI, against roughly four and a half months of elapsed time. It is a
model's estimate of its own contribution — close to the weakest form of evidence
available — and in the checkout read it is an untracked file in a working tree.

Two problems, and the second is worse. It is not in the record, so nobody can
ask the question again in a year and compare. And **nobody has said what would
change if it were wrong by a factor of five.** A number that no decision depends
on is not doing work, and this one is being asked to justify a great deal.

*The fix is cheap:* commit the question and the date, not the answer.

### W4 — The recursion has no floor

Count the layers. A solver is the thing anyone outside cares about, and it is
marked *served* — outside the ecosystem. A proof checker checks its proofs. A
Lean development verifies the checker. A template generalises the development. A
child project audits where the development's weight sits. Another asks whether
the ecosystem's arrangement earns its machinery. Another re-describes the
language as a specification. And now this one, which is a build system for
repositories, carrying a document about how well the ecosystem uses agents.

Every layer is individually justified and most of them are good. The ratio is
still the thing to look at: **work about the work now substantially outweighs
work on the thing at the bottom**, and each new layer is cheaper to add than the
last, because the infrastructure for adding layers is what has been getting
better.

This is the strongest argument against the central claim on this page, and it is
an argument against this project's existence in its current form. The lever is
real. What it has mostly been levering so far is more lever.

*Falsified by:* the ratio moving. It is measurable — lines of tool against lines
about tools, per repository, per month — and nobody measures it.

*Measured, 2026-09-01, and the falsifier does not work as written.* Lines added
per repository per month, prose against tool: the proof development 0.00, the
policy tree 1.27 (where prose *is* the product), this repository 0.50, the
solver-side analyzer 1.04, the newest tree 1.41. Three reasons the numbers
cannot settle the entry. **The third bucket is not small** — 10,811 lines here
are neither prose nor code, and the ratio moves by sixty per cent depending on
where they go. **Generated lines count as authored**: at the same pin, the
ecosystem's stock excluding the generated development is 34,488 prose against
48,606 code, or **0.71**; including it, **0.04** — the same question, a factor
of eighteen apart, and the entry does not say which it means. And **two
implementations of the same crude classifier disagreed by sixty per cent** on
the tool count, caught only by writing it twice.

So the entry stands and its falsifier does not: *work about the work* needs a
ruling on authored-versus-generated and on data before any number bears on it.
The one unambiguous figure is that on the day this was measured, this repository
committed 5,555 lines of prose against roughly 1,258–2,061 of tool — the range
being the ambiguity above.

*All figures above are taken at the pinned commits.* An earlier version of this
entry quoted numbers a few per cent different, taken while the measuring tool
recorded its pins and did not enforce them, so it re-read whatever the trees had
moved to. That defect is fixed and the entry is corrected; it is noted rather
than silently edited because it is an instance of the thing this register is
for.

### W5 — Correctness of the loop's verdicts is not measured

39 findings open and 43 closed, against three projects, is real output and the
best evidence in the system that any of this produces something. What is not
measured anywhere is **how many of the closures were right.** The postmortem
records that three rows sat closed on a fix that never landed and that a verdict
was recorded that was never true; a standing list of desired properties says a
closed row's verdict should be re-derivable and marks that as the highest-value
gap, not checked.

So the loop measures its throughput and its prompt size, and does not measure
its error rate — which is the only number that says whether the process
improvements are improvements.

### W6 — The boundary is stated everywhere and disagrees with itself fourteen times

The line between what a program may decide and what it may not is the ecosystem's
foundational commitment. It is drawn in dozens of places across five
repositories, and where two statements of it are laid side by side they disagree
fourteen times. Four of those matter.

**Three different reasons are given for the same prohibition** — *nobody has the
authority*, *nobody has the standing*, *answering it requires judgement* — and
they come apart, because a repository cannot decide its own standing while
another tree can. Each licenses a different remedy: reword it, ask somebody
else, or never ask. That is why things land on the unchecked list and stay:
nobody can tell which move would clear them.

**"Never checkable" and "checkable later" are both stated categorically**, on
the same subject, in two documents that cite each other.

**There is no slot for *deliberately unchecked*,** though the checker's own list
has fifteen entries and several of them are exactly that.

**And one is ours:** the front page says a red build means something is genuinely
broken and never that work is left, while the limitations page records bridge
lemmas that are *false as stated* shipping with a green build. This tree already
has the vocabulary — `FINISHED`, *a stub rather than a `sorry`* — and does not
apply it there.

[`boundary.md`](boundary.md) is the reconciliation, and it exists because this
entry could not be written without one.

*Falsified by:* somebody re-deriving the count and finding the statements
compatible under a reading nobody has written down — which would make the
boundary document redundant and is the outcome to hope for.

### W7 — The best criterion in the ecosystem is used in one tree only

The policy/vision split asks *can a program decide it*. The sharper question,
asked in exactly one tree, is *what is it decidable **from*** — types, a table
at startup, one function's syntax, the whole call graph, or only an input — with
a home and an owner per rung, and the rule that **a check we maintain that could
have been an assertion in the subject's own tree is a design failure, not a
feature.**

That ladder decides something the two-valued split cannot: **how far upstream a
check belongs.** An invariant enforced from outside somebody's tree is one we
maintain forever and they never see; the same invariant asserted where their
table is built is enforced on every developer's machine for nothing. Nothing
outside that one tree uses this, and the same reasoning applies directly to
policy conformance, to signature contracts, and to every check this family runs
against a tree it does not own.

*Falsified by:* a second tree adopting it and finding the rungs do not fit a
subject that is not C++, or by a case where keeping a check outside the subject
is cheaper over its life.

---

## What this project owes

Nothing on this page has been sent to anybody, and none of it has been through
the reporting discipline a claim about somebody else's work has to go through.
The criticisms above are about trees this repository can read, several of them
about this repository and its parent, and they are written here because this is
where speculative work is supposed to live.

The one thing this project can do that nobody else is positioned to: **the
launch is the experiment.** Every claim on this page about whether rigor
transfers is currently supported by repositories that were set up by people who
already knew all of it. A repository launched from an answered interview by
somebody who has read none of these documents is the first real test, and the
outcome to watch is not whether it complies. It is whether it ships anything.
