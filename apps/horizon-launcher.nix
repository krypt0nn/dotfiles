{ username, pkgs, inputs, ... }:
let
    # HACK: use pinned launcher version before the nixpkgs PR gets merged.
    horizonNixpkgs = fetchTarball {
        url = "https://github.com/NixOS/nixpkgs/archive/881ab167c64296f9f8cf0efda29c8ff9204aa3fe.tar.gz";
        sha256 = "0r0woLjC+/ih+6qvs7nSas5HBNpdkPVj7B/sa9FeaHI=";
    };

    horizonPkgs = import horizonNixpkgs {
        inherit (pkgs.stdenv.hostPlatform) system;
        config = pkgs.config;
        overlays = pkgs.overlays or [];
    };

    mkNixPak = inputs.nixpak.lib.nixpak {
        inherit (pkgs) lib;
        inherit pkgs;
    };

    # The game uses cpal over ALSA. Point ALSA's default PCM straight at
    # PipeWire so it works even if the nested FHS environment misses the
    # host's /etc/alsa/conf.d drop-ins.
    asoundConf = toString (pkgs.writeText "asound.conf" ''
        pcm_type.pipewire {
            libs.native = ${pkgs.pipewire}/lib/alsa-lib/libasound_module_pcm_pipewire.so ;
        }
        pcm.!default {
            type pipewire
            playback_node "-1"
            capture_node "-1"
            hint {
                show on
                description "Default ALSA Output (PipeWire)";
            }
        }
        ctl.!default {
            type pipewire
        }
    '');

    # Upstream is packaged as an FHS environment: the launcher downloads prebuilt
    # Horizon clients and runs them, and those expect an FHS root. The nixpak
    # sandbox therefore wraps the FHS env from the outside (nested bubblewrap).
    horizon-launcher-wrapped = mkNixPak {
        config = { sloth, ... }: {
            imports = with inputs.nixpak.nixpakModules; [
                gui-base
                network
            ];

            app.package = horizonPkgs.horizon-launcher;

            flatpak = {
                appId = "dev.playhorizon.Horizon";
                desktopFile = "horizon-launcher.desktop";
            };

            # Microsoft sign-in is kept in the Secret Service when one answers.
            dbus.policies = {
                "org.freedesktop.secrets" = "talk";
            };

            gpu = {
                enable = true;
                provider = pkgs.lib.mkForce "nixos";
            };

            bubblewrap = {
                env = {
                    HORIZON_NO_DISCORD = "1";

                    # Works whether or not the nested FHS environment exposes
                    # /etc/asound.conf: point ALSA at our config directly.
                    ALSA_CONFIG_PATH = "${asoundConf}";

                    # Upstream builds release binaries with Horizon's public Azure
                    # app registration (the repository variable of the same name).
                    # The nixpkgs source build has no value baked in, so supply it
                    # at run time, where the launcher prefers it over the built-in.
                    HORIZON_MSA_CLIENT_ID = "331e08f8-172d-43b9-835a-3108c2fcdbf3";

                    # The client asks ALSA for a 1024-frame buffer, which underruns
                    # into silence (alsa::poll POLLERR) when PipeWire's min-quantum
                    # is 1024 or more. 2048 plays cleanly in that setup.
                    HORIZON_AUDIO_BUFFER = "2048";
                };

                sockets = {
                    wayland = true;
                    pipewire = true;
                };

                bind.ro = [
                    "/run/udev" # gamepads
                    sloth.xdgDownloadDir # modpack and world imports

                    # Without machine-id the encrypted fallback secret store cannot
                    # be derived when the Secret Service is unavailable.
                    "/etc/machine-id"

                    # Prism instances, so imports work without quitting Horizon.
                    (sloth.concat' sloth.xdgDataHome "/PrismLauncher")

                    # Official launcher install: Horizon copies Minecraft's sounds
                    # from the chosen Minecraft folder, and ~/.minecraft was
                    # invisible in the sandbox, leaving prepared versions silent.
                    (sloth.concat' sloth.homeDir "/.minecraft")
                ];

                bind.rw = [
                    sloth.runtimeDir

                    # Launcher data: installed game versions, Minecraft resources.
                    (sloth.concat' sloth.xdgDataHome "/horizon-launcher")

                    # Default game home (instances, saves, screenshots).
                    (sloth.concat' sloth.xdgDataHome "/horizon")

                    # Pointer letting the launcher relocate its folders.
                    (sloth.concat' sloth.xdgConfigHome "/horizon-launcher-location")
                ];

                tmpfs = [
                    "/tmp"
                ];
            };
        };
    };
in {
    environment.systemPackages = [
        horizon-launcher-wrapped.config.env
    ];

    # The sandbox only sees what is bound into it, so these have to exist on the
    # host already: a folder created inside the sandbox is lost when it exits.
    systemd.tmpfiles.rules = [
        "d /home/${username}/.local/share/horizon-launcher 0755 ${username} users -"
        "d /home/${username}/.local/share/horizon 0755 ${username} users -"
        "d /home/${username}/.config/horizon-launcher-location 0755 ${username} users -"
    ];
}
