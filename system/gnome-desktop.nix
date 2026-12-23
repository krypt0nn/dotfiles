{ username, pkgs, ... }:
let
    wallpaperLightImg = ./../images/wallpaper-light.jpg;
    wallpaperDarkImg = ./../images/wallpaper-dark.jpg;
    screensaverImg = ./../images/screensaver.jpg;
    profileImg = ./../images/profile.jpg;
in {
    # Enable gnome
    services.displayManager.gdm.enable = true;
    services.desktopManager.gnome.enable = true;

    environment.systemPackages = with pkgs; [
        # Basic GNOME apps
        mission-center
        gnome-extension-manager
        loupe
        vlc
        file-roller
        crosspipe
        apostrophe

        # QT Wayland window decorations
        qadwaitadecorations
        qadwaitadecorations-qt6

        # GNOME extensions
        gnomeExtensions.appindicator
        gnomeExtensions.blur-my-shell
        gnomeExtensions.night-theme-switcher
        gnomeExtensions.caffeine
        gnomeExtensions.tiling-shell

        # Wayland tools
        wl-clipboard
    ];

    # Remove unneeded built-in gnome apps
    environment.gnome.excludePackages = with pkgs; [
        cheese eog epiphany simple-scan showtime yelp geary
        gnome-calendar gnome-characters gnome-contacts
        gnome-font-viewer gnome-logs gnome-maps gnome-music
        gnome-system-monitor gnome-connections
        gnome-tour snapshot gnome-console
        gnome-shell-extensions papers
    ];

    # Setup gnome settings
    services.desktopManager.gnome.extraGSettingsOverrides = ''
        [org.gnome.desktop.input-sources]
        sources=[('xkb', 'us'), ('xkb', 'ru')]
        show-all-sources=true

        [org.gnome.desktop.background]
        picture-uri='file://${wallpaperLightImg}'
        picture-uri-dark='file://${wallpaperDarkImg}'

        [org.gnome.desktop.screensaver]
        picture-uri='file://${screensaverImg}'
    '';

    # Set user profile picture
    # AccountsService only shows the icon if Icon= is set in
    # /var/lib/AccountsService/users/${username}, so write that too
    system.activationScripts.accounts-service-icon = ''
        export PATH=${pkgs.coreutils}/bin:${pkgs.gnused}/bin:$PATH

        mkdir -p /var/lib/AccountsService/icons /var/lib/AccountsService/users
        cp ${profileImg} /var/lib/AccountsService/icons/${username}
        chmod 644 /var/lib/AccountsService/icons/${username}

        userfile=/var/lib/AccountsService/users/${username}

        if [ -f "$userfile" ]; then
            grep -q '^Icon=' "$userfile" \
                && sed -i "s|^Icon=.*|Icon=/var/lib/AccountsService/icons/${username}|" "$userfile" \
                || echo "Icon=/var/lib/AccountsService/icons/${username}" >> "$userfile"
        else
            printf '[User]\nIcon=/var/lib/AccountsService/icons/${username}\n' > "$userfile"
        fi
    '';

    # Allow chromium-based apps to run on wayland
    environment.sessionVariables.NIXOS_OZONE_WL = "1";

    # Enable Qt only for the profile plugin paths (qadwaitadecorations).
    qt.enable = true;
}
