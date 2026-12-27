-- Spring Boot integration on top of the LazyVim `lang.java` extra (java.lua)
-- and kotlin.lua.
--
-- Adds the official Spring Boot language server and its jdtls extensions:
-- property and YAML completion, bean and request-mapping navigation, and
-- Spring-specific diagnostics. Also defines the <leader>j run/build keymaps.

-- Project detection and the task list are shared with overseer.lua and
-- gradle.lua through lua/util/jvm.lua.
local jvm = require("util.jvm")

---@alias jvm.Args string[]|fun(root: string): string[]

--- Run a Gradle task or Maven goal for the current project.
---
--- Opens a tmux split, or a Snacks terminal outside tmux. Arguments are lists
--- (shell-escaped here), or functions of the project root for tasks that
--- depend on it.
---@param gradle jvm.Args Arguments when the project uses Gradle.
---@param maven jvm.Args Arguments when the project uses Maven.
local function run_task(gradle, maven)
  local root = jvm.root()
  if not root then
    return vim.notify("No Gradle/Maven project root found", vim.log.levels.WARN)
  end
  local tool = jvm.tool(root)
  local args = tool.gradle and gradle or maven
  if type(args) == "function" then
    args = args(root)
  end
  local cmd = table.concat(vim.tbl_map(vim.fn.shellescape, vim.list_extend({ tool.bin }, args)), " ")
  if vim.env.TMUX then
    vim.system({
      "tmux",
      "split-window",
      "-v",
      "-l",
      "30%",
      "-c",
      root,
      cmd .. [[; printf '\n[exit %s] press enter to close' "$?"; read -r _]],
    })
  else
    Snacks.terminal(cmd, { cwd = root })
  end
end

--- Test target for filtered JUnit runs in Kotlin buffers.
---
--- Java tests go through neotest-java instead. Backticks are stripped from
--- test names; the spaces they allow are kept, and the caller shell-escapes them.
---@param nearest boolean Also return the function enclosing the cursor.
---@return string fqn Fully-qualified class name of the current file.
---@return string? fn Name of the enclosing test function, when `nearest` is set.
local function kotlin_test_target(nearest)
  local fqn = vim.fn.expand("%:t:r")
  for _, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, 50, false)) do
    local pkg = l:match("^%s*package%s+([%w_%.]+)")
    if pkg then
      fqn = pkg .. "." .. fqn
      break
    end
  end
  if not nearest then
    return fqn
  end
  local ok, node = pcall(vim.treesitter.get_node)
  node = ok and node or nil
  while node and node:type() ~= "function_declaration" do
    node = node:parent()
  end
  if node then
    for child in node:iter_children() do
      if child:type() == "simple_identifier" then
        return fqn, (vim.treesitter.get_node_text(child, 0):gsub("`", ""))
      end
    end
  end
  return fqn
end

