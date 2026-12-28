{
  den.aspects.dev.markdown.homeManager = { config, pkgs, ... }: {
    home = {
      packages = [ pkgs.rumdl ];
      # otherwise it leaves a .rumdl_cache folder in every project
      sessionVariables.RUMDL_CACHE_DIR = "${config.xdg.cacheHome}/rumdl";
    };
  };
}
