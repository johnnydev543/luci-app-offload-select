#!/bin/sh
# Install offload-select on an OpenWrt router over SSH.
# Usage: ./install.sh <ssh-host> [zh-tw]
#   zh-tw: also install the Traditional Chinese language pack
set -eu
HOST=${1:?usage: $0 <ssh-host> [zh-tw]}
WANT_LANG=${2:-}
case "$WANT_LANG" in ''|zh-tw) ;; *) echo "unknown language: $WANT_LANG" >&2; exit 2 ;; esac
TOP=$(cd "$(dirname "$0")" && pwd)
cd "$TOP/root"

# copy file by file so that directory owners on the router stay untouched
put() { # mode path
	ssh "$HOST" "mkdir -p '$(dirname "$2")' && cat > '$2.new' && chmod $1 '$2.new' && mv '$2.new' '$2'" < ".$2"
}

FILES="
755:/usr/libexec/offload-select
755:/etc/init.d/offload-select
644:/usr/share/luci/menu.d/luci-app-offload-select.json
644:/usr/share/rpcd/acl.d/luci-app-offload-select.json
644:/www/luci-static/resources/view/offload_select/main.js
"
for f in $FILES; do put "${f%%:*}" "${f#*:}"; done

# keep existing settings on reinstall
if ssh "$HOST" '[ -f /etc/config/offload_select ]'; then
	echo "keeping existing /etc/config/offload_select"
else
	put 644 /etc/config/offload_select
fi

# optional language pack
if [ -n "$WANT_LANG" ]; then
	lmo=/usr/lib/lua/luci/i18n/offload-select.$WANT_LANG.lmo
	ssh "$HOST" "mkdir -p '$(dirname "$lmo")' && cat > '$lmo.new' && chmod 644 '$lmo.new' && mv '$lmo.new' '$lmo'" < "$TOP/i18n/offload-select.$WANT_LANG.lmo"
	FILES="$FILES 644:$lmo"
	ssh -n "$HOST" '[ -n "$(uci -q get luci.languages.zh_tw)" ] || echo "note: LuCI has no zh-tw yet. Install luci-i18n-base-zh-tw to see the translation."'
fi

# keep the plugin across sysupgrade
for f in $FILES /etc/rc.d/S95offload-select; do
	p=${f#*:}
	ssh -n "$HOST" "grep -qxF '$p' /etc/sysupgrade.conf || echo '$p' >> /etc/sysupgrade.conf"
done

ssh -n "$HOST" 'rm -f /tmp/luci-indexcache*; /etc/init.d/rpcd reload; /etc/init.d/offload-select enable; /etc/init.d/offload-select start; /usr/libexec/offload-select status'
