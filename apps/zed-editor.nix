{ username, pkgs, pkgs-unstable, ... }:
let
    # nixpkgs' pi-acp hardcodes the *unsandboxed* pi from nixpkgs as the child it
    # spawns; PI_ACP_PI_COMMAND redirects it to the nixpak-wrapped `pi` from
    # packages/pi-agent.nix, so Zed gets the same sandbox as the terminal.
    #
    # The shim is needed because nixpak's launcher chdirs into $PWD (falling back
    # to $HOME) and binds that path rw. Zed starts the agent server with the
    # project as working directory but leaves PWD at whatever Zed itself was
    # launched with, so without the shim the sandbox would bind $HOME and pi
    # would run there instead of in the project.
    piSandboxed = pkgs.writeShellScript "pi-sandboxed" ''
        export PWD="$(command pwd -P)"
        exec /run/current-system/sw/bin/pi "$@"
    '';

    config = builtins.toJSON {
        telemetry = {
            metrics = false;
            diagnostics = false;
        };

        proxy = "socks5://127.0.0.1:1000";
        load_direnv = "direct";

        vim_mode = false;
        auto_update = false;

        theme = {
            mode = "system";
            light = "One Light";
            dark = "One Dark";
        };

        buffer_font_family = "JetBrains Mono";

        ui_font_size = 16;
        buffer_font_size = 16;

        buffer_font_features = {
            calt = true;
            ligatures = true;
        };

        tab_size = 4;
        wrap_guides = [ 80 ];
        soft_wrap = "none";

        agent.dock = "right";
        project_panel.dock = "left";
        git_panel.dock = "left";
        collaboration_panel.dock = "left";

        format_on_save = "off";

        edit_predictions = {
            disabled_globs = [ "**/*" ];
            provider = "none";
        };

        # Pi as a Zed External Agent over ACP. Declared here instead of being
        # added by `zed: acp registry`, which would write to the settings file
        # this module truncates on every boot anyway.
        agent_servers.Pi = {
            type = "custom";
            command = "${pkgs-unstable.pi-acp}/bin/pi-acp";
            args = [ ];
            env.PI_ACP_PI_COMMAND = "${piSandboxed}";
        };

        lsp = {
            nil.initialization_options = {
                nix.flake.autoArchive = true;
            };

            rust-analyzer.initialization_options = {
                rust.analyzerTargetDir = true;

                check.command = "clippy";

                rustfmt.extraArgs = [
                    "+nightly"
                ];
            };
        };
    };
in {
    environment.systemPackages = [ pkgs-unstable.zed-editor ];

    systemd.tmpfiles.rules = [
        "d /home/${username}/.config/zed 0755 ${username} users -"
        "F /home/${username}/.config/zed/settings.json 0644 ${username} users - ${config}"
    ];
}
