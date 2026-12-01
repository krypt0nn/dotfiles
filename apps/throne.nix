{ pkgs-unstable, ... }: {
    programs.throne = {
        package = pkgs-unstable.throne;
        enable = true;
        tunMode = {
            enable = true;
            setuid = true;
        };
    };
}
