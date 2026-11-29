# luci-app-offload-select

Choose which OpenWrt networks use flow offloading, from a LuCI page.

OpenWrt's firewall has one global switch for software and hardware flow
offloading. This plugin uses its own firewall4 rule instead, which offloads the
traffic of all networks except the ones you select.

## Why you might need it

An offloaded connection keeps the bridge port it was created with. When a Wi-Fi
client roams between the router's own radio and an access point wired to a LAN
port, traffic towards the client can keep going to the old port. The connection
then stalls until the application gives up and reconnects, so pages, images or
video stop loading for a while after the roam.

Excluding the network that carries roaming clients avoids this, while other
networks, such as servers and wired devices, stay accelerated.

A fix was merged into the OpenWrt main branch in October 2026
([openwrt/openwrt#26089](https://github.com/openwrt/openwrt/pull/26089)). If your
release includes it, you may not need this plugin.

## Features

- LuCI page under **Network → Offload Select**
- Select the networks that are not offloaded
- Turn hardware offloading on or off, and choose the flowtable devices
- Status box with the last apply result, offloaded connection counts and the
  loaded rules
- Runs `fw4 check` before loading new rules and restores the previous ones if
  something fails
- Removes its own rules while the built-in firewall offload is enabled
- Optional Traditional Chinese translation

## Requirements

- OpenWrt with firewall4 (nftables) and LuCI
- SSH access as root from a computer with `sh` and `ssh`, to run the installer
- Tested only on OpenWrt 25.12.4 on a GL.iNet GL-MT6000 (MediaTek Filogic).
  Other releases and devices are untested.

## Installation

1. Get the source:

   ```bash
   git clone https://github.com/johnnydev543/luci-app-offload-select.git
   cd luci-app-offload-select
   ```

2. **Edit `root/etc/config/offload_select` to match your router.** The shipped
   file is an example: it excludes a network named `home` and uses the devices
   `eth1` and `lan1` to `lan5`.

3. In LuCI, open **Network → Firewall** and set **Flow offloading type** to
   **None**.

4. Run the installer with your router's SSH address:

   ```bash
   ./install.sh root@192.168.1.1
   ```

The installer prints the status when it is done. If a configured network or
device does not exist, the status shows the error and the firewall rules are not
changed. Correct the settings in `/etc/config/offload_select` on the router, then
run `/etc/init.d/offload-select reload` there.

Running the installer again updates the plugin and keeps the settings already on
the router. If the menu entry does not appear, log out of LuCI and log in again.

## Settings

Change them on the LuCI page, then press **Save & Apply**.

| Setting | UCI option | Meaning |
|---|---|---|
| Enable | `enabled` | When off, nothing is offloaded |
| Hardware offloading | `hw` | When off, only software offloading is used |
| Excluded networks | `exclude` (list) | Network interfaces whose traffic is not offloaded |
| Flowtable devices | `device` (list) | Normally the WAN and wired ports, no Wi-Fi or bridge devices |

To check the result from a terminal:

```bash
ssh root@192.168.1.1 /usr/libexec/offload-select status
```

## How it works

`/usr/libexec/offload-select` reads `/etc/config/offload_select` and writes
`/etc/nftables.d/20-offload-select.nft`, which firewall4 loads into its table.
With one excluded network on `br-lan.5`, the file contains:

```
flowtable ft_select {
	hook ingress priority filter;
	devices = { "eth1", "lan1", "lan2" };
	counter;
	flags offload;
}

chain forward_offload_select {
	type filter hook forward priority filter + 1; policy accept;
	iifname != { "br-lan.5" } oifname != { "br-lan.5" } meta l4proto { tcp, udp } flow add @ft_select
}
```

The rules are generated again when the plugin, firewall or network configuration
changes.

## Limitations

- Exclusion works per network interface, not per client.
- Excluded traffic is not offloaded in software or in hardware, so it uses more
  CPU and its maximum throughput may be lower.
- Clients in networks that are still offloaded can hit the same stall if they
  move between ports.
- This is not a packaged apk. The installer copies the files and lists them in
  `/etc/sysupgrade.conf`. After a major upgrade, check that the page still works.

## Translation

The plugin is in English. To also install the Traditional Chinese catalog:

```bash
./install.sh root@192.168.1.1 zh-tw
```

LuCI shows Chinese only when `luci-i18n-base-zh-tw` is installed on the router.
The text in the status box comes from the shell script and stays in English.

After editing `po/zh_Hant/offload-select.po`, rebuild the catalog:

```bash
python3 tools/po2lmo.py po/zh_Hant/offload-select.po i18n/offload-select.zh-tw.lmo
```

## Uninstall

```bash
./uninstall.sh root@192.168.1.1
```

The last generated rules stay active. To remove them too:

```bash
ssh root@192.168.1.1 'rm /etc/nftables.d/20-offload-select.nft && /etc/init.d/firewall restart'
```
