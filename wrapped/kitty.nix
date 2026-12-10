inputs:
{
  config,
  lib,
  wlib,
  pkgs,
  ...
}:
let
  yesNo = value: if value then "yes" else "no";

  settingsValueType =
    with lib.types;
    oneOf [
      str
      bool
      int
      float
    ];

  toKittyConfig = lib.generators.toKeyValue {
    mkKeyValue =
      key: value:
      let
        value' = (if lib.isBool value then yesNo else toString) value;
      in
      "${key} ${value'}";
  };

  toKittyKeybindings = lib.generators.toKeyValue {
    mkKeyValue = key: command: "map ${key} ${command}";
  };
in
{
  imports = [ wlib.modules.default ];

  options = with lib; {
    settings = mkOption {
      type = types.attrsOf settingsValueType;
      default = { };
      description = "Set of config settings.";
    };

    keybindings = mkOption {
      type = types.attrsOf types.str;
      default = { };
      description = "Mapping of keybindings to actions.";
    };

    themeFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = ''
        Apply a Kitty color theme. This option takes the file name of a theme
        in `kitty-themes`, without the `.conf` suffix. See
        <https://github.com/kovidgoyal/kitty-themes/tree/master/themes> for a
        list of themes.
      '';
    };

    extraConfig = mkOption {
      type = types.lines;
      default = "";
      description = "Extra lines appended verbatim to kitty.conf after the keybindings.";
    };

    kittens = mkOption {
      type = types.lazyAttrsOf (types.either types.path types.lines);
      default = { };
      description = "Custom python scripts to include in the config path.";
    };
  };

  config = {
    settings = {
      font_family = "family='MonaspiceAr Nerd Font' features='+calt +liga +ss10 +ss09 +ss08 +ss07'";
      bold_font = "family='MonaspiceKr Nerd Font' style='Bold' features='+calt +liga +ss10 +ss09 +ss08 +ss07'";
      italic_font = "family='MonaspiceRn Nerd Font' style='Regular' features='+calt +liga +ss10 +ss09 +ss08 +ss07'";
      bold_italic_font = "family='MonaspiceRn Nerd Font' style='Bold Italic' features='+calt +liga +ss10 +ss09 +ss08 +ss07'";

      font_size = 11.0;

      active_tab_font_style = "bold";
      inactive_tab_font_style = "normal";

      clear_all_shortcuts = true;
      kitty_mod = "ctrl+shift";

      detect_urls = true;
      url_style = "curly";

      notify_on_cmd_finish = "invisible 10.0 notify";

      allow_remote_control = true;
      listen_on = "unix:@mykitty";

      enabled_layouts = "splits,stack";
    };

    # Window management mirrors nixos/apps/sway.nix with Ctrl standing in for
    # $mod. Sway bindings that would clobber core shell keys (mod+e, mod+r,
    # mod+q -> Ctrl+E/R/Q) live on Ctrl+Shift instead.
    keybindings = {
      # Panes (Sway windows): splits layout, direction chosen like Sway
      "ctrl+enter" = "kitten sway.py new";
      "ctrl+b" = "kitten sway.py splith";
      "ctrl+v" = "kitten sway.py splitv";
      "ctrl+shift+e" = "layout_action rotate";
      "ctrl+f" = "toggle_layout stack";
      "ctrl+shift+q" = "close_window";

      # Focus (passed through to (n)vim when it is the foreground process)
      "ctrl+h" = "kitten pass_keys.py neighboring_window left ctrl+h";
      "ctrl+j" = "kitten pass_keys.py neighboring_window bottom ctrl+j";
      "ctrl+k" = "kitten pass_keys.py neighboring_window top ctrl+k";
      "ctrl+l" = "kitten pass_keys.py neighboring_window right ctrl+l";

      # Move
      "ctrl+shift+h" = "move_window left";
      "ctrl+shift+j" = "move_window down";
      "ctrl+shift+k" = "move_window up";
      "ctrl+shift+l" = "move_window right";

      # Tabs (Sway workspaces); resize mode is in extraConfig below
      "ctrl+1" = "kitten sway.py workspace 1";
      "ctrl+2" = "kitten sway.py workspace 2";
      "ctrl+3" = "kitten sway.py workspace 3";
      "ctrl+4" = "kitten sway.py workspace 4";
      "ctrl+5" = "kitten sway.py workspace 5";
      "ctrl+shift+1" = "kitten sway.py move 1";
      "ctrl+shift+2" = "kitten sway.py move 2";
      "ctrl+shift+3" = "kitten sway.py move 3";
      "ctrl+shift+4" = "kitten sway.py move 4";
      "ctrl+shift+5" = "kitten sway.py move 5";
      "ctrl+shift+t" = "launch --type=tab --cwd=current";
      "ctrl+shift+w" = "close_tab";
      "kitty_mod+right" = "next_tab";
      "kitty_mod+left" = "previous_tab";
      "ctrl+tab" = "select_tab";

      # Not window management
      "kitty_mod+enter" = "launch --cwd=current --type os-window";
      "kitty_mod+u" = "kitten hints --type url --hints-text-color red";
      "kitty_mod+p" = "kitten hints --type path --hints-text-color red";
      "kitty_mod+o" = "kitten hints --type hyperlink";

      "kitty_mod+c" = "copy_to_clipboard";
      "kitty_mod+v" = "paste_from_clipboard";
      "kitty_mod+s" = "paste_from_selection";

      "alt+s" = "show_scrollback";
      "page_up" = "scroll_page_up";
      "page_down" = "scroll_page_down";
      "kitty_mod+home" = "scroll_home";
      "kitty_mod+end" = "scroll_end";

      "ctrl+shift+g" = "show_last_command_output";
      "ctrl+shift+z" = "scroll_to_prompt -1";
      "ctrl+shift+x" = "scroll_to_prompt 1";
    };

    # Sway's resize mode. Lives here because kitty needs the mode declared
    # before its mappings, and attrset keys are emitted alphabetically.
    extraConfig = ''
      map --new-mode resize --on-unknown ignore ctrl+shift+r
      map --mode resize h resize_window narrower
      map --mode resize j resize_window shorter
      map --mode resize k resize_window taller
      map --mode resize l resize_window wider
      map --mode resize left resize_window narrower
      map --mode resize down resize_window shorter
      map --mode resize up resize_window taller
      map --mode resize right resize_window wider
      map --mode resize 0 resize_window reset
      map --mode resize enter pop_keyboard_mode
      map --mode resize esc pop_keyboard_mode
    '';

    themeFile = "tokyo_night_night";

    kittens = {
      "navigate_kitty.py" = ''
        from kittens.tui.handler import result_handler
        from typing import List
        from kitty.boss import Boss

        def main():
          pass

        directions = [ "right", "left", "top", "bottom" ]

        @result_handler(no_ui=True)
        def handle_result(args: List[str], result: str, target_window_id: int, boss: Boss):
          if len(args) == 2 and args[1] in directions:
            boss.active_tab.neighboring_window(args[1])
      '';
      # Sway-style split direction and workspaces on top of the splits layout.
      "sway.py" = ''
        from kittens.tui.handler import result_handler

        # Sway names a split by container orientation, kitty by divider line.
        SPLIT = {"splith": "vsplit", "splitv": "hsplit"}

        def main(args):
            pass

        @result_handler(no_ui=True)
        def handle_result(args, answer, target_window_id, boss):
            window = boss.window_id_map.get(target_window_id)
            tab = window.tabref() if window else boss.active_tab
            if tab is None:
                return
            cmd = args[1]

            if cmd in SPLIT:
                # This module is re-executed on every call, so keep state on the tab.
                tab.sway_split = SPLIT[cmd]
            elif cmd == "new":
                location = getattr(tab, "sway_split", "split")
                boss.combine(f"launch --cwd=current --location={location}", window)
            elif cmd in ("workspace", "move"):
                n = int(args[2])
                tm = tab.tab_manager_ref()
                tabs = list(tm.tabs_to_be_shown_in_tab_bar)
                target = tabs[n - 1] if n <= len(tabs) else None
                if cmd == "workspace":
                    if target is not None:
                        tm.set_active_tab(target)
                    else:
                        boss.combine("launch --type=tab --cwd=current", window)
                elif window is not None and target is not tab:
                    boss._move_window_to(
                        window, target_tab_id=target.id if target else "new"
                    )
      '';
      "pass_keys.py" = ''
        import re
        from kittens.tui.handler import result_handler
        from kitty.key_encoding import KeyEvent, parse_shortcut

        VIM_ID = "n?vim"

        def is_window_vim(window):
            fp = window.child.foreground_processes
            return any(
                re.search(VIM_ID, p["cmdline"][0] if len(p["cmdline"]) else "", re.I)
                for p in fp
            )

        def encode_key_mapping(window, key_mapping):
            mods, key = parse_shortcut(key_mapping)
            event = KeyEvent(
                mods=mods,
                key=key,
                shift=bool(mods & 1),
                alt=bool(mods & 2),
                ctrl=bool(mods & 4),
                super=bool(mods & 8),
                hyper=bool(mods & 16),
                meta=bool(mods & 32),
            ).as_window_system_event()

            return window.encoded_key(event)

        def main():
            pass

        @result_handler(no_ui=True)
        def handle_result(args, result, target_window_id, boss):
            window = boss.window_id_map.get(target_window_id)
            direction = args[2]
            key_mapping = args[3]

            if window is None:
                return
            if is_window_vim(window):
                for keymap in key_mapping.split(">"):
                    encoded = encode_key_mapping(window, keymap)
                    window.write_to_child(encoded)
            else:
                boss.active_tab.neighboring_window(direction)
      '';
    };

    env = {
      KITTY_CONFIG_DIRECTORY = toString (
        pkgs.linkFarm "kitty-merged-config" (
          let
            entry = name: path: { inherit name path; };

            configEntry = entry "kitty.conf" (
              pkgs.writeText "kitty.conf" ''
                include ${pkgs.kitty-themes}/share/kitty-themes/themes/${config.themeFile}.conf
                ${toKittyConfig config.settings}
                ${toKittyKeybindings config.keybindings}
                ${config.extraConfig}
              ''
            );

            kittenEntries = lib.mapAttrsToList (
              name: content: entry "${name}" (pkgs.writeText name content)
            ) config.kittens;
          in
          [ configEntry ] ++ kittenEntries
        )
      );
    };

    package = lib.mkDefault pkgs.kitty;
    extraPackages = with pkgs; [ kitty-themes ];
  };
}
