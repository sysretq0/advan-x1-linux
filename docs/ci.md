# CI

Three GitHub Actions workflows:

| Workflow | Purpose |
| :--- | :--- |
| `bisect-build.yml` | apply the series one patch at a time and compile each step |
| `checks.yml` | `scripts/series-lint`, apply the series, run `checkpatch --strict`, then `dtbs_check` every MediaTek board and `dt_binding_check` the bindings the series touches |
| `kernel.yml` | build `Image` + board DTB + initramfs + FIT bundle, upload the boot artifact |

## Optimizations carried over from the older X1 CI

1. **Path filters** - the kernel build runs when `patches/`, `config/`, `build/`,
   `boot/`, `initramfs/`, `scripts/`, `docs/`, `tools/`, `BASE` or
   `.github/workflows/**` change; the checks workflow also runs on
   `patches/`, `scripts/`, `docs/`, `BASE` and workflow changes.
2. **Concurrency** - `cancel-in-progress` per ref, so a new push kills the old
   run instead of queueing it.
3. **Swap** - 4 GiB swapfile before the build; kernel builds spike past the
   runner's RAM.
4. **APT tuning** - force IPv4 (with retries) and install with
   `--no-install-recommends`.
5. **Cached static BusyBox** - the initramfs dependency is built first (fail
   fast, <30 s cold, <5 s warm) and cached by version.
6. **Cached slim Clang** - AOSP `clang-r639965` (Clang 24.0.1, the revision
   Google maintains on `main-kernel`) is pruned to kernel-only assets
   (`PRUNE_FOR_KERNEL=1`) and cached.
7. **ccache** - restore with branch+SHA key and fallback keys, 1 GiB cap,
   compression, `base_dir` = workspace, `time_macros`/`include_file_mtime`
   sloppiness; saved only after a successful compile, then old caches are
   pruned to the two newest per branch. Disable with the `use_ccache` input for
   a fully clean build.
8. **Shallow kernel clone** - `--depth 1 --single-branch` at the pinned ref.
9. **Per-step timeouts** and a 120-minute job cap.
10. **Short artifact retention** (5 days) - the bundle is reproducible.

`checks.yml` checks only MediaTek: every `mediatek/*.dts` board goes through
`dtbs_check`, and the bindings changed by the applied series are derived from
`git diff`/untracked files and passed to `dt_binding_check` (colon-separated,
which is the separator this Makefile expects). Nothing is hardcoded.
`checkpatch` ignores `FILE_PATH_CHANGES` (which asks whether `MAINTAINERS`
needs updating) and `UNKNOWN_COMMIT_ID` (the shallow clone carries no pre-base
objects, so `Fixes:` tags cannot be resolved).

The CCache statistics are written to the job summary on every run.

The default upstream ref is the commit recorded in `BASE`;
`workflow_dispatch` can override it with `linux_ref`.  `bisect-build.yml`
also defaults to the commit in `BASE`.  A `lint` job runs
`scripts/series-lint` on patch-series and documentation changes.

## Manual runs

`workflow_dispatch` accepts `linux_ref`, `compression` and `use_ccache`.
