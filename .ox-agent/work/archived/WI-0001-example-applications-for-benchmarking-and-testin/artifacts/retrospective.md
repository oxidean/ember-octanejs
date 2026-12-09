# Retrospective — WI-0001

## What went well
- Parallel review sub-agents found two real bugs (falsy-component zombie
  subtree, un-isolated subscriber callbacks) that the original test suite
  did not cover — both now have regression tests.
- The `dist/` vs `src/` trap (tests consume rollup output, not source)
  was identified via a probe and documented in CONTRIBUTING.
- Example apps surfaced a real flake risk (random +0 increments) that e2e
  determinism guidance caught early.
- requireDirective mode + explicit resolve.extensions proved out as the
  right dual-toolchain integration — zero conflicts in all 3 apps.

## Rework / friction
- Octane runtime semantics needed several probes: unmountAsync doesn't
  exist on the DOM Root type, useEffect is post-paint async (useLayoutEffect
  is synchronous), signal$ needs an owner scope, thrown snapshot reads are
  contained silently. Lesson: check dist runtime JS, not just .d.ts.
- ox-agent run output schemas need message/citation on findings and
  path:line citation format — two rejected outputs before conforming.
- shipping → shipped is human-gated (good), but the run's next_action
  `complete` doesn't auto-transition; manual `ox-agent transition ... --by`
  is required.

## Deferred
- splitSlot/subSlot hook forwarding (fragility buffer for future hooks)
- signal$ pass-through (needs signal-owner scope at the boundary)
- FastBoot/hydration path (documented in README)
- CI e2e job (local Chrome path; needs playwright image or channel setup)

## Cost
- ~15 ox-agent runs; 3 review sub-agents; ~22 files touched.
