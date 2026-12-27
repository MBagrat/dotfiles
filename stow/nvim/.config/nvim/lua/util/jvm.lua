-- util.jvm: shared Gradle/Maven project detection and task list.
--
-- Used by spring.lua (<leader>j keymaps), overseer.lua (task templates) and
-- gradle.lua.

local M = {}

--- Files that mark the root of a Gradle or Maven project.
---@type string[]
M.ROOT_MARKERS = { "gradlew", "mvnw", "settings.gradle.kts", "settings.gradle", "pom.xml" }

--- Root directory of the Gradle or Maven project containing `source`.
---@param source? integer|string Buffer number or path (default: the current buffer).
---@return string? root nil when no project marker is found.
function M.root(source)
  return vim.fs.root(source or 0, M.ROOT_MARKERS)
end

--- `java` binary for the language servers themselves (jdtls, Spring Boot LS).
---
--- Both need Java 21+, so this pins an installed Corretto LTS instead of
--- inheriting JAVA_HOME. jenv points JAVA_HOME at the *project's* JDK (e.g.
--- 17), which is only meant for building the project and crashed both servers
--- on start.
---@return string? path Path to the java binary, or nil if no Corretto 25/21 is installed.
function M.server_java()
  for _, v in ipairs({ 25, 21 }) do
    local java = ("/Library/Java/JavaVirtualMachines/amazon-corretto-%d.jdk/Contents/Home/bin/java"):format(v)
    if vim.uv.fs_stat(java) then
      return java
    end
  end
end

---@class jvm.Tool
---@field bin string Executable; relative to the root for wrappers.
---@field gradle boolean Whether the project builds with Gradle.
---@field name "gradle"|"maven"

--- Build tool for a project root.
---
--- Prefers the project's wrappers, then a global `mvn` for pom.xml projects,
--- and falls back to a global `gradle`.
---@param root string Project root.
---@return jvm.Tool tool
function M.tool(root)
  for _, t in ipairs({
    { "gradlew", "./gradlew", true },
    { "mvnw", "./mvnw", false },
    { "pom.xml", "mvn", false },
  }) do
    if vim.uv.fs_stat(vim.fs.joinpath(root, t[1])) then
      return { bin = t[2], gradle = t[3], name = t[3] and "gradle" or "maven" }
    end
  end
  return { bin = "gradle", gradle = true, name = "gradle" }
end

---@class jvm.Task
---@field name string Task name shown in overseer.
---@field gradle string[] Gradle arguments.
---@field maven string[] Maven arguments.
---@field key? string # <leader>j keymap in Java/Kotlin buffers.
---@field desc? string Keymap description.

--- Tasks offered as <leader>j keymaps and overseer templates.
---
--- <leader>jd suspends the JVM on port 5005; pair it with the "Debug (Attach)
--- - Remote" DAP configuration that the java and kotlin extras define.
---@type jvm.Task[]
M.TASKS = {
  { name = "bootRun", gradle = { "bootRun" }, maven = { "spring-boot:run" }, key = "<leader>jr", desc = "Boot Run" },
  {
    name = "bootRun (debug :5005)",
    gradle = { "bootRun", "--debug-jvm" },
    maven = {
      "spring-boot:run",
      "-Dspring-boot.run.jvmArguments=-agentlib:jdwp=transport=dt_socket,server=y,suspend=y,address=5005",
    },
    key = "<leader>jd",
    desc = "Boot Run (debug, attach :5005)",
  },
  { name = "test", gradle = { "test" }, maven = { "test" }, key = "<leader>jt", desc = "Test" },
  { name = "build", gradle = { "build" }, maven = { "package" }, key = "<leader>jb", desc = "Build" },
  { name = "clean", gradle = { "clean" }, maven = { "clean" }, key = "<leader>jc", desc = "Clean" },
  { name = "clean build", gradle = { "clean", "build" }, maven = { "clean", "package" } },
}

return M
