FILESEXTRAPATHS:prepend := "${THISDIR}/linux-stm32mp:"

# fragment-90: 74 =m->=y flips (was a fork of the 152k-line ST patch)
SRC_URI += "file://fragment-90-obmc-builtin-drivers.config;subdir=fragments/${LINUX_VERSION}"
KERNEL_CONFIG_FRAGMENTS:append = " ${UNPACKDIR}/fragments/${LINUX_VERSION}/fragment-90-obmc-builtin-drivers.config"

SRC_URI += "file://${LINUX_VERSION}/fragment-05-overlay.config;subdir=fragments"
SRC_URI += "file://${LINUX_VERSION}/fragment-06-coredump.config;subdir=fragments"
SRC_URI:class-devupstream += "file://${LINUX_VERSION}/fragment-05-overlay.config;subdir=fragments"
SRC_URI:class-devupstream += "file://${LINUX_VERSION}/fragment-06-coredump.config;subdir=fragments"
KERNEL_CONFIG_FRAGMENTS:append = " ${UNPACKDIR}/fragments/${LINUX_VERSION}/fragment-05-overlay.config"
KERNEL_CONFIG_FRAGMENTS:append = " ${UNPACKDIR}/fragments/${LINUX_VERSION}/fragment-06-coredump.config"