--- Gradle test task scoped to the module that owns the current buffer.
---
--- In a multimodule project a bare `gradlew test --tests X` fails in every
--- module without a matching test.
---@param root string Gradle project root.
---@return string task "test" at the root, otherwise e.g. "core:api:test".
local function gradle_test_task(root)
  local build_file = vim.fs.find({ "build.gradle.kts", "build.gradle" }, {
    path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)),
    upward = true,
    stop = vim.fs.dirname(root),
  })[1]
  local module_dir = build_file and vim.fs.dirname(build_file)
  if not module_dir or module_dir == root then
    return "test"
  end
  return (module_dir:sub(#root + 2):gsub("/", ":")) .. ":test"
end

--- Run the current Kotlin test class, or only the test under the cursor.
---@param nearest boolean Run only the enclosing test function.
local function run_kotlin_test(nearest)
  local fqn, fn = kotlin_test_target(nearest)
  run_task(function(root)
    return { gradle_test_task(root), "--tests", fn and (fqn .. "." .. fn) or fqn }
  end, {
    "test",
    -- Surefire fails modules with no matching test unless told otherwise.
    "-Dsurefire.failIfNoSpecifiedTests=false",
    "-Dtest=" .. (fn and (fqn .. "#" .. fn) or fqn),
  })
end

return {
  -- Spring Boot language server (vscode-spring-boot-tools, through Mason).
  -- The plugin ships lsp/spring-boot.lua, and setup() calls
  -- vim.lsp.enable("spring-boot"); opts.server is merged on top of it (the
  -- highest priority in the vim.lsp.config chain). The shipped filetypes are
  -- java/yaml/jproperties only, so kotlin is added here.
  {
    "JavaHello/spring-boot.nvim",
    ft = { "java", "kotlin", "yaml", "jproperties" },
    dependencies = {
      { "mason-org/mason.nvim", opts = { ensure_installed = { "vscode-spring-boot-tools" } } },
    },
    -- The run/build keymaps do not need the plugin, so they are set from init
    -- (at startup) rather than from config (on the first filetype load).
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "java", "kotlin" },
        group = vim.api.nvim_create_augroup("spring_boot_run_keys", { clear = true }),
        callback = function(ev)
          ---@param lhs string
          ---@param fn function
          ---@param desc? string
          local function map(lhs, fn, desc)
            vim.keymap.set("n", lhs, fn, { buffer = ev.buf, desc = desc })
          end
          for _, task in ipairs(jvm.TASKS) do
            if task.key then
              map(task.key, function()
                run_task(task.gradle, task.maven)
              end, task.desc)
            end
          end
          if ev.match == "kotlin" then
            map("<leader>jT", function()
              run_kotlin_test(false)
            end, "Test Class (JUnit)")
            map("<leader>jn", function()
              run_kotlin_test(true)
            end, "Test Nearest (JUnit)")
          end
        end,
      })
    end,
    -- Install spring-boot's workspace/executeClientCommand handler before
    -- setup(). Otherwise setup() calls require("jdtls") to look for
    -- nvim-jdtls's handler, which lazy-loads nvim-jdtls, and the java extra
    -- then attaches jdtls to the current (YAML or Kotlin) buffer. nvim-jdtls
    -- keeps a handler that is already set; its own replies to void commands
    -- with no result, which Neovim 0.13 rejects.
    config = function(_, opts)
      local spring_boot = require("spring_boot")
      vim.lsp.handlers["workspace/executeClientCommand"] = spring_boot.execute_client_command
      spring_boot.setup(opts)
    end,
    opts = {
      -- The server needs Java 21+. Without java_cmd it uses JAVA_HOME, which
      -- jenv sets to the project's JDK (17 in some projects), and fails to load.
      java_cmd = jvm.server_java(),
      server = {
        filetypes = { "java", "kotlin", "yaml", "jproperties" },
        -- Replaces (rather than wraps) the shipped on_init, so its body is
        -- called first.
        --
        -- Drops hoverProvider: the Spring Boot LS answers textDocument/hover
        -- for every symbol (not only @Value and bean references) but returns an
        -- empty result outside its own domain, which pops up as a second,
        -- empty noice hover window next to jdtls's real Javadoc one.
        on_init = function(client, init_result)
          require("spring_boot.util").boot_ls_init(client, init_result)
          client.server_capabilities.hoverProvider = nil
        end,
      },
    },
  },

  -- Label for the <leader>j group (run keys here, gradle.lua, overseer.lua).
  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>j", group = "jvm", mode = "n" } } },
  },

  -- Append the Spring Boot jdtls extension jars to the bundles the java extra
  -- builds (java-debug-adapter and java-test). opts.jdtls receives the final
  -- config right before start_or_attach.
  {
    "mfussenegger/nvim-jdtls",
    optional = true,
    -- A function rather than a table: java.lua also sets opts.jdtls, and a
    -- table here would replace it wholesale instead of composing with it.
    opts = function(_, opts)
      local prev = opts.jdtls
      opts.jdtls = function(config)
        if type(prev) == "function" then
          config = prev(config) or config
        elseif prev then
          config = vim.tbl_deep_extend("force", config, prev)
        end
        local ok, spring_boot = pcall(require, "spring_boot")
        if ok then
          config.init_options = config.init_options or {}
          config.init_options.bundles =
            vim.list_extend(config.init_options.bundles or {}, spring_boot.java_extensions())
        end
        return config
      end
    end,
  },
}
