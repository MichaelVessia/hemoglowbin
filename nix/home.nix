self: {
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.hemoglowbin;
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux system;
  command = ["${lib.getExe cfg.package}" "run"];
in {
  options.services.hemoglowbin = {
    enable = lib.mkEnableOption "the Key Light Neo camera follower";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${system}.default;
      defaultText = lib.literalExpression "hemoglowbin.packages.\${system}.default";
      description = "The hemoglowbin package to run.";
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    (lib.mkIf isDarwin {
      launchd.agents.hemoglowbin = {
        enable = true;
        config = {
          ProgramArguments = command;
          RunAtLoad = true;
          KeepAlive = true;
          ProcessType = "Background";
          StandardOutPath = "${config.home.homeDirectory}/Library/Logs/hemoglowbin.log";
          StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/hemoglowbin.log";
        };
      };
    })
    (lib.mkIf isLinux {
      systemd.user.services.hemoglowbin = {
        Unit.Description = "Turn the Key Light Neo on while a camera is in use";
        Service = {
          ExecStart = lib.escapeShellArgs command;
          Restart = "always";
          RestartSec = 5;
        };
        Install.WantedBy = ["default.target"];
      };
    })
  ]);
}
