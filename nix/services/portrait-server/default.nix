# Portrait-server service implementation.
# One container on its own network (app-<name>); with the VPN on (the default)
# it runs in gluetun's network namespace and gluetun answers for its name there.
{withSystem, ...}: {
  neoPlugin.modules.portrait-server = {
    config,
    lib,
    pkgs,
    plugin,
    ...
  }:
    with lib; let
      # "portrait-server", or "<prefix>-portrait-server" for a prefixed copy.
      name = plugin.name "portrait-server";
      cfg = config.neo.services.${name};
    in {
      config = mkMerge [
        {
          # Neo loads the image at each container start and copies a new one
          # before a switch stops the app. Every copy has its own repository
          # (name). Outside mkIf: the container default (option.nix) reads
          # the ref.
          neo.core.images.${name}.image = withSystem pkgs.stdenv.hostPlatform.system ({config, ...}: config.packages.portrait-server-image);
        }
        (mkIf cfg.enabled {
          # The bot token reaches the container through a rendered env file,
          # never the Nix store.
          neo.core.secrets.containerEnv.${name} = optionalAttrs (lib.neo.isSet cfg.telegramBotToken) {
            TELEGRAM_BOT_TOKEN = cfg.telegramBotToken;
          };

          virtualisation.oci-containers.containers.${name} = {
            image = cfg.containers.${name};
            networks = [(lib.neo.docker.serviceNetwork name)];
            environment =
              {
                ROCKET_PORT = toString cfg.port;
                ROCKET_ADDRESS = "0.0.0.0";
                # Fail closed: no sandbox without its egress firewall.
                PORTRAIT_SANDBOX_FW = "1";
                TZ = config.neo.core.timeZone;
              }
              // optionalAttrs (lib.neo.isSet cfg.telegramChatId) {
                TELEGRAM_CHAT_ID = cfg.telegramChatId;
              };
            # SYS_ADMIN + seccomp=unconfined: bwrap's namespaces. NET_ADMIN: the
            # sandbox firewall (iptables + nftables) in the shared VPN namespace.
            # The sandboxed shell itself drops every capability (setpriv).
            capabilities = {
              SYS_ADMIN = true;
              NET_ADMIN = true;
            };
            extraOptions = [
              "--security-opt=seccomp=unconfined"
            ];
          };
        })
      ];
    };
}
