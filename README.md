# gentoo_update

This repository documents and automates a full direct update of Jacob's Gentoo system on Ryzenvoid. It exists so the update is reproducible, auditable, and reversible, and so every claim about its state can be checked against a log instead of memory.

## Decisions

The running system stays on ext4. Btrfs is reserved for the new ai_os, where snapshot rollback belongs by design, and this Gentoo is updated in place rather than converted or replaced by a beside-build. The update runs on the host only after a proof compile in a chroot, a verified backup snapshot, and a pretend run with zero blockers.

ROCm takes the major upgrade. Jacob chose option A on 2026-12-24: accept the ROCm 10.1 stack with its testing keywords, rebuild Tensile and rocBLAS against LLVM 23, and resolve the Qt 6.11 slot move in the same round, rather than masking the new stack and keeping ROCm 7.2. The kernel moves to the newest gentoo-kernel in the tree, 6.18.67 at the time of the pretend run.

Memory allocation is fixed by owner ruling. Four gigabytes stays allocated as the GPU and CPU reserve, an emergency pool that can be unallocated to unfreeze the machine without deleting anything. The other twenty-three gigabytes becomes the dynamic fluid pool. The staged kernel parameters are `amdgpu.gttsize=23552` and `ttm.pages_limit=6029312`, which is twenty-three gibibytes expressed in mebibytes and in four-kibibyte pages. They are staged in configuration and applied only at a reboot the owner approves. There is no reboot until the owner says ready.

## Plan and gates

The work proceeds through gates, and any probe failure stops the sequence before the next irreversible step. First, the inventory goes over everything the update could revert or break: portage configuration, world packages, overlays, service units, sysctls, firmware, models, repositories, and browser profiles. Second, the backup automation runs and its snapshot manifest is verified. Third, a chroot proof compile shows the kernel and core set build clean. Fourth, pretend repeats until dependency resolution returns zero blockers and zero slot conflicts. Fifth, the host emerge runs capped with nice, ionice, six make jobs, and a load cap, with a six-gibibyte available-memory floor. Sixth, post-update probes verify services, browser profiles, ROCm version, and the staged kernel before any reboot conversation.

## Backup and restore

`backup-everything.sh` is rerunnable and writes timestamped snapshots with a manifest covering world packages, installed packages, portage configuration, overlays, the full etc tree with shadow excluded, fstab, sysctls, kernel command line and configuration, systemd units with secret values scrubbed to placeholders, browser profiles, a key-file name inventory, a models inventory, and a repositories list with remotes, branches, and dirty state. `restore.sh` defaults to a dry run that prints the full plan and applies nothing. It changes the system only with an explicit apply flag.

Chrome logins are protected as an essential requirement. The browser profiles live in the home directory, the update never touches home, and both profiles are snapshotted with sizes verified against source before the host update starts.

Secrets never enter this repository. No key values, no environment values, no browser profile data, and no etc tarball are published here. Logs are scrubbed and grepped before every push.

## Verification loop

The update is probed, dissected, and re-probed throughout. Pretend repeats until clean. The dependency graph is inspected for the ROCm, Qt, and LLVM chain. Reverse dependencies of anything unmerged are checked. Disk space, swap, and memory headroom are measured each phase. EFI space is checked before a new kernel entry is written, and old kernels are never deleted without the owner. Service liveness for Hermes, lucifermcp, Night Shift, and the LiteLLM proxy is checked before, during, and after. Browser profile sizes are compared before and after. Backup integrity is re-verified before host changes. The GTT parameter arithmetic is rechecked from first principles. No state is called clean without probe evidence.

## Rollback

If anything goes wrong, the restore path is the verified snapshot plus the pre-update configuration backup, replayed through the restore script in dry-run first and apply second. Browser profiles rsync back from the snapshot. The old kernel remains bootable because nothing deletes it, and the reboot that would activate the new kernel and the fluid memory pool happens only on the owner's word.

## Status

Verified on 2026-12-24: backup snapshot taken and manifest checked, browser profiles copied with matching sizes, chroot core set compiled clean, pretend resolution clean at 821 packages with zero blockers after six ROCm keyword acceptances and two USE changes, services listening, GTT arithmetic checked. Unverified at publication: the host emerge completion, the VM boot proof of the proof kernel, post-update service state, and the reboot with fluid memory applied. Those are reported only when their probes pass.
