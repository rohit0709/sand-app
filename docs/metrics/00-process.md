# How every daily metric gets designed

Status: draft, 2026-10-17. Applies to Reserve, Recovery, Sleep, Strain and anything else shown as a number you act on.

## The rule

A metric must answer **one clear question**, and its answer must be **checkable against something measured independently**. If a number cannot be checked against anything, it is a random number with good styling, and it does not ship.

## Steps

1. **Question.** One sentence: what decision does this number support? Example: "Should today be hard or easy?"
2. **Definition.** What the number means in measurable terms, including its scale and what 0 and 100 mean.
3. **Literature.** What published science says about the parts (HRV, sleep pressure, training load…). Primary papers, with sample sizes and limits noted. Methods from OpenStrap/NOOP are checked against their cited sources too.
4. **Candidates.** Two or three ways to compute it, from simplest to richest.
5. **Prototype.** Compute the candidates in Python on your real data (WHOOP export + raw strap data).
6. **Validate.** Against the outcome the definition promises. Typical checks:
   - Does it predict tomorrow's resting HR / HRV / WHOOP recovery?
   - Does it move when it should (hard week, bad night, illness) and stay put when it should?
   - Is it stable when nothing changed (test-retest)?
   - Does it agree in ranking with WHOOP on the same days (where WHOOP has a comparable score)?
7. **Spec.** Write `docs/metrics/<metric>.md`: question, definition, formula, parameters, citations, validation results, known limits, confidence rules.
8. **Build.** Implement in Dart with tests that reproduce the prototype's numbers exactly.
9. **Review.** Re-run validation every few months on new data; version the algorithm when it changes.

## Data needed

| Data | Have it? | Used for |
|---|---|---|
| WHOOP export (3 years of daily summaries) | ✅ | Calibrating scales, priors, ranking checks |
| Raw strap data (1 Hz HR, RR intervals, motion) | ❌ not yet | Everything computed from the strap itself |
| Session logs with RPE | ❌ not yet | Strain for lifting and BJJ |

Raw strap data is the bottleneck. **Start collecting now** by wearing the WHOOP 4.0 with OpenStrap Edge (public TestFlight), which stores raw data and can export its SQLite database. Every week of data collected now is a week of validation data when the metrics are designed.
