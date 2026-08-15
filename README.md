# wireguard.koplugin

Dead simple KOReader plugin to connect to `wireguard` VPNs via `wireproxy`, overcoming Kindles inability to create network interfaces and thus simply using `wg-quick`.

## Setup

- Download this repo into your KOReader `plugins/` directory
- Cross-compile `wireproxy` for your architecture and dump it in the same directory
- Copy `wp.conf.sample` and edit it into `wp.conf` to both:
    - Connect to your VPN (same as Wireguard's `wg.conf`)
    - Define your desired network architecture (see Wireproxy Configurations for more)

Additionally, you will need to configure your companion apps one way or another depending on your network layout.

## Usage

After the plugin is installed, opening KOReader will automatically lift the `wireproxy` service and connect to your VPN. 

Some GUI is planned but, atm, it is just a WIP.


## Wireproxy configurations

Please refer to [windtf/wireproxy](https://github.com/windtf/wireproxy) for full documentation on these. This README lists only config snippets I've found relevant to this KOReader plugin.

### VPN Proxy

Note KOReader only supports HTTP proxies, and `wireproxy` allows only HTTP CONNECT. In `wp.conf`, add:

```
[http]
BindAddress = 127.0.0.1:1080   
```

Then set these proxies at application-level (KOReader). Services on your VPN will be routed automatically and need only be configured using their usual Wireguard addresses.

### TCP tunnelling

In `wp.conf`, add:

```
[TCPClientTunnel]
BindAddress = 127.0.0.1:8080   # This local address at your preferred port...
Target = 144.26.0.1:8123       # ...is going to actually point at this remote service
```

No extra config is needed. Link your services using the `BindAddress` address rather than your VPN's.


## Acknowledgements

- https://github.com/windtf/wireproxy
- https://github.com/jonaolden/tailscale_kual

<!-- ## Third party applications -->

<!-- ### Tome and TomeSync -->

<!-- Personally, I use this plugin to connet to a Tome instance in my homelab, which is not HTTPs-robust. Tome connects to KOReader via its own `tomesync.koplugin` add-on, which uses HTTP POST and PUT methods, which `wireproxy` does not support, hence I use TCP tunnelling. This requires me to modify the server to which the `tomesync.koplugin` points to as the `BindAddress``. --> 
