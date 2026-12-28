# The few settings that aren't NixOS's own. They are lists that apps add themselves to, so
# that everything about an app can be in one file. Other files read them, from all machines.
{
  home,
  lib,
  machines,
  ...
}:
let
  inherit (lib) mkOption types;
in
{
  options = {
    # Read by start-page.nix.
    tiles = mkOption {
      type = types.attrsOf (types.attrsOf types.str);
      default = { };
      example.Recipes = {
        href = "https://recipes.home.arpa";
        icon = "mdi-silverware-fork-knife";
        description = "Meal plans and shopping lists";
      };
      description = "Links on the start page, by their title. Icons: https://pictogrammers.com/library/mdi/";
    };

    # Read by backup.nix.
    backup = mkOption {
      type = types.attrsOf (types.listOf types.str);
      default = { };
      example.mealie = [ "mealie" ];
      description = "Folders in /var/lib to back up, each with the services that must stop while it is copied.";
    };

    # Read by sign-on.nix.
    signOn = {
      clients = mkOption {
        type = types.attrsOf (
          types.submodule {
            options = {
              name = mkOption {
                type = types.str;
                description = "What people see when they sign in.";
              };
              callbackURLs = mkOption {
                type = types.listOf types.str;
                description = "Where the app wants people back after signing in.";
              };
            };
          }
        );
        default = { };
        description = "Apps on this machine that people can sign in to with a passkey.";
      };
      here = mkOption {
        type = types.bool;
        default = false;
        description = "Whether Pocket ID runs on this machine. sign-on.nix sets it.";
      };
    };
  };

  # Apps ask for `signOn` to find out whether sign-on is switched on, on any machine.
  config._module.args.signOn = {
    enabled = lib.any (machine: machine.signOn.here) (lib.attrValues machines);
    url = "https://id.${home.domain}";
  };
}
