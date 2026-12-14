{
  #treesitter is generally great for things where you need the structure of the respective programming language.
  programs.nixvim.plugins = {
    treesitter = {
      enable = true;
      nixGrammars = true;
      nixvimInjections = true;
      highlight = {
        enable = true;
        disable = [ "latex" ];
      };
      indent.enable = true;
      # Hide code in foldings and allow expanding
      folding.enable = true;
    };

  };
}
