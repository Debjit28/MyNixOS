<div align="center">

# ❄️ MyNixOS

A beautiful, modular, and declarative NixOS configuration powered by **Flakes** and **Flake Parts**.

![NixOS](https://img.shields.io/badge/NixOS-unstable-blue.svg?style=for-the-badge&logo=NixOS&logoColor=white)

</div>

---

## 🌟 Overview

Welcome to my personal NixOS configuration! This repository defines a fully reproducible system state, configured declaratively using modern Nix ecosystem tooling.

By utilizing [`flake-parts`](https://flake.parts) and [`import-tree`](https://github.com/vic/import-tree), the codebase stays highly organized and scalable across multiple machines and custom system features.

## ✨ Features

- **Modern Nix Tooling**: Driven by Flakes, `flake-parts`, and `nix-wrapper-modules` for a sleek module system.
- **Niri Compositor**: Built-in declarative support for the [Niri](https://github.com/YaLTeR/niri) scrollable-tiling Wayland compositor.
- **Modular Design**: Features and host configurations are strictly decoupled, making it effortless to mix and match capabilities.
- **Reproducible**: Pinned inputs in `flake.lock` guarantee the same setup everywhere.

---

## 📂 Architecture

`modules/` holds reusable configuration, `hosts/` composes it per machine, `config/` holds raw application configuration, and `assets/` holds static files.

```text
📦 MyNixOS
 ┣ 📜 flake.nix                      # Entry point: flake-parts + import-tree
 ┣ 📜 flake.lock                     # Pinned inputs
 ┣ 📂 hosts/my-machine              # Machine-specific composition and hardware
 ┃ ┣ 📜 default.nix                 # NixOS configuration output
 ┃ ┣ 📜 configuration.nix           # Module composition for this host
 ┃ ┗ 📜 hardware-configuration.nix  # Generated hardware config
 ┣ 📂 modules
 ┃ ┣ 📜 systems.nix                 # Systems built by flake-parts
 ┃ ┣ 📂 core                        # Boot, users, networking, services
 ┃ ┣ 📂 desktop                     # Niri, Noctalia, greetd, hyprlock, fonts
 ┃ ┣ 📂 apps                        # Packages, shell and editor setup
 ┃ ┗ 📂 hardware                    # Reusable hardware support
 ┣ 📂 config
 ┃ ┣ 📂 noctalia                    # Raw Noctalia settings (config.json)
 ┃ ┣ 📂 hypr                        # Raw Hyprlock config
 ┃ ┗ 📂 regreet                     # ReGreet custom CSS
 ┗ 📂 assets/wallpapers             # Wallpaper used by the login screen; lock uses the live desktop
```

---

## 🚀 Getting Started

### Prerequisites

Ensure that your system is running NixOS and that **Flakes** and the **`nix-command`** experimental features are enabled.

### Deployment

To build and switch to the `myMachine` host configuration, run the following command from the root of this repository:

```bash
sudo nixos-rebuild switch --flake .#myMachine
```

Alternatively, you can test the build without applying it:

```bash
nixos-rebuild build --flake .#myMachine
```

### Wi-Fi hotspot

NetworkManager handles the hotspot; Noctalia does not expose hotspot controls.
Set the password once in a local file (outside Git), then use the commands:

```bash
mkdir -p ~/.config/hotspot
umask 077
printf '%s' 'YOUR_PASSWORD' > ~/.config/hotspot/password

hotspot-start
hotspot-status
hotspot-stop
```

The profile uses `ipv4.method=shared`, so connected clients get NAT/DHCP from NetworkManager.

---

## 🛠️ Built With

- [**NixOS Unstable**](https://github.com/nixos/nixpkgs) - The core operating system branch.
- [**flake-parts**](https://flake.parts/) - For simplified and sane Flake structuring.
- [**import-tree**](https://github.com/vic/import-tree) - Effortless directory-based module importing.
- [**nix-wrapper-modules**](https://github.com/BirdeeHub/nix-wrapper-modules) - Advanced module abstraction options.

<div align="center">
  <i>Stay reproducible.</i>
</div>
