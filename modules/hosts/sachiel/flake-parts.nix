{ inputs, ... }:
{
  flake.nixosConfigurations.sachiel = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = with inputs.self.modules.nixos; [
      nixpkgs
      nix
      sachiel
      nebula-lighthouse
      netbird-server
      openssh
      nginx
      acme
      nextcloud
      git-server
      cgit
    ];
  };
}
