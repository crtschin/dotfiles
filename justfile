style:
  nix develop --command pre-commit run nixfmt-rfc-style --all-files

hm command target:
  NIX_CURL_FLAGS='--user-agent Nix' home-manager {{command}} --flake .#{{target}}

news target: (hm "news" target)
switch target: (hm "switch" target)

os_target := "personal"

# `dry build` and `dry activate` map to nixos-rebuild's dry-* actions.
[positional-arguments]
os command *args:
  #!/usr/bin/env bash
  set -euo pipefail
  action=$1
  shift
  if [[ $action == dry ]]; then
    action="dry-${1:?usage: just os dry <build|activate>}"
    shift
  fi
  exec nixos-rebuild "$action" --sudo --flake .#{{os_target}} "$@"

update *args:
  nix flake update {{args}}

# Install/update the local Helix Steel plugins (cogs) listed in the flake, via forge
install-plugins:
  #!/usr/bin/env bash
  set -euo pipefail
  # eval has handed back an input path that was not in the store yet
  nix flake archive
  for dir in $(nix eval --raw --apply 'ps: toString (builtins.attrValues ps)' .#helixSteelPlugins); do
    echo "==> forge install: $dir"
    (cd "$dir" && forge install)
  done

save:
  git add -u
  git commit -m "Update"
  git push

# load|state qmk/<board>.vil, or udev to grant access
keyboard target action="":
  #!/usr/bin/env bash
  set -euo pipefail
  case {{target}}:{{action}} in
    udev:)
      rules=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#vial)/etc/udev/rules.d/59-vial.rules
      sudo install -m644 "$rules" /etc/udev/rules.d/
      sudo udevadm control --reload
      sudo udevadm trigger
      ;;
    *:load)
      nix run .#keyboard -- load qmk/{{target}}.vil
      ;;
    *:state)
      nix run .#keyboard -- state qmk/{{target}}.vil
      ;;
    *)
      echo "usage: just keyboard <board> load|state, or just keyboard udev" >&2
      exit 1
      ;;
  esac
