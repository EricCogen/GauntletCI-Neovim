local M = {}

M.defaults = {
  -- Path to the gauntletci executable. Must be on PATH if not specified.
  executable = "gauntletci",
  -- Risk sensitivity: "strict" | "balanced" | "permissive"
  sensitivity = "balanced",
  -- Run analysis automatically on BufWritePost for .cs files
  analyze_on_save = false,
  -- Disable LLM enrichment for fast local analysis
  no_llm = true,
  -- Namespace for diagnostics
  namespace = "gauntletci",
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})

  if M.options.analyze_on_save then
    vim.api.nvim_create_autocmd("BufWritePost", {
      pattern = "*.cs",
      callback = function()
        require("gauntletci").analyze()
      end,
      desc = "GauntletCI: analyze on save",
    })
  end
end

return M
