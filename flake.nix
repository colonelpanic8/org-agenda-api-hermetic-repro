{
  description = "Hermetic reproduction harness for org-agenda-api user configurations";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    emacs-overlay = {
      url = "github:nix-community/emacs-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    org-agenda-api-src = {
      url = "github:colonelpanic8/org-agenda-api";
      flake = false;
    };

    org-window-habit-src = {
      url = "github:colonelpanic8/org-window-habit";
      flake = false;
    };
  };

  outputs = {
    self,
    nixpkgs,
    flake-utils,
    emacs-overlay,
    org-agenda-api-src,
    org-window-habit-src,
  }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ emacs-overlay.overlay ];
        };

        lib = pkgs.lib;

        orgAgendaApiSitelisp = pkgs.runCommand "org-agenda-api-sitelisp" { } ''
          mkdir -p $out/share/emacs/site-lisp
          cp ${org-agenda-api-src}/org-agenda-api.el $out/share/emacs/site-lisp/org-agenda-api.el
          cp ${org-agenda-api-src}/org-agenda-api-core.el $out/share/emacs/site-lisp/org-agenda-api-core.el
          cp ${org-agenda-api-src}/org-agenda-api-data.el $out/share/emacs/site-lisp/org-agenda-api-data.el
          cp ${org-agenda-api-src}/org-agenda-api-capture.el $out/share/emacs/site-lisp/org-agenda-api-capture.el
          cp ${org-agenda-api-src}/org-agenda-api-mutations.el $out/share/emacs/site-lisp/org-agenda-api-mutations.el
          cp ${org-agenda-api-src}/org-agenda-api-endpoints.el $out/share/emacs/site-lisp/org-agenda-api-endpoints.el
          cp ${org-agenda-api-src}/org-agenda-api-categories.el $out/share/emacs/site-lisp/org-agenda-api-categories.el
          cp ${org-agenda-api-src}/org-agenda-api-window-habit.el $out/share/emacs/site-lisp/org-agenda-api-window-habit.el
        '';

        orgWindowHabitPinned = pkgs.emacs-nox.pkgs.trivialBuild {
          pname = "org-window-habit";
          version = "pinned";
          src = org-window-habit-src;
          buildInputs = [ pkgs.emacs-nox.pkgs.org ];
        };

        mkEmacs = extraPackages:
          pkgs.emacs-nox.pkgs.withPackages (
            epkgs:
            [
              epkgs.org
              epkgs.simple-httpd
              epkgs.dash
              epkgs.s
              orgAgendaApiSitelisp
            ]
            ++ (extraPackages epkgs)
          );

        emacsPinned = mkEmacs (_: [ orgWindowHabitPinned ]);
        emacsNixpkgs = mkEmacs (epkgs: [ epkgs."org-window-habit" ]);

        mkScriptApp =
          {
            name,
            script,
            variant ? null,
            emacsDrv ? null,
            port ? null,
            extraEnv ? "",
          }:
          flake-utils.lib.mkApp {
            drv = pkgs.writeShellApplication {
              inherit name;
              runtimeInputs = [ pkgs.bash pkgs.coreutils pkgs.curl pkgs.jq pkgs.emacs-nox ];
              text = ''
                set -euo pipefail

                export ORG_REPRO_ROOT="''${ORG_REPRO_ROOT:-$PWD}"
                export ORG_AGENDA_API_LOAD_PATH="''${ORG_AGENDA_API_LOAD_PATH:-${orgAgendaApiSitelisp}/share/emacs/site-lisp}"
                ${lib.optionalString (variant != null) "export ORG_REPRO_VARIANT=\"${variant}\""}
                ${lib.optionalString (port != null) "export ORG_REPRO_PORT=\"${toString port}\""}
                ${lib.optionalString (emacsDrv != null) "export EMACS_BIN=\"${emacsDrv}/bin/emacs\""}
                ${lib.optionalString (emacsDrv != null) "export EMACSCLIENT_BIN=\"${emacsDrv}/bin/emacsclient\""}
                ${extraEnv}

                exec "''${ORG_REPRO_ROOT}/${script}" "$@"
              '';
            };
          };
      in
      {
        packages = {
          default = emacsPinned;
          emacs-pinned = emacsPinned;
          emacs-nixpkgs = emacsNixpkgs;
        };

        apps = {
          start-pinned = mkScriptApp {
            name = "start-pinned";
            script = "scripts/start-repro.sh";
            variant = "pinned";
            emacsDrv = emacsPinned;
            port = 2025;
          };

          start-nixpkgs = mkScriptApp {
            name = "start-nixpkgs";
            script = "scripts/start-repro.sh";
            variant = "nixpkgs";
            emacsDrv = emacsNixpkgs;
            port = 2026;
          };

          stop = mkScriptApp {
            name = "stop-repro";
            script = "scripts/stop-repro.sh";
          };

          probe = mkScriptApp {
            name = "probe-repro";
            script = "scripts/probe.sh";
          };

          matrix = mkScriptApp {
            name = "repro-matrix";
            script = "scripts/reproduce-matrix.sh";
            extraEnv = ''
              export EMACS_PINNED_BIN="${emacsPinned}/bin/emacs"
              export EMACS_PINNED_CLIENT_BIN="${emacsPinned}/bin/emacsclient"
              export EMACS_NIXPKGS_BIN="${emacsNixpkgs}/bin/emacs"
              export EMACS_NIXPKGS_CLIENT_BIN="${emacsNixpkgs}/bin/emacsclient"
            '';
          };
        };

        devShells.default = pkgs.mkShell {
          packages = [
            emacsPinned
            emacsNixpkgs
            pkgs.curl
            pkgs.jq
          ];

          shellHook = ''
            echo "Hermetic repro shell loaded."
            echo "Use: nix run .#start-pinned, nix run .#start-nixpkgs, nix run .#probe, nix run .#stop"
          '';
        };
      }
    );
}
