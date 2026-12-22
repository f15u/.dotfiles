{
  flake.modules.homeManager.helix = {pkgs, ...}: {
    programs.helix = {
      enable = true;
      defaultEditor = true;

      settings = {
        theme = "default";
        editor = {
          line-number = "relative";
          cursorline = true;
          color-modes = true;
          bufferline = "multiple";
          auto-save = true;
          end-of-line-diagnostics = "hint";
          inline-diagnostics.cursor-line = "warning";
          cursor-shape = {
            insert = "bar";
            normal = "block";
            select = "underline";
          };
          indent-guides.render = true;
        };
        editor.file-picker.hidden = false;
      };

      languages = {
        language-server = {
          nil.command = "${pkgs.nil}/bin/nil";
          typescript-language-server.command = "${pkgs.typescript-language-server}/bin/typescript-language-server";
          marksman.command = "${pkgs.marksman}/bin/marksman";
          yaml-language-server.command = "${pkgs.yaml-language-server}/bin/yaml-language-server";
          vscode-json-language-server.command = "${pkgs.vscode-langservers-extracted}/bin/vscode-json-language-server";
        };
        language = [
          {
            name = "nix";
            auto-format = true;
            formatter.command = "${pkgs.alejandra}/bin/alejandra";
          }
          {
            name = "typescript";
            auto-format = true;
            formatter = {
              command = "${pkgs.prettier}/bin/prettier";
              args = ["--parser" "typescript"];
            };
          }
          {
            name = "javascript";
            auto-format = true;
            formatter = {
              command = "${pkgs.prettier}/bin/prettier";
              args = ["--parser" "babel"];
            };
          }
          {
            name = "markdown";
            auto-format = true;
            formatter = {
              command = "${pkgs.prettier}/bin/prettier";
              args = ["--parser" "markdown"];
            };
          }
          {
            name = "yaml";
            auto-format = true;
            formatter = {
              command = "${pkgs.prettier}/bin/prettier";
              args = ["--parser" "yaml"];
            };
          }
          {
            name = "json";
            auto-format = true;
            formatter = {
              command = "${pkgs.prettier}/bin/prettier";
              args = ["--parser" "json"];
            };
          }
        ];
      };
    };
  };
}
