{ username, inputs, ... }: {
    imports = [ inputs.nixcord.nixosModules.nixcord ];

    programs.nixcord = {
        enable = true;
        user = username;

        discord.phoenix = {
            enable = true;
            clientMod = "sunbird";
        };

        config.plugins.sunbird = {
            anonymise-file-names.enable = true;
            clear-urls.enable = true;
            message-latency.enable = true;
            message-logger.enable = true;
            no-f1.enable = true;
            server-details.enable = true;
            silent-typing.enable = true;
            show-me-your-name.enable = true;
        };
    };
}
