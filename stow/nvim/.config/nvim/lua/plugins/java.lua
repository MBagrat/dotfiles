-- Java/JVM tooling on top of the LazyVim `lang.java` extra.
--
-- jdtls itself (with the Lombok agent and the debug and test adapters) comes
-- from the extra. Spring Boot integration lives in spring.lua and Kotlin
-- tooling in kotlin.lua.

--- Installed Amazon Corretto JDKs as jdtls `java.configuration.runtimes`.
---
--- jdtls runs on the newest JDK, and projects targeting an older
--- sourceCompatibility resolve against the matching runtime. Only installed
--- JDKs are listed, because jdtls warns about every missing path on startup.
--- The newest one is marked as the default.
---@return table[] runtimes Entries of the form { name = "JavaSE-21", path = "…", default? = true }.
local function corretto_runtimes()
  local runtimes = {}
  for _, rt in ipairs({
    { "JavaSE-1.8", 8 },
    { "JavaSE-11", 11 },
    { "JavaSE-17", 17 },
    { "JavaSE-21", 21 },
    { "JavaSE-25", 25 },
  }) do
    local path = ("/Library/Java/JavaVirtualMachines/amazon-corretto-%d.jdk/Contents/Home"):format(rt[2])
    if vim.uv.fs_stat(path) then
      table.insert(runtimes, { name = rt[1], path = path })
    end
  end
  if #runtimes > 0 then
    runtimes[#runtimes].default = true
  end
  return runtimes
end

return {
  {
    "mfussenegger/nvim-jdtls",
    optional = true,
    opts = function(_, opts)
      -- Bigger heap and a low-pause GC: multimodule Gradle imports thrash the
      -- default heap.
      vim.list_extend(opts.cmd, { "--jvm-arg=-Xmx2g", "--jvm-arg=-XX:+UseZGC" })

      -- Run jdtls itself on Java 21+ regardless of the project's jenv JDK; the
      -- project still compiles against its own version through the runtimes below.
      local java = require("util.jvm").server_java()
      if java then
        vim.list_extend(opts.cmd, { "--java-executable", java })
      end

      -- The main-class scan on attach is very slow on multimodule projects;
      -- launching goes through <leader>jr / <leader>jd plus attach instead.
      opts.dap_main = false

      -- Unlock decompiled-class navigation and the advanced refactorings
      -- (extract interface, move member, hashCode/equals generation prompts).
      -- spring.lua also sets opts.jdtls (bundle jars), so compose with any
      -- existing value instead of replacing it.
      local prev = opts.jdtls
      opts.jdtls = function(config)
        config.init_options = config.init_options or {}
        config.init_options.extendedClientCapabilities = vim.tbl_deep_extend(
          "force",
          require("jdtls").extendedClientCapabilities,
          { resolveAdditionalTextEditsSupport = true }
        )
        if type(prev) == "function" then
          return prev(config) or config
        end
        return prev and vim.tbl_deep_extend("force", config, prev) or config
      end

      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          configuration = {
            updateBuildConfiguration = "interactive",
            runtimes = corretto_runtimes(),
          },
          -- IntelliJ-style Eclipse formatter profile, vendored in the java stow
          -- package as the single source of truth. Import the same file into
          -- IntelliJ via Code Style > Import Scheme > Eclipse XML Profile.
          format = {
            enabled = true,
            settings = {
              url = vim.fn.expand("~/.config/java/eclipse-java-intellij-style.xml"),
              profile = "IntelliJStyle",
            },
            comments = { enabled = true },
          },
          -- Go-to-definition into dependencies lands in real sources with
          -- Javadoc; Fernflower decompiles the rest.
          eclipse = { downloadSources = true },
          maven = { downloadSources = true },
          import = {
            gradle = { enabled = true, wrapper = { enabled = true } },
            maven = { enabled = true },
          },
          references = { includeDecompiledSources = true },
          contentProvider = { preferred = "fernflower" },

          -- IntelliJ-style code lenses showing reference and implementation
          -- counts. implementationCodeLens was renamed twice upstream: from the
          -- plural `implementationsCodeLens.enabled` boolean, to the singular
          -- `implementationCodeLens.enabled`, to this string enum in jdtls 1.38
          -- (Dec 2024). The old key names are now silently ignored.
          referencesCodeLens = { enabled = true, includeFields = true },
          implementationCodeLens = "all",
          signatureHelp = { enabled = true, description = { enabled = true } },

          compile = { nullAnalysis = { mode = "automatic" } },
          completion = {
            -- IntelliJ-style chain completion: suggests getter chains that
            -- produce the expected type (e.g. completing a String parameter
            -- offers foo.getBar().getName()). Off by default because it can be
            -- noisy on very large types; it only runs on an explicit request.
            chain = { enabled = true },
            favoriteStaticMembers = {
              "org.assertj.core.api.Assertions.*",
              "org.assertj.core.api.BDDAssertions.*",
              "org.junit.jupiter.api.Assertions.*",
              "org.junit.jupiter.api.Assumptions.*",
              "org.junit.jupiter.api.DynamicTest.*",
              "org.mockito.Mockito.*",
              "org.mockito.ArgumentMatchers.*",
              "org.mockito.BDDMockito.*",
              "org.hamcrest.MatcherAssert.assertThat",
              "org.hamcrest.Matchers.*",
              "org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*",
              "org.springframework.test.web.servlet.result.MockMvcResultMatchers.*",
              "org.springframework.test.web.servlet.result.MockMvcResultHandlers.*",
              "java.util.Objects.requireNonNull",
              "java.util.Objects.requireNonNullElse",
            },
            filteredTypes = { "com.sun.*", "io.micrometer.shaded.*", "java.awt.*", "jdk.*", "sun.*" },
            -- IntelliJ IDEA's default layout: all other imports, then javax,
            -- java, and static imports last ("" = all others, "#" = static).
            importOrder = { "", "javax", "java", "#" },
          },
          -- Never collapse imports into wildcards.
          sources = {
            organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 },
          },

          codeGeneration = {
            toString = {
              template = "${object.className}{${member.name()}=${member.value}, ${otherMembers}}",
            },
            hashCodeEquals = { useJava7Objects = true },
            useBlocks = true,
          },

          inlayHints = {
            parameterNames = { enabled = "all" },
            -- Show inferred `var` types inline, e.g. var foo /* :Path */ =
            -- Path.of(...). Off by default; complements parameterNames above.
            variableTypes = { enabled = true },
          },
        },
      })
    end,
  },

  -- Language servers for Gradle build files and Maven pom.xml.
  {
    "neovim/nvim-lspconfig",
    opts = { servers = { gradle_ls = {}, lemminx = {} } },
  },

  -- Highlighting for build.gradle (Groovy) and *.properties files.
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "groovy", "properties" } },
  },

  -- Run Java tests through the neotest UI (`test.core` extra) instead of the
  -- raw jdtls DAP runner: it is Maven/Gradle multimodule aware, loads
  -- application-test.yml and manages its own JUnit console jar.
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = { "rcasia/neotest-java" },
    opts = { adapters = { ["neotest-java"] = {} } },
  },
}
