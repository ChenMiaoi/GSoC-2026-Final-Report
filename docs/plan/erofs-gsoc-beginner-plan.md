# EROFS GSoC 2026 beginner-oriented plan

## Scope correction

This plan is for the EROFS GSoC idea:

`Advanced Fuzzing and Image Injection for the Kernel and erofs-utils`

It is not related to RISC-V, eBPF, JIT validation, or architecture-specific compiler work.

Official project page:

https://erofs.docs.kernel.org/en/latest/gsoc.html#advanced-fuzzing-and-image-injection-for-the-kernel-and-erofs-utils

Official GSoC 2026 timeline:

https://developers.google.com/open-source/gsoc/timeline

## Official project requirements

The EROFS project idea asks for a 175-hour, medium-difficulty project using C, Go, and/or Rust.

The main deliverables are:

1. An advanced fuzzing tool for EROFS images.
2. An image injection tool for controlled malformed image construction.
3. A GitHub Actions workflow for periodic fuzzing.

The project should improve robustness of both:

1. the Linux kernel EROFS implementation;
2. `erofs-utils`.

The focus should be the EROFS core on-disk format. The work should complement current syzkaller coverage and the existing `erofs-utils` fuzzer.

## Current proposal assessment

The existing proposal in `docs/proposal/` is directionally correct. It already identifies the three expected outputs:

1. format-aware fuzzing;
2. image injection;
3. GitHub Actions periodic fuzzing.

The main weakness is that the plan is too high-level for a beginner. Terms like "advanced fuzzing", "kernel-side testing", and "image injection" need to be broken into smaller, testable steps.

The plan should not start by inventing a full new fuzzing framework. The local `erofs-utils` tree already has a useful starting point:

1. `vendor/erofs-utils/configure.ac` supports `--enable-fuzzing`.
2. `vendor/erofs-utils/fsck/Makefile.am` defines `fuzz_erofsfsck`.
3. `vendor/erofs-utils/fsck/main.c` contains a `LLVMFuzzerTestOneInput` entry point under `FUZZING`.

For a beginner-friendly project, the safest route is:

1. reproduce and understand the existing `fsck.erofs` fuzzer;
2. improve seed generation and structured mutation;
3. add a deterministic image injection tool;
4. add kernel replay/smoke tests after userspace testing is stable;
5. wire the lightweight flow into GitHub Actions.

## Recommended implementation strategy

### Phase 0: Environment and baseline reproduction

Goal: become able to build, generate, check, fuzz, and replay EROFS images locally.

Tasks:

1. Build `erofs-utils` normally.
2. Generate small uncompressed EROFS images with `mkfs.erofs`.
3. Run `fsck.erofs` and `dump.erofs` on generated images.
4. Build `erofs-utils` with `--enable-fuzzing`.
5. Run the existing `fuzz_erofsfsck` target on a small seed corpus.
6. Save commands in a script so mentors can reproduce the setup.

Deliverables:

1. `scripts/build-erofs-utils-fuzzing.sh` or equivalent.
2. A small `corpus/` directory with valid seed images.
3. A short README explaining how to run the baseline fuzzer.

### Phase 1: Userspace format-aware fuzzing

Goal: extend the existing userspace fuzzer before touching kernel-side testing.

Targets:

1. `fsck.erofs`
2. selected `dump.erofs` paths if mentor-approved
3. later, selected library-level parsers if they are easy to isolate

Initial mutation targets:

1. superblock magic and feature flags;
2. block size bits;
3. root nid;
4. inode layout bits;
5. inode size and mode;
6. directory entry name offset;
7. directory entry file type;
8. xattr-related fields if time permits.

Beginner rule:

Do not mutate every byte randomly at first. Start from valid images and change one known field at a time. This makes failures easier to understand and reproduce.

Deliverables:

1. structured mutation code;
2. seed corpus organization;
3. crash or failure artifact collection;
4. reproducible command lines for each interesting malformed image.

### Phase 2: Image injection tool

Goal: build a deterministic tool for creating controlled test images.

The injection tool should take an existing image and produce a modified image. It should also record what was changed.

Recommended CLI shape:

```text
erofs-inject --input seed.erofs --output mutated.erofs \
  --field superblock.root_nid --value 123
```

Another useful low-level mode:

```text
erofs-inject --input seed.erofs --output mutated.erofs \
  --offset 0x400 --width u32 --value 0xffffffff
```

Suggested first supported fields:

1. superblock feature flags;
2. root nid;
3. block size bits;
4. inode format;
5. inode mode;
6. directory entry name offset;
7. directory entry type.

