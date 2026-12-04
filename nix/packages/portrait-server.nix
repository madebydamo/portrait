# Portrait-server binary and its OCI image for local dev (justfile). On a
# server the NixOS module builds the same image under the copy's own name
# (nix/services/portrait-server/image.nix, neo.core.containerImages).
{...}: {
  perSystem = {
    pkgs,
    nix2container,
    ...
  }: let
    built = import ./_portrait-server.nix {
      inherit pkgs nix2container;
      name = "portrait-server";
    };
  in {
    packages = {
      portrait-server = built.server;
      portrait-server-image = built.image;
    };
  };
}
