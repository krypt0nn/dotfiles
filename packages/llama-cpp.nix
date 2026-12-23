{ username, pkgs, pkgs-unstable, ... }:
let
    llama-cpp-src = pkgs-unstable.fetchFromGitHub {
        owner = "ggml-org";
        repo = "llama.cpp";
        rev = "70138320ccbce7c21f6a59cb34c2d01f786dbbbe";
        hash = "sha256-6cOok3Q2xOpu7Kevtdmqw0IRTfnQmoDfzhIpYgoWR3k=";
    };

    llama-cpp = (pkgs-unstable.callPackage "${llama-cpp-src}/.devops/nix/package.nix" {
        llamaVersion = "7013832";
        useVulkan = true;
    }).overrideAttrs (old: {
        NIX_ENFORCE_NO_NATIVE = "0";
        cmakeFlags = map (flag:
            if flag == "-DGGML_NATIVE:BOOL=FALSE"
            then "-DGGML_NATIVE:BOOL=TRUE"
            else flag
        ) old.cmakeFlags;
    });

    llama-cpp-wrapped = pkgs.symlinkJoin {
        name = "llama-cpp";
        paths = [ llama-cpp ];
        buildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
            wrapProgram "$out/bin/llama-server" \
                --add-flags "--port 9931" \
                --add-flags "--models-preset" \
                --add-flags "/home/${username}/Models/models.ini" \
                --add-flags "--slot-save-path" \
                --add-flags "/home/${username}/Models/kv-cache" \
                --add-flags "--parallel 1"
        '';
    };
in {
    networking.firewall.allowedTCPPorts = [ 9931 ];

    environment.systemPackages = [
        llama-cpp-wrapped
    ];

    environment.persistence."/persistent" = {
        hideMounts = true;

        users.${username}.directories = [
            "Models"
        ];
    };
}