Each output image should have a small manifest:

```text
input: seed.erofs
output: mutated.erofs
operation: set
field: superblock.root_nid
old_value: ...
new_value: ...
tool_version: ...
```

Deliverables:

1. `erofs-inject` prototype;
2. example mutated images;
3. replay manifests;
4. documentation with 5-10 examples.

### Phase 3: Kernel replay and smoke testing

Goal: validate interesting images against the kernel EROFS implementation in a controlled environment.

This should not start as full kernel fuzzing. A beginner-friendly first version should be a replay harness:

1. boot a test kernel or use a VM/QEMU setup;
2. mount a generated or injected EROFS image read-only;
3. run basic operations such as `ls`, `find`, `cat`, and unmount;
4. collect `dmesg`, mount errors, KASAN reports, or kernel warnings.

Recommended scope:

1. run only on selected images from the userspace fuzzer and injection tool;
2. keep timeouts short;
3. preserve logs and input images;
4. avoid destructive host operations.

Deliverables:

1. kernel replay script;
2. minimal VM/QEMU instructions if needed;
3. log collection;
4. a small set of regression images.

### Phase 4: GitHub Actions periodic fuzzing

Goal: create maintainable CI, not maximum fuzzing intensity.

Recommended CI design:

1. scheduled workflow, for example weekly;
2. manual `workflow_dispatch` trigger;
3. short userspace fuzzing run;
4. fixed small seed corpus;
5. artifact upload for crashes, logs, and reproducers;
6. no heavy kernel fuzzing in the first CI version.

CI should answer:

1. Did the fuzzer build?
2. Can the seed corpus be processed?
3. Did a short fuzz run crash?
4. If it crashed, where are the reproducer and logs?

Deliverables:

1. `.github/workflows/fuzz-erofs.yml`;
2. artifact retention;
3. README section describing CI limits and how to reproduce locally.

## Week-by-week plan

This schedule follows the standard 12-week GSoC 2026 coding period.

### Community bonding: May 1 - May 24, 2026

Expected learning output:

1. Read EROFS overview and on-disk format documentation.
2. Build Linux and `erofs-utils` from the local workspace.
3. Generate small EROFS images.
4. Run `mkfs.erofs`, `fsck.erofs`, and `dump.erofs`.
5. Confirm mentor expectations and preferred language for new tooling.

Concrete beginner deliverable:

1. one setup note;
2. one command log;
3. one seed corpus directory.

### Week 1: May 25 - May 31

Goal: reproduce the existing userspace fuzzing target.

Tasks:

1. Build `erofs-utils` with fuzzing enabled.
2. Run `fuzz_erofsfsck` with a tiny corpus.
3. Document the exact build and run commands.
4. Identify where crash artifacts should be stored.

Deliverable:

Baseline fuzzer can run locally.

### Week 2: June 1 - June 7

Goal: understand and document the first EROFS metadata structures.

Tasks:

1. Study superblock fields.
2. Study compact and extended inode fields.
3. Study basic directory entry layout.
4. Map these fields to offsets in small generated images.

Deliverable:

`docs/plan/erofs-format-notes.md` or equivalent notes.

### Week 3: June 8 - June 14

Goal: implement the first structured mutation prototype.

Tasks:

1. Load a valid image.
2. Mutate one superblock field at a time.
3. Save mutated output images.
4. Run `fsck.erofs` and `fuzz_erofsfsck` on the outputs.

Deliverable:

First format-aware mutation script/tool.

### Week 4: June 15 - June 21

Goal: expand mutation to inode-related fields.

Tasks:

1. Mutate inode format bits.
2. Mutate inode mode and size fields.
3. Keep generated images near-valid where possible.
4. Improve logging so each mutation is reproducible.

Deliverable:

Superblock and inode mutation support.

### Week 5: June 22 - June 28

Goal: cover directory entries and improve corpus handling.

Tasks:

1. Mutate directory entry `nameoff`.
2. Mutate directory entry file type.
3. Add corpus minimization or at least duplicate filtering.
4. Save failures with input, command, exit code, and log.

Deliverable:

Directory mutation support and basic artifact management.

### Week 6: June 29 - July 5

Goal: stabilize midterm deliverables.

Tasks:

1. Clean up code structure.
2. Add basic tests for mutation/injection helpers.
3. Write midterm summary.
4. Ask mentors to confirm the second-half scope.

Midterm deliverables:

