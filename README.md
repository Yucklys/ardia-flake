# ardia-flake

Nix package for [Ardia](https://ardia.dev), built from upstream's Linux
release tarball. A scheduled workflow checks for a new release every six
hours, builds it, and commits the bump; it also refreshes `nixpkgs`.

Two channels are tracked, each pinned to the newest upstream release that
carries `Ardia-*-linux-x64.tar.xz`:

| Package         | Channel                                    |
| --------------- | ------------------------------------------ |
| `ardia-stable`  | newest non-prerelease                      |
| `ardia-nightly` | newest `v*` prerelease (engine builds skipped) |

`ardia` and `default` are `ardia-stable`.

## Use

```nix
inputs.ardia.url = "github:Yucklys/ardia-flake";
# then: inputs.ardia.packages.x86_64-linux.ardia-stable
#   or: inputs.ardia.packages.x86_64-linux.ardia-nightly
# or:   nixpkgs.overlays = [ inputs.ardia.overlays.default ];
#       (provides pkgs.ardia-stable, pkgs.ardia-nightly, pkgs.ardia)
```

```sh
nix run github:Yucklys/ardia-flake                # stable
nix run github:Yucklys/ardia-flake#ardia-nightly
```

## Sandbox

The store cannot hold a setuid helper, so Chromium needs unprivileged user
namespaces. NixOS allows them. Ubuntu 23.10+ restricts them through AppArmor;
grant them to every Ardia store path with:

```
abi <abi/4.0>,
include <tunables/global>

profile ardia-nix /nix/store/*-ardia-*/lib/ardia/chrome flags=(unconfined) {
  userns,
}
```

saved as `/etc/apparmor.d/ardia-nix` and loaded with
`sudo apparmor_parser -r /etc/apparmor.d/ardia-nix`.

## Update by hand

```sh
./update.sh        # rewrites sources.json, prints `<channel> <version>` per bump
nix build .#ardia-stable .#ardia-nightly
```
