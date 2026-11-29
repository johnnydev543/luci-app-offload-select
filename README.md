# luci-app-offload-select

Flow offloading in OpenWrt (firewall4) for all networks except selected ones.
Reason: an offloaded connection keeps its old bridge port, so it stalls when a
phone roams between the router's Wi-Fi and a wired access point.

## Install and remove

```bash
./install.sh flint2
```

```bash
./uninstall.sh flint2
```

LuCI page: Network -> Offload Select. Change settings, then Save & Apply.

## Language

The plugin is in English. A Traditional Chinese pack is optional:

```bash
./install.sh flint2 zh-tw
```

LuCI only offers Chinese when `luci-i18n-base-zh-tw` is installed on the router.
The text in the status box comes from the shell script and stays in English.

After editing `po/zh_Hant/offload-select.po`, rebuild the catalog:

```bash
python3 tools/po2lmo.py po/zh_Hant/offload-select.po i18n/offload-select.zh-tw.lmo
```

## How it works

- Settings are stored in `/etc/config/offload_select`.
- `/usr/libexec/offload-select apply` generates `/etc/nftables.d/20-offload-select.nft`,
  runs `fw4 check` first and restores the previous rules if it fails.
- While the built-in firewall offload is on, the plugin removes its own rules
  (the built-in setting wins).
- Exclusion matches the ingress and egress device of a network. Excluded traffic
  is not offloaded in software or in hardware.
- The installer adds the files to `/etc/sysupgrade.conf`. After a major upgrade,
  check that the page still opens.

This is not a packaged OpenWrt apk. Made on OpenWrt 25.12.4, GL-MT6000.
