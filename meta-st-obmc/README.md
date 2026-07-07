# meta-st-obmc

OpenBMC integration overlay for the STMicroelectronics **meta-st-stm32mp** BSP.

This layer is the "glue" that turns the upstream ST BSP into an OpenBMC-capable
BSP. It replaces the previous arrangement, where the BSP + OpenBMC integration
edits were conflated into the meta layers of OpenBMC and `meta-st` which was a 
direct copy of `meta-st-stm32mp`. The goal is a (mostly) clean upstream `openbmc`,
a clean upstream `meta-st-stm32mp` BSP, and this thin overlay on top.

## How board layers consume this

Add to `BBLAYERS` in your board's `bblayers.conf.sample`, after `meta-st`
(the BSP) and `meta-phosphor`:

```
##OEROOT##/meta-arm/meta-arm-toolchain   # provides optee-client/test (meta-arm dep)
##OEROOT##/meta-arm/meta-arm              # OP-TEE client/test/examples upstream
##OEROOT##/meta-st-stm32mp                # forked BSP (v25.06.11 + compat-shims branch)
##OEROOT##/meta-st-obmc                   # this overlay
... your board layer(s) ...
```


In the board machine `.conf`, after the upstream ST machine includes:

```
require conf/machine/include/obmc-st-bsp.inc
```

## Baseline

