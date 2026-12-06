#!/system/bin/sh
MODDIR=${0%/*}
# shellcheck source=/dev/null
. "${MODDIR}/common.sh"

# With temporary root this script may be run by an app instead of init.
detach_from_app_cgroup $$

chmod 755 "${MODDIR}"/*.sh "${MODDIR}"/easytier-* 2>/dev/null || true

while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ]; do
    sleep 5
done

if [ -e /sys/power/wake_lock ]; then
    echo "PowerManagerService.noSuspend" > /sys/power/wake_lock 2>/dev/null || true
else
    log_msg "legacy /sys/power/wake_lock is unavailable; keep-alive relies on oom_score_adj"
fi
update_module_description "启动中 | $(redir_status)"
sleep 3

rotate_log

if [ -f "${START_ON_BOOT_FILE}" ]; then
    # Best effort only. The WebUI switch / control.sh is the primary entry
    # point for the keep-alive chain, because this device may never reboot.
    ensure_guard_chain
else
    touch "${CORE_DISABLE_FILE}"
    log_msg "boot startup disabled; not starting core guard"
    update_module_description "开机启动已关闭 | $(redir_status)"
fi

# One hotspot watcher is enough; earlier versions leaked one per service start.
if command -v pgrep >/dev/null 2>&1 && pgrep -f "${MODDIR}/hotspot_iprule.sh add" >/dev/null 2>&1; then
    log_msg "hotspot watcher already running; not starting another"
else
    "${MODDIR}/hotspot_iprule.sh" add &
fi
