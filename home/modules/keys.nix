# Shared by sway and kitty. Arrows navigate too, except where text input owns them.
{ lib }:
rec {
  swayModifier = "Mod4";
  terminalKey = modifiers: key: "${modifiers}+${lib.toLower key}";
  terminal = terminalKey "ctrl+shift";
  terminalMove = terminalKey "ctrl+shift+alt";

  left = "h";
  down = "j";
  up = "k";
  right = "l";
  arrows = {
    left = "Left";
    down = "Down";
    up = "Up";
    right = "Right";
  };

  newWindow = "Return";
  closeWindow = "q";
  back = "Tab";

  newTab = "t";
  closeTab = "w";
  detachTab = "b";

  pageUp = "Page_Up";
  pageDown = "Page_Down";
  scrollback = "s";
  copy = "c";
  paste = "v";
  fontUp = "i";
  fontDown = "o";
}
