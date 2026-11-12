{
  description = "Weijie's NixOS configurations";

  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    # Also see the 'unstable-packages' overlay at 'overlays/default.nix'.

    # Home manager
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mac-app-util = {
      url = "github:hraban/mac-app-util";
    };

    agent-skills = {
      url = "github:openclaw/agent-skills";
      flake = false;
    };

    exe-dev = {
      url = "github:boldsoftware/exe.dev";
      flake = false;
    };

    # Pinned to the v0.21.0 release commit, not main: the agent runtime is a
    # supply-chain-sensitive dependency and lookalike installers exist (SPEC
    # section 6). Later revs add a top-level hermes_state_registry module
    # without adding it to pyproject.toml's py-modules, so uv2nix's sealed
    # venv omits it and the gateway dies on import. Deliberately not following
    # our nixpkgs, since upstream builds against its own pin via uv2nix.
    hermes-agent = {
      url = "github:NousResearch/hermes-agent/29112bef0992";
    };

    hunk = {
      url = "github:modem-dev/hunk";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pinned to a release tag because main also carries nightly builds. Not
    # following our nixpkgs: upstream builds with its own Rust and Zig pins.
    fff = {
      url = "github:dmtrKovalenko/fff/v0.11.0";
    };

    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
    };

    # The channel URL; flake.lock records the immutable per-release URL.
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-parts,
      home-manager,
      nix-darwin,
      nixvim,
      mac-app-util,
      ...
    }@inputs:
    let
      inherit (self) outputs;

      mkHost =
        {
          user,
          home,
          modules ? [ ],
          homeModules ? [ ],
        }:
        {
          specialArgs = {
            inherit inputs outputs;
          };
          modules = [
            ./modules/nixpkgs.nix
            ./modules/nix-settings.nix
          ]
          ++ modules
          ++ [
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "hm-backup";
                extraSpecialArgs = {
                  inherit inputs outputs;
                };
                users.${user}.imports = [
                  ./home/common.nix
                ]
                ++ homeModules
                ++ [
                  {
                    home = {
                      username = user;
                      homeDirectory = home;
                    };
                  }
                ];
              };
            }
          ];
        };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        # To import a flake module
        # 1. Add foo to inputs
        # 2. Add foo as a parameter to the outputs function
        # 3. Add here: foo.flakeModule
      ];

      systems = [
        "x86_64-linux"
        "i686-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];

      perSystem =
        {
          config,
          self',
          inputs',
          pkgs,
          system,
          ...
        }:
        {
          _module.args.pkgs = import nixpkgs {
            inherit system;
            # Matches modules/nixpkgs.nix, so `nix build .#<pkg>` and
            # `nix flake check` see the same package set the hosts do.
            config.allowUnfree = true;
            overlays = [
              outputs.overlays.custom # access my own packages through `pkgs.custom`
              outputs.overlays.scripts # access inline shell scripts through `pkgs.scripts`
              outputs.overlays.modifications
              outputs.overlays.unstable-packages # access unstable packages through `pkgs.unstable`
              outputs.overlays.llm-agents # access llm-agents through `pkgs.llm-agents`
            ];
          };

          # Custom packages acessible through 'nix build', 'nix shell', etc
          packages =
            import ./pkgs {
              inputs = inputs';
              inherit pkgs;
            }
            // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
              io-image = pkgs.callPackage ./pkgs/io-image.nix {
                inherit (self.nixosConfigurations.io-oci.config.system.build) toplevel;
              };
            };

          devShells = import ./shell.nix { inherit self pkgs system; };

          formatter = pkgs.nixfmt;

          checks = {
            pre-commit-check = inputs.pre-commit-hooks.lib.${system}.run {
              src = ./.;
              hooks = {
                nixfmt.enable = true;
              };
            };

            nvim = nixvim.lib.${system}.check.mkTestDerivationFromNixvimModule {
              inherit pkgs;
              module = import ./modules/nvim;
            };

            vault-tools = config.packages.vault-tools.tests;
          };
        };

      flake = {
        overlays = import ./overlays { inherit inputs; };

        # Reusable nixos/home-manager modules you might want to export
        # These are usually stuff you would upstream into nixpkgs
        nixosModules = import ./modules/nixos;
        homeManagerModules = import ./modules/home-manager;

        # NixOS configuration entrypoint
        # Available through 'nixos-rebuild --flake .#your-hostname'
        nixosConfigurations = {
          # old windows laptop
          aldehyde = nixpkgs.lib.nixosSystem (mkHost {
            user = "weijie";
            home = "/home/weijie";
            modules = [
              home-manager.nixosModules.home-manager
              ./hosts/aldehyde
            ];
            homeModules = [ ./home/personal.nix ];
          });
          # framework laptop
          tinker = nixpkgs.lib.nixosSystem (mkHost {
            user = "wj";
            home = "/home/wj";
            modules = [
              home-manager.nixosModules.home-manager
              ./hosts/tinker
            ];
            homeModules = [ ./home/personal.nix ];
          });
          # personal agent hub (VPS) - see docs/personal-agent/SPEC.md
          io = nixpkgs.lib.nixosSystem (mkHost {
            user = "wj";
            home = "/home/wj";
            modules = [
              home-manager.nixosModules.home-manager
              ./hosts/io
            ];
            homeModules = [ ./home/personal.nix ];
          });
          # the same hub, packaged as a container image for exe.dev
          io-oci = nixpkgs.lib.nixosSystem (mkHost {
            user = "wj";
            home = "/home/wj";
            modules = [
              home-manager.nixosModules.home-manager
              ./hosts/io
              ./hosts/io/oci.nix
            ];
            homeModules = [ ./home/personal.nix ];
          });
        };

        darwinConfigurations = {
          # work laptop
          mixpanel = nix-darwin.lib.darwinSystem (
            {
              system = "aarch64-darwin";
            }
            // mkHost {
              user = "weijiehuang";
              home = "/Users/weijiehuang";
              modules = [
                mac-app-util.darwinModules.default
                home-manager.darwinModules.home-manager
                ./hosts/mixpanel
              ];
              homeModules = [
                mac-app-util.homeManagerModules.default
                ./home/macos/programs.nix
                ./home/macos/ghostty.nix
                ./home/macos/karabiner.nix
                ./home/macos/rex.nix
                ./home/mixpanel/macbook.nix
                {
                  programs.git.settings.user = {
                    email = nixpkgs.lib.mkForce "weijie.huang@mixpanel.com";
                    name = nixpkgs.lib.mkForce "weijie-mxpl";
                  };
                }
              ];
            }
          );
        };

        # Standalone home-manager for non-NixOS/non-darwin hosts
        homeConfigurations =
          let
            mkConfig =
              {
                user,
                home,
                host,
                system,
                modules,
              }:
              {
                "${user}@${host}" = home-manager.lib.homeManagerConfiguration {
                  pkgs = nixpkgs.legacyPackages.${system};
                  extraSpecialArgs = {
                    inherit inputs outputs;
                  };
                  modules = nixpkgs.lib.lists.flatten [
                    ./modules/nixpkgs.nix
                    modules
                    {
                      home = {
                        username = user;
                        homeDirectory = home;
                      };
                    }
                  ];
                };
              };
          in
          mkConfig {
            user = "weijie_huang";
            host = "devbox-5372";
            home = "/home/weijie_huang";
            system = "x86_64-linux";
            modules = [ ./home/mixpanel/devbox.nix ];
          }
          // mkConfig {
            user = "weijie_huang";
            host = "devbox-7700";
            home = "/home/weijie_huang";
            system = "x86_64-linux";
            modules = [ ./home/mixpanel/devbox.nix ];
          }
          // mkConfig {
            user = "weijie_huang";
            host = "devbox-9983";
            home = "/home/weijie_huang";
            system = "x86_64-linux";
            modules = [ ./home/mixpanel/devbox.nix ];
          }
          // mkConfig {
            user = "weijie_huang";
            host = "devbox-5924";
            home = "/home/weijie_huang";
            system = "aarch64-linux";
            modules = [ ./home/mixpanel/devbox.nix ];
          };
      };
    };
}
