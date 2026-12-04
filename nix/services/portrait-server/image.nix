# The portrait-server image, built with nix2container (Neo's pin, the module
# argument) from the plugin's own nixpkgs (withSystem), like the flake package.
# Its name is the copy's container name, so every copy has its own Docker
# repository. Neo sets the container's image, loads it when the container
# starts, copies a new one before a switch stops the app and removes old tags.
{withSystem, ...}: {
  neoPlugin.modules.portrait-server-image = {
    config,
    lib,
    pkgs,
    plugin,
    nix2container,
    ...
  }: let
    name = plugin.name "portrait-server";
    cfg = config.neo.services.${name};
  in {
    config = lib.mkIf cfg.enabled {
      neo.core.containerImages.${name} =
        (withSystem pkgs.stdenv.hostPlatform.system ({pkgs, ...}:
            import ../../packages/_portrait-server.nix {inherit pkgs nix2container name;}))
        .image;
    };
  };
}
