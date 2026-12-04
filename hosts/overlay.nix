{ inputs, ... }:

{
  nixpkgs.overlays = [
    (final: prev: {
      stable = import inputs.nixpkgs-stable {
        inherit (prev.stdenv.hostPlatform) system;
        config.allowUnfree = true;
      };
      
      # Eclipse renders hovers/Javadoc with WebKitGTK, which draws black boxes
      # under Wayland unless its DMABUF/compositing renderer is disabled.
      eclipse-java-429 =
        let
          eclipse = (import inputs.nixpkgs-eclipse {
            inherit (prev.stdenv.hostPlatform) system;
          }).eclipses.eclipse-modeling;
        in
        prev.symlinkJoin {
          name = "eclipse-modeling-wayland";
          paths = [ eclipse ];
          nativeBuildInputs = [ prev.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/eclipse \
              --set WEBKIT_DISABLE_DMABUF_RENDERER 1 \
              --set WEBKIT_DISABLE_COMPOSITING_MODE 1
          '';
        };

      yazi = (import inputs.nixpkgs-yazi {
        inherit (prev.stdenv.hostPlatform) system;
      }).yazi;

      focus = inputs.focus.packages.${prev.stdenv.hostPlatform.system}.default;
      drill = inputs.drill.packages.${prev.stdenv.hostPlatform.system}.default;
    })
  ];
}
