FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# SWIG 4.3 fixup patch needs xxd.
DEPENDS += "xxd-native"

SRC_URI += "file://0002-Fixup-SWIG-4.3-API-changed.patch"
SRC_URI:append:df-phosphor-mmc = " file://0003-Adapt-bootcmd-to-OpenBMC-EMMC.patch"

# Deploy the raw u-boot.bin (v25.06.11 deploys only ELF/signed). Mirrors
# export_binaries' suffix logic so the name matches UBOOT_SUFFIX. 
do_deploy:append() {
    if [ -n "${UBOOT_CONFIG}" ]; then
        unset i j
        for config in ${UBOOT_MACHINE}; do
            i=$(expr $i + 1)
            uboot_devicetree=$(echo ${UBOOT_DEVICETREE} | cut -d',' -f${i})
            for type in ${UBOOT_CONFIG}; do
                j=$(expr $j + 1)
                if [ $j -eq $i ]; then
                    type_suffix=$(echo ${type} | cut -d'_' -f1)
                    for devicetree in ${uboot_devicetree}; do
                        soc_suffix=""
                        if [ -n "${STM32MP_SOC_NAME}" ]; then
                            for soc in ${STM32MP_SOC_NAME}; do
                                [ "$(echo ${devicetree} | grep -c ${soc})" -eq 1 ] && soc_suffix="-${soc}"
                            done
                        fi
                        install -m 644 ${B}/${config}/u-boot.bin \
                            ${DEPLOYDIR}/u-boot${soc_suffix}-${type_suffix}.bin
                    done
                fi
            done
            unset j
        done
    fi
}
