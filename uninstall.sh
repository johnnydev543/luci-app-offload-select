#!/bin/sh
# Remove the plugin. The last generated rules stay active.
# Usage: ./uninstall.sh <ssh-host>
set -eu
HOST=${1:?usage: $0 <ssh-host>}

ssh "$HOST" 'sh -s' <<'EOF'
/etc/init.d/offload-select stop 2>/dev/null
/etc/init.d/offload-select disable 2>/dev/null
rm -f /usr/libexec/offload-select /etc/init.d/offload-select /etc/config/offload_select \
	/usr/share/luci/menu.d/luci-app-offload-select.json \
	/usr/share/rpcd/acl.d/luci-app-offload-select.json \
	/usr/lib/lua/luci/i18n/offload-select.*.lmo
rm -rf /www/luci-static/resources/view/offload_select
sed -i '/offload.select/d; /offload_select/d' /etc/sysupgrade.conf
rm -f /tmp/luci-indexcache*
/etc/init.d/rpcd reload
echo "removed. Rules still active: /etc/nftables.d/20-offload-select.nft"
echo "to drop them: rm it, then 'nft delete table inet fw4 && /etc/init.d/firewall start'"
EOF
