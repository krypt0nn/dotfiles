{ hostname, ... }: {
    imports = let
        desktop = [
            ./amberol.nix
            ./bottles.nix
            ./ghostty.nix
            ./nixcord.nix
            ./onlyoffice.nix
            ./craftapps.nix
            ./qbittorrent.nix
            ./telegram.nix
            ./throne.nix
            ./thunderbird.nix
            ./zed-editor.nix
            ./zen-browser.nix
        ];
    in {
        "observer-pc" = desktop ++ [
            ./rnote.nix
            ./virt-manager.nix
            ./steam.nix
            ./prism-launcher.nix
            ./horizon-launcher.nix
            ./anime-games-launcher.nix
        ];

        "observer-laptop" = desktop ++ [
            ./horizon-launcher.nix
        ];

        "observer-server" = [];
    }.${hostname};
}
