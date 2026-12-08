# Helix language support shared across languages. Haskell lives in haskell.nix.
{ lib, pkgs, ... }:
let
  mkLspUsage = import ./mk-lsp-usage.nix;
in
{
  programs.helix.languages = {
    use-grammars = {
      except = [ ];
    };
    language-server = {
      codebook-lsp = {
        command = lib.getExe pkgs.codebook;
        args = [ "serve" ];
      };
      marksman = {
        command = lib.getExe pkgs.marksman;
      };
      docker-language-server = {
        command = lib.getExe pkgs.docker-language-server;
        args = [
          "start"
          "--stdio"
        ];
        config = {
          docker-language-server = {
            telemetry = "off";
          };
        };
      };
      simple-completion-language-server = {
        command = lib.getExe pkgs.simple-completion-language-server;
        environment = {
          SNIPPETS_PATH = ./snippets;
        };
      };
      mdpls = {
        command = "mdpls";
        config = {
          markdown.preview.auto = false;
          markdown.preview.browser = "firefox";
        };
      };
      steel-language-server = {
        command = lib.getExe pkgs.steel-language-server;
      };
      # The type checkers come off PATH, so a project's dev shell decides
      # which one runs, at the version its own checks use.
      ty = {
        command = "ty";
        args = [ "server" ];
      };
      basedpyright = {
        command = "basedpyright-langserver";
        args = [ "--stdio" ];
        except-features = [
          "format"
          "code-action"
        ];
        config = {
          basedpyright.analysis = {
            autoSearchPaths = true;
            diagnosticMode = "openFilesOnly";
          };
        };
      };
      ruff = {
        command = lib.getExe pkgs.ruff;
        args = [
          "server"
          "--preview"
        ];
      };
    };
    language = [
      {
        name = "git-commit";
        file-types = [ { glob = "COMMIT_EDITMSG"; } ];
        soft-wrap = {
          enable = false;
          max-wrap = 4;
          max-indent-retain = 16;
          wrap-at-text-width = true;
        };
        text-width = 72;
        rulers = [
          50
          72
        ];
        language-servers = mkLspUsage [
          "marksman"
        ];
      }
      {
        name = "nix";
        language-servers = mkLspUsage [ "nixd" ];
      }
      {
        name = "python";
        language-servers = mkLspUsage [
          "ty"
          "basedpyright"
          "ruff"
        ];
      }
      {
        name = "dockerfile";
        language-servers = mkLspUsage [ "docker-language-server" ];
      }
      {
        name = "docker-compose";
        language-servers = mkLspUsage [ "docker-language-server" ];
      }
      {
        name = "scheme";
        language-servers = mkLspUsage [ "steel-language-server" ];
        formatter = {
          command = lib.getExe pkgs.parinfer-rust;
          args = [
            "--mode"
            "paren"
            "-l"
            "scheme"
          ];
        };
        auto-format = true;
      }
      {
        name = "markdown";
        file-types = [ "md" ];
        soft-wrap = {
          enable = true;
          max-wrap = 4;
          max-indent-retain = 16;
          wrap-at-text-width = true;
        };
        text-width = 80;
        rulers = [ 80 ];
        language-servers = mkLspUsage [
          "marksman"
          "mdpls"
        ];
      }
    ];
  };
}
