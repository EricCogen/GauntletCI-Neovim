# GauntletCI for Neovim

Neovim plugin that runs GauntletCI behavioral change risk detection on .NET commits and
surfaces findings as native `vim.diagnostic` entries.

## Requirements

- Neovim 0.9+
- GauntletCI CLI: `dotnet tool install -g GauntletCI`

## Installation

### lazy.nvim

```lua
{
  "EricCogen/GauntletCI-Neovim",
  ft = { "cs" },
  opts = {
    sensitivity = "balanced",
    analyze_on_save = false,
  },
}
```

### packer.nvim

```lua
use {
  "EricCogen/GauntletCI-Neovim",
  config = function()
    require("gauntletci").setup({
      sensitivity = "balanced",
      analyze_on_save = false,
    })
  end,
}
```

## Commands

| Command | Description |
|---------|-------------|
| `:GauntletCIAnalyze` | Run analysis on the current commit |
| `:GauntletCIClear` | Clear all GauntletCI diagnostics |

## Configuration

```lua
require("gauntletci").setup({
  -- Path to gauntletci executable (default: "gauntletci", must be on PATH)
  executable = "gauntletci",
  -- "strict" | "balanced" | "permissive"
  sensitivity = "balanced",
  -- Run automatically when a .cs file is saved
  analyze_on_save = false,
  -- Disable LLM enrichment (recommended for fast local analysis)
  no_llm = true,
})
```

## Keymaps example

```lua
vim.keymap.set("n", "<leader>ga", "<cmd>GauntletCIAnalyze<cr>", { desc = "GauntletCI: analyze" })
vim.keymap.set("n", "<leader>gx", "<cmd>GauntletCIClear<cr>",   { desc = "GauntletCI: clear" })
```

## Links

- [Documentation](https://gauntletci.com/docs/integrations/neovim)
- [GauntletCI engine](https://github.com/EricCogen/GauntletCI)
