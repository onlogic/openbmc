# obmc-st-bsp.inc — functional machine-level BSP overrides for OpenBMC on STM32MP2.
# `require` from a board machine .conf AFTER the upstream ST machine includes.
# Per-override rationale is in README.md ("Machine includes").

PREFERRED_PROVIDER_u-boot-fw-utils ?= "libubootenv"
SIGN_COPRO_ENABLE = "0"
TF_A_ENABLE_DEBUG_WRAPPER = "0"

# Drop debug-tools that break on walnascar (WORKDIR/UNPACKDIR); openocd/wrapper left in.
EXTRA_IMAGEDEPENDS:remove = "sdcard-raw-tools-native"
EXTRA_IMAGEDEPENDS:remove = "gdb-cross-${TARGET_ARCH}"

# Disable ST partitions not used in OpenBMC
ST_BOOTFS   = "0"
ST_VENDORFS = "0"
ST_USERFS   = "0"

# Upstream default is TARGET_VENDOR-conditional; pin to the image basename.
STM32MP_ROOTFS_IMAGE = "${IMAGE_BASENAME}"

# Drop vmlinux token: meta-phosphor already sets it, double-add fails packages QA.
KERNEL_ALT_IMAGETYPE:remove = "vmlinux"

# Use the ST variant (adds mmc-ext4-tar)
IMAGE_CLASSES:remove:stm32mp2common = "image_types_phosphor"
IMAGE_CLASSES:append:stm32mp2common = " image_types_phosphor_st phosphor-rootfs-postcommands"
