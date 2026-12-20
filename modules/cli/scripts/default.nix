{
  den.aspects.cli.scripts.homeManager = { config, ... }: {
    home.file.".local/scripts" = config.dots.live "modules/cli/scripts/_bin";
  };
}
