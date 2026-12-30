{ pkgs, ... }:
pkgs.tesseract.override {
  enableLanguages = [
    "eng"
    "tur"
  ];
}
