+++
date = '2025-10-25T10:38:46-07:00'
draft = false
title = 'Jellyfin Proxy'
+++

# Running a JellyFin Proxy with NixOS, a Raspberry PI, and Tailscale

## Problem

I want to access my JellyFin server from anywhere, here is how I achieved this using NixOS, a Raspberry PI (RPI) and Tailscale.

## Background

At home I run a NAS with JellyFin to watch my own media. Previously I had used Plex but I decided to make the change to JellyFin after several frustrations with Plex.

Plex had a service for easily connecting to your home Plex server from anywhere, called "Plex Remote Access". I frequently used this feature while traveling.

Switching to JellyFin was also an opportune time to harden the security of my NAS. Instead of "opening my Plex server to the world", I wanted to use Wireguard as the entry point to my NAS.

Tailscale seemed like a great fit, as I had already adopted Tailscale to connect to my NAS remotely, after disabling Synology QuickConnect due to similar concerns. 

## Setting up the Raspberry PI (RPI)

After ordering a RPI Model 4 B, I decided to run NixOS instead of Raspbian. I use a RPI because they cheap-ish, and easy to work with. Eventually I'd like to find a smaller device / micro controller for this project but this serves as a great start.

The choice of NixOS may be uncommon, so I want to share my reasoning:

* I already use NixOS on my desktop and my laptop, so I have at least some familiarity.
* At work I maintain a cluster of RPIs that are running NixOS, so I was already familiar with this approach. 
* NixOS is declarative and the whole OS is defined as code.
  * This makes maintenance easy, since updates or modifications is well defined in code.
  * I know exactly what's on the RPIs
    * In a low touch project like this, it's hard to remember the changes I make, so a mutable system would prevent me from reproducing my work on any future RPIs.

### Defining the RPI NixOS Flake

I extended my existing NixOS flake to include a definition for the RPI that will run my JellyFin proxy.

```nix
rpi = nixpkgs.lib.nixosSystem {
  system = "aarch64-linux"; # RPI is a 64 bit ARM system
  specialArgs = {
    hostname = "rpi"; # Pass the host name to rpi.nix. This lets us create multiple RPI proxy devices.
  };
  modules = [
    ./systems/rpi/rpi.nix # RPI specific configurations.
    .. 
  ];
};

```

You can find the complete flake on my [GitHub](https://github.com/clundin55/NixOS/blob/master/flake.nix#L64).

### RPI Nix Config

With the RPI added as a target to the flake, I defined the RPI config. Here are the highlights:

```nix
# Define a Systemd service to open an SSH tunnel to the NAS.
# This allows other devices to connect to JellyFin through the RPI.
systemd.services.jellyfin = {
  enable = true;
  description = "Jellyfin ssh gateway";
  after = [ "sshd.target" ];
  wantedBy = [ "multi-user.target" ];

  serviceConfig = {
    Type = "simple";
    ExecStart = "${pkgs.openssh}/bin/ssh -v jellyfin-proxy";
    Restart = "on-failure";
    RestartSec = "15s";
  };
};

# Add tailscale service so RPI can connect to NAS from anywhere.
services.tailscale.enable = true;

# Allow other devices to connect to the JellyFin port
networking.firewall = {
  enable = true;
  allowedTCPPorts = [
    22 # SSH port
    8096
  ];
};

# Enable SSH. We will use a Gateway port to allow other devices to use the 
services.openssh.enable = true;
services.openssh.settings.GatewayPorts = "yes";

```

You can find the complete config on my [GitHub](https://github.com/clundin55/NixOS/blob/master/systems/rpi/rpi.nix).

## Configuring an SSH tunnel

```
Host jellyfin-proxy
  HostName $TAILSCALE_IP_OF_JELLYFIN_MACHINE
  User $YOUR_USER
  LocalForward 8096 127.0.0.1:8096 # Forward Jellyfin port over SSH
  SessionType none
  GatewayPorts yes # Allow other devices to access Jellyfin
  ServerAliveInterval 240 # Keep SSH connection alive
```


## Authenticating Tailscale





