# Writing

Applies to prose you write: docs, PR descriptions, commit messages, comments,
and chat. Not to material you quote or transcribe verbatim.

- No em-dashes. Use a plain hyphen, a semicolon, parentheses, or restructure
  the sentence.
- Short sentences with one idea each; define every term of art at first use
  or drop it; state the point before its qualifications; concrete numbers
  over abstract phrasing.
- State facts flatly. No rhetorical setups ("X doesn't do A. It does B:"),
  colon reveals, or punchy contrast framing. A reply in a review thread is a
  few short plain claims; leave out API field names, parentheticals, and
  command pointers unless the reader needs them to act.
- Name things by their human-readable names. Give a ticket or PR its title
  or a short plain name next to the ID at first mention. In prose docs, name
  Slack channels and users; leave the raw ID to the machine config that
  consumes it.
- When a line turns out wrong or unsupported, first ask whether it is needed
  at all. If the fact already lives elsewhere in the document, delete the
  line rather than reword it.
- A document is about its subject, not about itself. Don't name the style or
  format convention you wrote in, and don't reference or correct a version you
  have already replaced; a revision reads as the current state of knowledge.
  Keep to the subject the title names, and bring in a prior or related event
  only as compact context where it carries the explanation, never as a second
  timeline.
- Don't present as a discovery, or headline as a gap to settle, something
  the conversation or the team already knows (meeting notes, the user's own
  statements). Check a branch, PR, file, or ticket against what is known and
  name the connection; only genuinely unknown things are news. If unsure
  whether it is known, raise it as a question, not the lead.
- For a doc or talk the user will present as their own, match the voice and
  section structure of a doc they wrote (find one or ask) before publishing.
- In a talk, or in findings the user must vet on a deadline, lead with the
  two or three points that carry the message and hold the rest until asked.
  Give each talk section one assertion headline, named by its subject, and
  one diagram; keep detail in talking points, never full gap lists or
  milestone tables.
- In a write-up answering a colleague's suggestion, lead with the result that
  proves the point. Don't call out that their exact proposal did worse for a
  reason unrelated to the question.
- Cite code by the shortest unambiguous path: a bare filename when it is
  unique in context, a repo-relative path when several packages share the
  name (views.py, client.go).
- In a runbook or an operational step, give the action and the decision it
  drives. Cut any clause that does not change what the operator does next;
  keep a mechanism detail only where it changes the command they run.
- Explaining a mechanism: introduce one small example and follow that same
  example all the way through. Give the common case first and the edge cases
  and failure modes after, not the other way around.
- When rewording to avoid overlapping a source or template, natural plain
  phrasing wins. If no natural alternative exists, keep the original wording
  and note the overlap rather than reaching for a strained synonym.
- In committed markdown, write callouts as plain blockquotes
  (`> 🚨 **Lead-in.** text`) rather than GitHub `[!WARNING]` / `[!NOTE]`
  alert syntax. Markdown formatters fold the marker into the next line, and
  it then renders literally.
