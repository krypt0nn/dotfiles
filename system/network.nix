{ hostname, pkgs, lib, ... }: {
    networking = {
        firewall = {
            enable = true;

            allowedTCPPorts = [
                # Tor
                9050

                # BitTorrent
                9090 9091

                # Minecraft
                25565
            ];

            allowedUDPPorts = [
                # BitTorrent
                9090 9091

                # Minecraft
                25565
            ];
        };

        # PC and server listen to fake-ip DNS running on router, while laptop
        # is using throne with its own local DNS server.
        networkmanager = {
            enable = true;

            # resolved.nix sets this to "systemd-resolved" for every host as
            # soon as services.resolved is on (mkIf cfg.enable, plain
            # definition at priority 100), so anything else has to be forced.
            dns = {
                "observer-pc" = lib.mkDefault "default";
                "observer-laptop" = lib.mkForce "none";
                "observer-server" = lib.mkDefault "default";
            }.${hostname};
        };

        nameservers = {
            "observer-pc" = [ "192.168.1.1" ];
            "observer-laptop" = [ "127.0.0.1" ];
            "observer-server" = [ "192.168.1.1" ];
        }.${hostname};

        # Search domain for short tailnet names, e.g. "observer-server".
        # Only completes names in this domain; see services.resolved below.
        search = [
            "emperor-interval.ts.net"
        ];
    };

    # Split DNS for Tailscale.
    #
    # Without systemd-resolved, Tailscale falls back to its resolvconf manager
    # and rewrites /etc/resolv.conf wholesale, which is what it does today:
    #   search emperor-interval.ts.net
    #   nameserver 100.100.100.100
    #   nameserver fd7a:115c:a1e8::53
    # Every lookup, github.com included, then goes through MagicDNS.
    #
    # With resolved running, Tailscale uses its D-Bus manager instead and only
    # adds a routing-only domain (~emperor-interval.ts.net) pointing at
    # 100.100.100.100. Tailnet names resolve via MagicDNS, everything else goes
    # straight to the nameservers above, which is the default for
    # services.resolved.settings.DNS.
    services.resolved.enable = true;

    # .local domains resolver
    services.avahi = {
        enable = true;
        nssmdns4 = true;
    };

    # Tailscale
    services.tailscale = {
        enable = true;

        # We don't need tailscale to access local network hosts on PC.
        extraSetFlags = lib.optionals (hostname == "observer-pc") [
            "--accept-routes=false"
        ];
    };

    # Tor
    services.tor = {
        enable = true;

        client = {
            enable = true;

            socksListenAddress = {
                addr = "0.0.0.0";
                port = 9050;
                flags = [
                    "IsolateClientAddr"
                    "IsolateDestAddr"
                ];
            };
        };

        settings = {
            UseBridges = true;

            ClientTransportPlugin = "webtunnel exec ${pkgs.webtunnel}/bin/client";

            Bridge = builtins.filter (s: s != "") (map pkgs.lib.strings.trim (pkgs.lib.strings.splitString "\n" ''
                webtunnel [2001:db8:cb5c:a26a:3b21:2976:2b15:2f74]:443 5115B382BF1F2DC55030B97D59300B3F9B45CAA1 url=https://bors.technology/Ul2qmvTA1F9TikmTFAOWtGoC ver=0.0.2
                webtunnel [2001:db8:a12b:ff8:8a1a:a05b:5f21:2ccc]:443 F2A9C5AEE0A420EB9D55F9497B3C0FA243A2A770 url=https://bridge.lovecloud.me/wss-wc3p0euqrlne98t9 ver=0.0.3
                webtunnel [2001:db8:1da7:e44a:892b:6ada:b3e2:4160]:443 ACBB486B9D60979A05E623D11CC8181A16A81E51 url=https://usa.bulger.au/7gBqm1jbTOpU0jLV91IZHN0f ver=0.0.1
                webtunnel [2001:db8:adeb:7e0f:5140:7cd5:28b1:4503]:443 32F772D0970C2849B2B5BF9F0EC9D3F878DAEA43 url=https://files.bitrot.cz/Bho2k74VTFX6Bwr2XJG5V8gLhZEKgRQ5 ver=0.0.4
                webtunnel [2001:db8:ecc6:9ade:63b6:e98f:fac6:dc89]:443 C2C9072B0FAA99F95AE6A6899203AB0978B7CC4A url=https://www2.shouldiblockads.com/aTzB6XNVkeh2XqT9XQ0RHmHw ver=0.0.2
                webtunnel [2001:db8:72cd:a490:2485:20b0:4987:35ec]:443 C0B90984E829C31BB316CCB8A89CB4F318891871 url=https://download-134.as401332.net/7f8g9h0i1j2k3l4m5n6o7p8q ver=0.0.2
                webtunnel [2001:db8:2091:9afb:4e45:7aab:e2d0:a8c7]:443 3683B1036F18DF4B560865C17AF85C373232A8D5 url=https://o.ofdma.de/pg9PbqaxSvIbjtbVZMt9H7xF ver=0.0.5
                webtunnel [2001:db8:75a1:8038:7326:46ce:b078:370b]:443 2C9FF2DE2E07A722BCF233E607947241887FF295 url=https://app03.oneclickhost.eu/rTl1ijNSNKZzskFsMjNMRI0p ver=0.0.7
                webtunnel [2001:db8:4a7:f9d5:dd5:a50d:e609:b356]:443 0FF5783D11A1B411A5815CE0C6C25AD584D281FE url=https://cdn.xoomlia.com/dzq3/ ver=0.0.3
                webtunnel [2001:db8:c726:7e6a:522:7dc3:bd07:e21f]:443 F9928874DE5B119F9F80ABDF8124DCC1C2AEE57B url=https://dev.jonahtreiber.com/5tJkLPQvuGwWyrU6eFsSFFJx ver=0.0.7
                webtunnel [2001:db8:fd04:72c1:c2b2:19bd:f4e:6656]:443 D2EDFD54F72DEA87F20724180B034F8626F59343 url=https://neat.tube/3a01992231a772847be6ae21 ver=0.0.7
                webtunnel [2001:db8:da07:a178:646c:2d82:27a5:aa74]:443 2E0E04267007FCB8AB232C25AADCFF314F7AD956 url=https://el-hacker.org/Tj95Vm4ZE4tSCsHcSx3Koyok ver=0.0.7
                webtunnel [2001:db8:d60d:dfc:62c5:a90b:196b:28c0]:443 5EB140440D01432BDCCEBCCDAB5F06DA663A9BB1 url=https://010110.110001000.xyz/jGe3KHrywSJsJ6oZ5tZIh4hC ver=0.0.5
                webtunnel [2001:db8:1481:590d:e9ab:55b:3a06:df55]:443 1E9F2890F94050820C95062273D6F1F547FD7EA4 url=https://test.jigolojohn.com/EpTdtesD5IbUn2pytNRlMJV0 ver=0.0.7
            ''));

            HardwareAccel = true;

            ClientOnly = true;
            ClientUseIPv6 = true;

            ExitRelay = false;
            BridgeRelay = false;

            ExitNodes = [
                "{de}" # Germany
                "{pl}" # Poland
                "{fi}" # Findland
                "{se}" # Sweden
                "{lt}" # Lithuania
                "{lv}" # Latvia
                "{ee}" # Estonia
                "{nl}" # Netherlands
                "{be}" # Belgium
                "{dk}" # Denmark
                "{at}" # Austria
                "{hu}" # Hungary
                "{cz}" # Czechia
                "{sk}" # Slovakia
                "{it}" # Italy
                "{fr}" # France
                "{ch}" # Switzerland
            ];

            StrictNodes = true;
        };
    };

    systemd.services.tor-warmup = {
        description = "Warm up the Tor SOCKS proxy with a small download";

        # Also run once at boot, not just from the timer.
        wantedBy = [ "multi-user.target" ];

        serviceConfig = {
            Type = "oneshot";
            DynamicUser = true;
            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            RestrictAddressFamilies = [ "AF_INET" "AF_INET6" "AF_UNIX" ];
        };

        # Escaping note: "''${...}" would be a Nix interpolation, so shell
        # variables are referenced as "$name".
        script = ''
            hour=$((10#$(date +%H)))
            if [ "$hour" -lt 8 ]; then
                printf 'nighttime (%02d:00), skipping\n' "$hour"
                exit 0
            fi

            # Latency here is %{time_starttransfer}: from the request going out
            # (circuit already built) to the first byte of the body coming back.
            # %{time_appconnect} covers the SOCKS handshake to the entry node.
            # curl reports raw numbers only, so awk turns bytes into KiB.
            if metrics=$(${pkgs.curl}/bin/curl \
                    --silent --show-error --fail --location \
                    --socks5-hostname 127.0.0.1:9050 \
                    --max-time 120 \
                    --output /dev/null \
                    --write-out '%{response_code} %{size_download} %{speed_download} %{time_appconnect} %{time_starttransfer} %{time_total}' \
                    http://cachefly.cachefly.net/5mb.test); then
                rc=0
                status=ok
            else
                rc=$?
                status="failed (curl exit ''${rc})"
            fi

            # Fields: http size speed connect latency total; empty ones read as 0.
            summary=$(printf '%s\n' "$metrics" | ${pkgs.gawk}/bin/awk '{
                printf "http=%s size=%.0fKiB speed=%.1fKiB/s connect=%.2fs latency=%.2fs total=%.2fs", \
                    $1, $2 / 1024, $3 / 1024, $4, $5, $6
            }')
            echo "''${status}: ''${summary}"
            exit "$rc"
        '';
    };

    systemd.timers.tor-warmup = {
        description = "Tor warm-up, every 1 to 3 hours";
        wantedBy = [ "timers.target" ];

        timerConfig = {
            # First run one hour after the timer starts; the service also runs
            # once at boot via wantedBy, which OnUnitActiveSec counts from.
            OnActiveSec = "1h";
            OnUnitActiveSec = "1h";    # then an hour after the previous run
            RandomizedDelaySec = "2h"; # + a fresh 0-2h draw each time
            # Default AccuracySec=1min would coalesce the draws; this keeps
            # them uniformly distributed over the window.
            AccuracySec = "1us";
        };
    };

    # Persist folders
    environment.persistence."/persistent" = {
        hideMounts = true;

        directories = [
            "/var/lib/tailscale"
            "/var/cache/tailscale"
            "/var/lib/tor"
        ];
    };
}