1. baseline fuzzer reproduction;
2. structured mutation prototype;
3. seed corpus;
4. logs/artifact convention;
5. initial documentation.

### Week 7: July 6 - July 12

Goal: address mentor feedback and start the image injection tool.

Tasks:

1. Refactor mutation code into reusable functions.
2. Add a CLI wrapper.
3. Implement low-level offset injection mode.
4. Define manifest output format.

Deliverable:

`erofs-inject` v0 with offset-based modification.

### Week 8: July 13 - July 19

Goal: add field-aware injection.

Tasks:

1. Add named superblock field injection.
2. Add named inode field injection.
3. Add validation for width, range, and offset.
4. Write 5 examples.

Deliverable:

`erofs-inject` v1 with named fields.

### Week 9: July 20 - July 26

Goal: create reproducible regression images.

Tasks:

1. Use the fuzzer and injector to create malformed images.
2. Classify results by behavior: rejected cleanly, userspace crash, timeout, suspicious log.
3. Convert useful cases into stable regression inputs.
4. Start kernel replay script.

Deliverable:

Regression corpus and first kernel replay prototype.

### Week 10: July 27 - August 2

Goal: improve kernel replay.

Tasks:

1. Mount selected images in a controlled kernel test environment.
2. Run simple read/list operations.
3. Collect `dmesg` and failure logs.
4. Keep this workflow separate from heavy CI.

Deliverable:

Kernel replay harness for selected images.

### Week 11: August 3 - August 9

Goal: add GitHub Actions periodic fuzzing.

Tasks:

1. Add a scheduled workflow.
2. Add a manual trigger.
3. Build `erofs-utils` with fuzzing enabled.
4. Run a short fuzzing job.
5. Upload crash artifacts and logs.

Deliverable:

Working GitHub Actions fuzzing workflow.

### Week 12: August 10 - August 16

Goal: final integration and documentation.

Tasks:

1. Polish fuzzer documentation.
2. Polish injector documentation.
3. Add examples and troubleshooting notes.
4. Validate all scripts from a clean checkout.

Deliverable:

Release-candidate work product.

### Final week: August 17 - August 24

Goal: submit final work product.

Tasks:

1. Prepare final report.
2. List merged work, pending patches, and future work.
3. Include reproduction commands.
4. Include known limitations.

Deliverable:

Final GSoC submission link and report.

## Suggested success criteria

Minimum success:

1. Existing `fuzz_erofsfsck` workflow is reproducible.
2. A small structured mutator exists.
3. A basic image injection tool exists.
4. CI can run a short userspace fuzzing job and upload artifacts.
5. Documentation is good enough for another contributor to run the tools.

Good success:

1. Mutator covers superblock, inode, and directory entry fields.
2. Injection tool supports both offset-based and field-based changes.
3. Several malformed images become stable regression cases.
4. Kernel replay can mount/read selected images and collect logs.

Excellent success:

1. A real bug, warning, or robustness issue is found.
2. A regression test or patch is accepted upstream.
3. The CI workflow becomes useful for long-term EROFS maintenance.

## Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Kernel fuzzing is too hard for a beginner | High | Start with userspace `fsck.erofs`; use kernel replay only after userspace tooling is stable |
| Image format details take longer than expected | Medium | Focus first on superblock, inode, and dirent only |
| Fuzzer produces mostly invalid images | Medium | Start from valid seeds and mutate known fields one at a time |
| CI fuzzing is flaky or too slow | Medium | Use short scheduled jobs and upload artifacts instead of running heavy fuzzing |
| No real bug is found | Medium | Treat reproducible regression infrastructure as the primary deliverable; real bugs are bonus |

## Proposal wording recommendations

Use concrete language:

1. "I will first reproduce and extend the existing `fuzz_erofsfsck` target."
2. "The initial mutation scope will be superblock, inode, and directory entry metadata."
3. "Kernel-side work will begin as a replay/smoke harness for selected generated images."
4. "CI will run lightweight periodic userspace fuzzing and preserve reproducer artifacts."

Avoid overclaiming:

1. Do not promise full kernel fuzzing coverage.
2. Do not promise to find vulnerabilities.
3. Do not promise support for every EROFS feature in 175 hours.
4. Do not frame this as RISC-V, eBPF, or architecture-specific validation work.

## One-sentence summary

This GSoC project should be presented as a practical EROFS robustness pipeline: reproduce the existing userspace fuzzer, add EROFS-aware mutation, build a deterministic image injection tool, replay selected images against the kernel, and make the lightweight workflow run periodically in CI.
