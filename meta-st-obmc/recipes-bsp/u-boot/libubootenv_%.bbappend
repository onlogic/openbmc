# fw_printenv/fw_setenv provider for STM32MP2. libubootenv replaces the old
# source-built u-boot-fw-utils-stm32mp recipe; the A/B env is now seeded by
# U-Boot's first-boot saveenv (see 0003-Adapt-bootcmd-to-OpenBMC-EMMC.patch).
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "file://fw_env_nor.config"
SRC_URI:append:df-phosphor-mmc = " file://fw_env_mmc.config"

# NOR by default, eMMC under the phosphor-mmc distro feature.
ENV_CONFIG_FILE = "fw_env_nor.config"
ENV_CONFIG_FILE:df-phosphor-mmc = "fw_env_mmc.config"

do_install:append:class-target() {
    # runtime /etc/fw_env.config
    install -d ${D}${sysconfdir}
    install -m 0644 ${UNPACKDIR}/${ENV_CONFIG_FILE} ${D}${sysconfdir}/fw_env.config

    # libubootenv installs to ${bindir}; phosphor scripts expect ${base_sbindir}
    install -d ${D}${base_sbindir}
    ln -sf ${bindir}/fw_printenv ${D}${base_sbindir}/fw_printenv
    ln -sf ${bindir}/fw_setenv  ${D}${base_sbindir}/fw_setenv
}

FILES:${PN}-bin += "${sysconfdir}/fw_env.config ${base_sbindir}/fw_printenv ${base_sbindir}/fw_setenv"
