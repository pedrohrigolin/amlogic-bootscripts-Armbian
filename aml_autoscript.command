echo "=== [aml_autoscript] Applying U-Boot environment (android-friendly) ==="

setenv start_autoscript 'if mmcinfo; then run start_mmc_autoscript; fi; if usb start; then run start_usb_autoscript; fi; run start_emmc_autoscript'

setenv start_emmc_autoscript 'if fatload mmc 1 1020000 emmc_autoscript; then setenv devtype "mmc"; setenv devnum 1; autoscr 1020000; fi;'

setenv start_mmc_autoscript 'if fatload mmc 0 1020000 s905_autoscript; then setenv devtype "mmc"; setenv devnum 0; autoscr 1020000; fi;'

setenv start_usb_autoscript 'for usbdev in 0 1 2 3; do if fatload usb ${usbdev} 1020000 s905_autoscript; then setenv devtype "usb"; setenv devnum ${usbdev}; autoscr 1020000; fi; done'

if test "${bootcmd_orig}" = ""; then
	if test "${bootcmd}" != "run start_autoscript"; then
		setenv bootcmd_orig "${bootcmd}"
	fi
fi
setenv bootcmd 'run start_autoscript; run bootcmd_orig'
setenv bootdelay 1

setenv upgrade_step 2

saveenv

run start_autoscript

# Recompile with:
# mkimage -C none -A arm -T script -d aml_autoscript.command aml_autoscript
