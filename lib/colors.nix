rec {
  hexToDec = h: let
    mapping = {
      "0" = 0;
      "1" = 1;
      "2" = 2;
      "3" = 3;
      "4" = 4;
      "5" = 5;
      "6" = 6;
      "7" = 7;
      "8" = 8;
      "9" = 9;
      "a" = 10;
      "b" = 11;
      "c" = 12;
      "d" = 13;
      "e" = 14;
      "f" = 15;
      "A" = 10;
      "B" = 11;
      "C" = 12;
      "D" = 13;
      "E" = 14;
      "F" = 15;
    };
    c1 = builtins.substring 0 1 h;
    c2 = builtins.substring 1 1 h;
  in
    (mapping.${c1} * 16) + mapping.${c2};

  hexToRgb = hex: let
    r = hexToDec (builtins.substring 0 2 hex);
    g = hexToDec (builtins.substring 2 2 hex);
    b = hexToDec (builtins.substring 4 2 hex);
  in "${toString r};${toString g};${toString b}";

  decToHex = n: let
    digits = "0123456789abcdef";
    digit = i: builtins.substring i 1 digits;
  in
    digit (n / 16) + digit (n - (n / 16) * 16);

  # The palette of a base16 scheme file, as { base00 = "1d2021"; ... } in bare
  # hex. For NixOS modules, which don't have Stylix's colors.
  palette = file: let
    entry = line: builtins.match " *(base0[0-9A-F]): *\"#?([0-9a-fA-F]{6})\".*" line;
    entries = builtins.filter (e: e != null) (map entry (builtins.filter builtins.isString (builtins.split "\n" (builtins.readFile file))));
  in
    builtins.listToAttrs (map (e: {
        name = builtins.elemAt e 0;
        value = builtins.elemAt e 1;
      })
      entries);

  # Blends two bare hex colors: amount 0 gives `a`, 1 gives `b`.
  mix = a: b: amount: let
    channel = i: let
      x = hexToDec (builtins.substring i 2 a);
      y = hexToDec (builtins.substring i 2 b);
    in
      decToHex (builtins.floor (x + (y - x) * amount + 0.5));
  in
    channel 0 + channel 2 + channel 4;
}
