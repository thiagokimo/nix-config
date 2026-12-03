# Music: the MPD daemon plays ~/Media/Music (the XDG Music folder), and rmpc
# is the terminal client. mpd-mpris exposes playback over MPRIS.
{
  flake.modules.homeManager.desktop = {
    services.mpd = {
      enable = true;
      extraConfig = ''
        audio_output {
          type "pipewire"
          name "PipeWire"
        }
      '';
    };

    services.mpd-mpris.enable = true;

    programs.rmpc.enable = true;
  };
}
