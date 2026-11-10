style:
  find **/*.nix | xargs -I{} nixfmt {}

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
  for dir in $(nix eval --raw --apply 'ps: toString (builtins.attrValues ps)' .#helixSteelPlugins); do
    echo "==> forge install: $dir"
    (cd "$dir" && forge install)
  done

save:
  git add -u
  git commit -m "Update"
  git push
