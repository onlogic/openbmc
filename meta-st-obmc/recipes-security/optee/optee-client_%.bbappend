# optee-client comes from meta-arm; configure to use real eMMC RPMB instead
# of tee-supplicant emulation (default =1)
EXTRA_OECMAKE += "-DRPMB_EMU=0"
