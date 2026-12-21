{ inputs, ... }:
{
  flake.nixosConfigurations.adam = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = with inputs.self.modules.nixos; [
      nixpkgs
      nix
      inputs.lanzaboote.nixosModules.lanzaboote
      adam
      home-manager
      plymouth
      localization
      kde
      dns
      audio
      font
      printer
      bluetooth
      wifi
      mullvad-vpn
      netbird
      steam
      wooting
      sunshine
      openssh
    ];
  };
}
