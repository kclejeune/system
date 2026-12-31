_: {
  flake.nixosModules.keyd =
    { pkgs, ... }:
    {
      services.keyd = {
        enable = true;
        # Upstream 2.6.0 busy-loops forever in device_grab() at 100% CPU when a
        # keyboard reports a held/stuck key bit during startup or switch restart
        # (rvaiya/keyd#1354). Poll with a 1ms sleep and stop waiting after 1s.
        package = pkgs.keyd.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace src/device.c \
              --replace-fail \
                'int pending_release = 0;' \
                $'int pending_release = 0;\n\tint attempts = 0;' \
              --replace-fail \
                $'if (n == 0)\n\t\t\tbreak;\n\t\telse\n\t\t\tpending_release = 1;' \
                $'if (n == 0)\n\t\t\tbreak;\n\t\tif (++attempts >= 1000) {\n\t\t\tkeyd_log("WARNING: timed out waiting for neutral key state on %s\\n", dev->path);\n\t\t\tbreak;\n\t\t}\n\t\tpending_release = 1;\n\t\tusleep(1000);'
          '';
        });
        keyboards.default = {
          # The wildcard enrolls keyboards only. Add each touchpad's companion
          # button device explicitly so keyd never grabs its multitouch node.
          ids = [
            "*"
            # Framework 13 (stanley): PIXA3854 companion mouse.
            "m:093a:1343:6b8a0faf"
            # Dell Precision 5570 (wally): Elan companion mouse.
            "m:04f3:311c:5519f33b"
          ];
          settings = {
            main.capslock = "overload(control, esc)";
            # macOS-style Ctrl+click. The control layer consumes Ctrl, so clients
            # receive a plain right-button event rather than Ctrl+right-click.
            control.leftmouse = "rightmouse";
          };
        };
      };

      # Silence keyd's "failed to set effective group" warning; upstream's unit
      # drops CAP_SETGID and omits setgid from SystemCallFilter.
      users.groups.keyd = { };
      systemd.services.keyd.serviceConfig = {
        CapabilityBoundingSet = [ "CAP_SETGID" ];
        SystemCallFilter = [ "setgid" ];
      };

      # keyd's uinput device looks like an external USB keyboard, so libinput
      # won't pair it with the touchpad for disable-while-typing. Only the
      # quirk below fixes that (udev ID_INPUT_KEYBOARD_INTEGRATION is ignored);
      # the udev path is cosmetic.
      services.udev.extraRules = ''
        ACTION=="add", KERNEL=="event*", SUBSYSTEM=="input", \
          ATTRS{name}=="keyd virtual keyboard", \
          ENV{ID_PATH}="platform-keyd", \
          ENV{ID_PATH_TAG}="platform-keyd"
      '';

      environment.etc."libinput/local-overrides.quirks".text = ''
        [keyd virtual keyboard]
        MatchName=keyd virtual keyboard
        AttrKeyboardIntegration=internal
      '';
    };
}
