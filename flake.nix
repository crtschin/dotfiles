{
  inputs = {
    nixpkgs = {
      # url = "github:NixOS/nixpkgs?ref=7b9135d3ae24bf15ca0fac57f4114c99e28bec3b";
      url = "github:NixOS/nixpkgs/nixpkgs-unstable";
      # url = "flake:nixpkgs/nixos-26.11";
    };

    # Only a follows target, so dependents share one lock entry.
    flake-utils = {
      url = "github:numtide/flake-utils";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # UTIL

    # No nixpkgs follows. Its own pin is what cache.nixos.org has built.
    nix = {
      url = "github:NixOS/nix/latest-release";
    };

    nixgl = {
      url = "github:guibou/nixGL";
      inputs.flake-utils.follows = "flake-utils";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tuicr = {
      url = "github:agavra/tuicr";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.utils.follows = "flake-utils";
    };

    # RICE

    nix-rice = {
      url = "github:bertof/nix-rice?ref=dddd03ed3c5e05c728b0df985f7af905b002f588";
      inputs.nixpkgs-lib.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
      inputs.pre-commit-hooks.follows = "git-hooks";
    };

    gruvbox-tmTheme = {
      url = "github:subnut/gruvbox-tmTheme";
      flake = false;
    };

    wofi-themes = {
      url = "github:joao-vitor-sr/wofi-themes-collection/540e247819fbf8116d73e4fd2e4b481a25d81353";
      flake = false;
    };

    # EDITOR

    tree-sitter-haskell-contrib = {
      # url = "path:/home/crtschin/personal/tree-sitter-haskell-contrib";
      # url = "github:crtschin/tree-sitter-haskell-contrib/crtschin/next";
      url = "github:crtschin/tree-sitter-haskell-contrib";
      flake = true;
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.utils.follows = "flake-utils";
    };

    tree-sitter-haskell = {
      url = "github:crtschin/tree-sitter-haskell/crtschin/scratch";
      flake = false;
    };

    treehouse = {
      url = "git+file:///home/crtschin/personal/treehouse";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
      inputs.coreviewer.follows = "coreviewer";
    };

    coreviewer = {
      url = "git+ssh://git@github.com/crtschin/coreviewer";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
      inputs.git-hooks.follows = "git-hooks";
    };

    helix = {
      url = "github:helix-editor/helix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helix-crtschin = {
      url = "github:crtschin/helix?ref=crts/scratch-with-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.follows = "helix/rust-overlay";
    };

    steel = {
      url = "github:mattwparas/steel";
      flake = true;
      inputs.nixpkgs.follows = "nixpkgs";
    };
    awesome-neovim-plugins = {
      url = "github:m15a/flake-awesome-neovim-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # KEYBOARD

    vial-gui = {
      url = "github:vial-kb/vial-gui";
      flake = false;
    };

    # PRIVATE
    private = {
      url = "git+ssh://git@github.com/crtschin/privatefiles";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
      inputs.yard.follows = "yard";
    };

    yard = {
      url = "git+file:///home/crtschin/personal/yard?ref=master";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.steel.follows = "private/steel";
    };
  };
  outputs =
    {
      git-hooks,
      nixpkgs,
      home-manager,
      private,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      # Not legacyPackages. Its own `lib.extend` overlay would follow the module
      # overlays and drop the `lib.nix-rice` that nix-rice merges in.
      pkgs = import nixpkgs { inherit system; };

      pythonEnv = pkgs.python3.withPackages (ps: [ ps.click ]);

      # Ships forge, the cog installer `just install-plugins` drives.
      steelPkg = inputs.steel.packages.${system}.steel.overrideAttrs (old: {
        env = old.env // {
          CARGO_PROFILE_RELEASE_LTO = "thin";
          CARGO_PROFILE_RELEASE_DEBUG = "false";
        };
      });

      # The hook's pyright must resolve third-party imports, so wrap it with
      # pythonEnv on PATH. pass_filenames = false types the whole
      # pyrightconfig.json scope.
      pyright-typecheck = pkgs.writeShellApplication {
        name = "pyright-typecheck";
        runtimeInputs = [
          pkgs.pyright
          pythonEnv
        ];
        text = "pyright";
      };

      # Formatting, lint and type hooks. `nix develop` installs them into
      # .git/hooks and `nix flake check` enforces them. Neither shell nor Python
      # tests are gated here. writeShellApplication already shellchecks the .sh
      # scripts at build time, and there are no Python tests yet.
      pre-commit-check = git-hooks.lib.${system}.run {
        src = ./.;
        hooks = {
          nixfmt-rfc-style = {
            enable = true;
            # pkgs.nixfmt-rfc-style is a deprecated alias for this attr.
            package = pkgs.nixfmt;
          };
          deadnix = {
            enable = true;
            # Generated by nixos-generate-config.
            excludes = [ "^personal/hardware-configuration\\.nix$" ];
          };
          statix = {
            enable = true;
            # On commit the hook scans the live tree, not just tracked files.
            settings.ignore = [
              ".direnv"
              "qmk/qmk_firmware"
            ];
          };
          ruff.enable = true;
          ruff-format.enable = true;
          pyright-typecheck = {
            enable = true;
            name = "pyright";
            entry = pkgs.lib.getExe pyright-typecheck;
            language = "system";
            files = "^(home/modules/scripts/.*\\.py|qmk/(keyboard\\.py|stubs/.*\\.pyi))$";
            pass_filenames = false;
          };
          cornix-layout = {
            enable = true;
            name = "cornix layout in README";
            entry = "${pkgs.lib.getExe' pythonEnv "python"} qmk/keyboard.py readme qmk/cornix.vil qmk/README.md --check";
            language = "system";
            files = "^qmk/(cornix\\.vil|README\\.md|keyboard\\.py)$";
            pass_filenames = false;
          };
        };
      };

      keyboard = pkgs.writeShellApplication {
        name = "keyboard";
        runtimeEnv = {
          VIAL_GUI = "${inputs.vial-gui}/src/main/python";
          PYTHONWARNINGS = "ignore::SyntaxWarning";
        };
        text = ''${
          pkgs.writers.writePython3Bin "keyboard" {
            libraries = with pkgs.python3Packages; [
              click
              hidapi
              pyqt5
              simpleeval
            ];
            flakeIgnore = [
              "E501"
              "E203"
              "W503"
              "W504"
            ];
          } (builtins.readFile ./qmk/keyboard.py)
        }/bin/keyboard "$@"'';
      };

      # Lifted from https://github.com/yoricksijsling/dotfiles
      makeHomeConfiguration =
        {
          extraModules ? [ ],
        }:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            # Excessive, but it lets any module refer to inputs.nixgl and friends
            # without threading them through.
            inherit inputs;
            # The one build system, resolved here so modules index
            # inputs.<x>.packages.${system} without re-deriving it from pkgs.
            inherit system;
          };
          modules = [ private.homeModule ] ++ extraModules;
        };
    in
    {
      # Local Helix Steel cogs to forge-install
      helixSteelPlugins = private.steelPlugins;

      homeConfigurations = {
        work = makeHomeConfiguration {
          extraModules = [ ./work.nix ];
        };
        personal = makeHomeConfiguration {
          extraModules = [ ./personal.nix ];
        };
      };

      nixosConfigurations = {
        personal = nixpkgs.lib.nixosSystem {
          modules = [
            ./personal/configuration.nix
          ];
        };
      };

      # `nix flake check` runs the formatting / lint / type hooks over the tree.
      checks.${system}.pre-commit-check = pre-commit-check;

      packages.${system} = { inherit keyboard; };

      devShells.${system}.default = pkgs.mkShell {
        # Entering the shell installs this repo's git pre-commit hook.
        inherit (pre-commit-check) shellHook;
        buildInputs = [
          pkgs.nixfmt
          pkgs.shellcheck
          pkgs.ruff
          pkgs.basedpyright
          pythonEnv
          steelPkg
        ]
        ++ pre-commit-check.enabledPackages;
      };
    };
}
