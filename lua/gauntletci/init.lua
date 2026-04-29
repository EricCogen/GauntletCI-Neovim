local config = require("gauntletci.config")
local analyzer = require("gauntletci.analyzer")

local M = {}

local ns_id = nil

local function get_ns()
  if not ns_id then
    ns_id = vim.api.nvim_create_namespace(config.options.namespace or "gauntletci")
  end
  return ns_id
end

local function find_root()
  -- Walk up from cwd to find a .sln / .slnx / .csproj
  local cwd = vim.fn.getcwd()
  local markers = { "*.sln", "*.slnx", "*.csproj" }
  for _, marker in ipairs(markers) do
    local found = vim.fn.findfile(marker, cwd .. ";")
    if found ~= "" then
      return vim.fn.fnamemodify(found, ":h")
    end
  end
  return cwd
end

function M.setup(opts)
  config.setup(opts)
end

function M.analyze()
  local opts = config.options
  local root = find_root()

  vim.notify("GauntletCI: analyzing...", vim.log.levels.INFO)

  local result, err = analyzer.run(root, opts)
  if err then
    vim.notify("GauntletCI: " .. err, vim.log.levels.ERROR)
    return
  end

  -- Clear existing diagnostics
  vim.diagnostic.reset(get_ns())

  if not result.hasFindings then
    vim.notify(
      string.format("GauntletCI: no findings (%d rules evaluated).", result.rulesEvaluated or 0),
      vim.log.levels.INFO
    )
    return
  end

  -- Group findings by file path
  local by_file = {}
  for _, finding in ipairs(result.findings or {}) do
    local fp = finding.filePath
    if fp then
      if not path.isabs(fp) then
        fp = root .. "/" .. fp
      end
      if not by_file[fp] then
        by_file[fp] = {}
      end
      table.insert(by_file[fp], finding)
    end
  end

  -- Push diagnostics per buffer
  local diag_count = 0
  for filepath, findings in pairs(by_file) do
    local bufnr = vim.fn.bufnr(filepath)
    if bufnr == -1 then
      bufnr = vim.fn.bufadd(filepath)
    end
    local diagnostics = {}
    for _, finding in ipairs(findings) do
      table.insert(diagnostics, analyzer.finding_to_diagnostic(finding, bufnr))
      diag_count = diag_count + 1
    end
    vim.diagnostic.set(get_ns(), bufnr, diagnostics)
  end

  vim.notify(
    string.format(
      "GauntletCI: %d finding(s) from %d rules.",
      #result.findings,
      result.rulesEvaluated or 0
    ),
    vim.log.levels.WARN
  )
end

function M.clear()
  vim.diagnostic.reset(get_ns())
  vim.notify("GauntletCI: findings cleared.", vim.log.levels.INFO)
end

-- User commands
vim.api.nvim_create_user_command("GauntletCIAnalyze", function()
  M.analyze()
end, { desc = "Run GauntletCI analysis on current commit" })

vim.api.nvim_create_user_command("GauntletCIClear", function()
  M.clear()
end, { desc = "Clear GauntletCI diagnostics" })

return M
