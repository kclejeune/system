{ inputs, ... }:
{
  flake.homeModules.sonora = _: {
    imports = [ inputs.sonora.homeModules.default ];

    # Merged into ~/.config/sonora/settings.json on switch and on each launch;
    # keys set in the app and left out here are kept.
    programs.sonora = {
      enable = true;
      settings = {
        provider = "apple";
        gapless = true;
        close_to_tray = true;
        appearance.theme = "system";
      };
    };
  };
}
