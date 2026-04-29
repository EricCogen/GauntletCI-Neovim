local M = {}

local SEVERITY_MAP = {
  [0] = vim.diagnostic.severity.INFO,
  [1] = vim.diagnostic.severity.HINT,
  [2] = vim.diagnostic.severity.WARN,
  [3] = vim.diagnostic.severity.ERROR,
}

-- Run gauntletci analyze --output json and return parsed table or nil + error string
function M.run(cwd, opts)
  local args = {
    opts.executable,
    "analyze",
    "--output", "json",
    "--no-banner",
    "--sensitivity", opts.sensitivity,
  }
  if opts.no_llm then
    table.insert(args, "--no-llm")
  end

  local stdout_lines = {}
  local stderr_lines = {}
  local done = false
  local exit_code = 0

  vim.fn.jobstart(args, {
    cwd = cwd,
    on_stdout = function(_, data)
      for _, line in ipairs(data) do
        if line ~= "" then
          table.insert(stdout_lines, line)
        end
      end
    end,
    on_stderr = function(_, data)
      for _, line in ipairs(data) do
        if line ~= "" then
          table.insert(stderr_lines, line)
        end
      end
    end,
    on_exit = function(_, code)
      exit_code = code
      done = true
    end,
  })

  -- Wait for job (synchronous-ish via vim.wait)
  vim.wait(30000, function()
    return done
  end, 50)

  if not done then
    return nil, "GauntletCI timed out"
  end

  -- exit 0 = no findings, exit 1 = findings present - both valid
  if exit_code ~= 0 and exit_code ~= 1 then
    local err = table.concat(stderr_lines, "\n")
    return nil, string.format("GauntletCI exited %d: %s", exit_code, err)
  end

  local raw = table.concat(stdout_lines, "\n")
  local ok, parsed = pcall(vim.fn.json_decode, raw)
  if not ok then
    return nil, "Failed to parse GauntletCI JSON output"
  end

  return parsed, nil
end

-- Convert a GauntletCI finding to a vim.diagnostic entry
function M.finding_to_diagnostic(finding, bufnr)
  local severity = SEVERITY_MAP[finding.severity] or vim.diagnostic.severity.INFO
  local lnum = (finding.line or 1) - 1
  if lnum < 0 then lnum = 0 end

  local message = finding.summary
  if finding.suggested_action and finding.suggested_action ~= "" then
    message = message .. " Action: " .. finding.suggested_action
  end

  return {
    bufnr = bufnr,
    lnum = lnum,
    col = 0,
    severity = severity,
    message = message,
    source = "GauntletCI",
    code = finding.ruleId,
  }
end

return M