- **BSP baseline:** `meta-st-stm32mp` tag `openstlinux-6.6-yocto-scarthgap-mpu-v25.06.11`
- **Yocto series of the build:** walnascar (OpenBMC's poky). The BSP tag is
  scarthgap-era but was updated to support walnascar.

## Design principle: overlay, don't fork

Most of the "destructive" diffs, against either the upstream `meta-st-stm32mp` (`meta-st` in https://github.com/STMicroelectronics/openbmc) or `meta-phosphor`, modified files directly in those layers, meaning OpenBMC support for STM32MP2 chips was entirely entangled with both layers and would be difficult to maintain. In this layer we disable or modify any recipes in base layers to ensure they can continue to be updated, possibly requiring updates to this overlay, but can be done independently. These modifications take the form of:

1. `.bbappend` (variable reassignment, `:append`/`:remove`, `SRC_URI +=`, task appends) - preferred; wins by `BBFILE_PRIORITY`, order-independent.
2. A machine include (`conf/machine/include/obmc-st-bsp.inc`) that board configs `require`.
3. Full-file shadow via `BBPATH` — last resort (re-introduces drift); needs this layer earlier in `BBLAYERS`.

## What this layer contains

| Path | Purpose | Mechanism |
|------|---------|-----------|
| `conf/machine/include/obmc-st-bsp.inc` | Functional machine-level deltas (partition layout, u-boot-fw-utils provider, TF-A debug wrapper off) | machine include, board `require`s it |
| `recipes-bsp/u-boot/u-boot-stm32mp_2023.10.bbappend` + `files/` | OpenBMC U-Boot patches (SWIG fix, eMMC bootcmd + first-boot env seed), deploy `u-boot.bin` | bbappend |
| `recipes-bsp/u-boot/libubootenv_%.bbappend` + `files/fw_env_{mmc,nor}.config` | `/etc/fw_env.config` for the eMMC u-boot-env partition + `${base_sbindir}` symlinks; libubootenv is the `u-boot-fw-utils` provider | bbappend |
| `recipes-kernel/linux/linux-stm32mp_%.bbappend` | OpenBMC kernel config fragments (90 built-in drivers, 05 overlayfs, 06 coredump) | bbappend (the `WORKDIR`→`UNPACKDIR` shims moved to the BSP fork's compat-shims commit) |
| `recipes-phosphor/flash/phosphor-software-manager_%.bbappend` + patch | Don't let the BMC updater rewrite U-Boot SPL | bbappend (moved verbatim) |
| `classes/image_types_phosphor_st.bbclass` | Phosphor image-types variant adding the `mmc-ext4-tar` eMMC code-update image | new class (extracted from the forked meta-phosphor) |

## meta-phosphor changes extracted here

[ST Micro's OpenBMC fork](https://github.com/STMicroelectronics/openbmc) edited the `meta-phosphor` layer directly (2 files, all in commit `5209349a7a`). Both are moved here so **meta-phosphor reverts to clean upstream**:

- `classes/image_types_phosphor_st.bbclass` — now lives in this layer's `classes/`.
- The `phosphor-base.inc` edit that routed stm32mp2 to that class is replaced by the `IMAGE_CLASSES:remove/append:stm32mp2common` lines in `obmc-st-bsp.inc`.

CAVEAT: `image_types_phosphor_st.bbclass` is a ~760-line near-copy of upstream
`image_types_phosphor.bbclass` with a small STM32MP delta (`mmc-ext4-tar` +
`do_generate_ext4_tar`, FIT inherit, u-boot deploy paths). It will drift as the
upstream class evolves — re-sync it on BSP/phosphor bumps, or better, upstream the
`mmc-ext4-tar` support so this copy can be dropped. This is also a candidate for a cleaner integration pass.

## Fork-added content relocated here (recipes upstream v25.06.11 does not have)

These existed only in the fork's `meta-st` (not in upstream), so they were copied in verbatim rather than expressed as overrides:

- **`recipes-bsp/u-boot/u-boot-fw-utils-stm32mp_2023.10.bb`** — REMOVED. This was a full-copy recipe that rebuilt `fw_printenv/setenv` from the ST U-Boot tree solely so the tools carried the A/B boot env as their compiled-in default. That intent is now met by having **U-Boot itself** seed a complete, valid env on first boot (`0003-Adapt-bootcmd-to-OpenBMC-EMMC.patch`), which lets us use poky's **libubootenv** as the `u-boot-fw-utils` provider. The `fw_env_{mmc,nor}.config` files stay under `recipes-bsp/u-boot/files/` and are now installed by `libubootenv_%.bbappend`.
- **`recipes-security/optee/optee-stm32mp-addons_4.0.0.bb`** — ST-specific OP-TEE TAs (`STMicroelectronics/optee-stm32mp-addons`), not in meta-arm; kept here. `DEPENDS` on `optee-client`.
  - `optee-client`, `optee-test`, `optee-examples` are **NOT** kept here — they come from **meta-arm** (openbmc vendored versions). This layer only adds `optee-client_%.bbappend` (`-DRPMB_EMU=0`, real hardware RPMB).
- **`recipes-extended/libb64/`**, **`recipes-devtool/{python,rpm}/`** — build-support recipe + bbappends.
- **`recipes-kernel/linux/linux-stm32mp/6.6/fragment-0{5,6}-*.config`** — overlayfs + coredump kernel fragments, wired into `linux-stm32mp_%.bbappend`.

## Reference board layers (relocated from `meta-st/meta-evb-stm32mp257f-*`)

`meta-evb-stm32mp257f-ev1/` and `meta-evb-stm32mp257f-dk/` are nested BSP-vendor
board layers (LED/USB-PD/eMMC kernel patches, phosphor bbappends, `packagegroup-obmc-st-apps`).
They have their own `conf/layer.conf` (collections `evb-stm32mp257f-{ev1,dk}`) and
are added to `BBLAYERS` independently. The parent-level `conf/machine/evb-stm32mp257f-*.conf`
and `wic/*.wks.in` were relocated alongside them.

## Adopt upstream (deliberately NOT overridden)

These fork files were **stale at v24.11.06**; rebasing on v25.06.11 supersedes them, so we intentionally use the upstream versions:

- `classes/{archiver_stm32mp_clean,fip-utils-stm32mp,flashlayout-stm32mp,sign-stm32mp,st-partitions-image}.bbclass`
- `conf/machine/include/st-machine-flashlayout-deleteall-stm32mp.inc`
- `recipes-bsp/fip-stm32mp/fip-stm32mp.bb`, `recipes-bsp/trusted-firmware-a/tf-a-stm32mp-{archiver,config}.inc`

And these were edited but only with **inert board/feature trimming**, so upstream v25.06.11 (which is newer) is adopted as-is:

- `recipes-bsp/trusted-firmware-a/tf-a-stm32mp.inc` (dropped mp13/mp15/m33td — we don't build them; debug-wrapper toggle is in `obmc-st-bsp.inc`)
- `conf/machine/include/st-machine-{features,storage-device,extlinux-config}-stm32mp.inc` and the trimmed parts of `st-machine-common-stm32mp.inc`
- `recipes-st/images/st-image-bootfs{,-efi}.bb` (only dropped the splashscreen package, which is feature-guarded)

## Maintenance: likely update candidates on version bumps

Everything in this layer is a delta against *specific* upstream state, so every
file here is a bump candidate in principle. The lists below rank them by how
likely they are to actually need attention, and why. General rule: the more a
file *duplicates* upstream content (fork-copy > full recipe > task append >
variable override), the more it drifts.

### When bumping `meta-st-stm32mp` (BSP tag)

Roughly in descending order of likelihood:

1. **The BSP fork's own commits** (not in this layer, but part of the same
   delta): the compat-shims commit (`LAYERSERIES_COMPAT` + `WORKDIR`→`UNPACKDIR`
   fixes) and the extlinuxconf None-guard must be **rebased onto the new tag**.
2. **`conf/layer.conf` — the `BBMASK` list.** Every masked path encodes an
   assumption about the upstream tree: recipes that parse-fail on the current
   Yocto series (`S = "${WORKDIR}"`), dangling bbappends, ST partition images,
   the broken gdb/busybox bbappends. On a bump, re-check each mask.
3. **`conf/machine/include/obmc-st-bsp.inc`.** Pure variable-level overrides,
   but each line assumes a specific upstream default *and assignment strength*
   (each is documented in-file).
4. **`recipes-bsp/u-boot/` — everything.** Highest-touch area:
   - The `u-boot-stm32mp` and `u-boot-tools-stm32mp` bbappends are
     **version-pinned by filename** (`_2023.10`); a U-Boot version bump in the
     BSP silently breaks the bbappend association. Rename + re-verify.
   - `u-boot-stm32mp_2023.10.bbappend`'s `do_deploy:append` **mirrors the
     internals of `export_binaries`** in the BSP's `u-boot-stm32mp.inc`
     (config/type/devicetree index pairing, `soc_suffix`/`type_suffix`
     derivation). If ST restructures that function or its naming, the mirror
     must be re-synced — the acceptance check is that
     `deploy/images/<machine>/u-boot/u-boot-${UBOOT_SUFFIX}` exists and matches
     what `image_types_phosphor_st.bbclass` reads.
5. **`recipes-kernel/linux/linux-stm32mp_%.bbappend` + fragments.** The
   fragment files live under a **kernel-version directory** (`6.6/`) and unpack
   paths assume the BSP's `fragments/${LINUX_VERSION}` layout; a kernel bump
   moves both. The "fragment-90 applied last so `=y` wins" assumption depends on
   the BSP's `merge_config.sh` in-list-order merge — re-verify the 74 symbols in
   the built `.config` after any kernel/BSP bump.
6. **`recipes-security/optee/optee-stm32mp-addons_4.0.0.bb`** — version-pinned
   against the BSP's optee-os 4.0; bump in lockstep with the BSP's OP-TEE.
7. **Board sub-layers `meta-evb-stm32mp257f-*`** — relocated copies of ST's
   reference-board layers; if the BSP tag updates its board content
   (`conf/machine/`, wic, kernel patches), these copies drift.

### When bumping OpenBMC (`openbmc` submodule: poky/meta, meta-phosphor, meta-arm)

1. **`classes/image_types_phosphor_st.bbclass`** — the #1 candidate. A ~760-line
   fork-copy of meta-phosphor's `image_types_phosphor.bbclass` with a small
   delta (`mmc-ext4-tar`/`do_generate_ext4_tar`, FIT inherit, ST u-boot deploy
   paths). **Re-diff against the upstream class on every meta-phosphor bump**
   and re-apply the delta; long-term, upstream the `mmc-ext4-tar` support so
   this copy can be deleted.
2. **`recipes-phosphor/flash/phosphor-software-manager_%.bbappend` + patch** —
   a source patch against phosphor-software-manager; breaks when upstream
   refactors the updater. Re-test the "don't rewrite SPL" behaviour after bumps.
3. **`KERNEL_ALT_IMAGETYPE:remove "vmlinux"` in `obmc-st-bsp.inc`** — exists
   because meta-phosphor's `obmc-bsp-common.inc` sets
   `KERNEL_IMAGETYPES ?= "fitImage vmlinux"` and kernel.bbclass merges the two;
   if either side changes, revisit (symptom: duplicate `kernel-image-vmlinux`
   in `PACKAGES`, or a missing vmlinux package).
