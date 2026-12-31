{ lib }:

let
  quote = value: "'" + lib.replaceStrings [ "'" ] [ "'\\''" ] value + "'";
  toValue = value: if lib.isBool value then (if value then "1" else "0") else toString value;
  renderOption =
    name: value:
    if lib.isList value then
      lib.concatMapStrings (item: "\tlist ${name} ${quote (toValue item)}\n") value
    else
      "\toption ${name} ${quote (toValue value)}\n";
in
{
  toUci = lib.concatMapStrings (
    section:
    "\nconfig ${section._type}${lib.optionalString (section ? _name) " ${quote section._name}"}\n"
    + lib.concatStrings (
      lib.mapAttrsToList renderOption (
        lib.filterAttrs (_: value: value != null) (
          removeAttrs section [
            "_type"
            "_name"
          ]
        )
      )
    )
  );
}
