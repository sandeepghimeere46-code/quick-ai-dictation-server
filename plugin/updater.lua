PLUGIN_VERSION_CODE = 12
PLUGIN_VERSION_NAME = "2.1"
UPDATE_MANIFEST_URL = "https://raw.githubusercontent.com/sandeepghimeere46-code/quick-ai-dictation-server/main/update.json"
updateDlg = nil
local isUpdatingNow = false

function formatWhatsNewMultiline(rawVal)
  local lines = {}
  if type(rawVal) == "table" then
    for _, item in ipairs(rawVal) do
      local cleaned = stripMarkdownSymbols(tostring(item or ""))
      if cleaned ~= "" then
        table.insert(lines, cleaned)
      end
    end
  elseif type(rawVal) == "string" then
    local normalized = tostring(rawVal):gsub("\r\n", "\n"):gsub("\r", "\n")
    for line in normalized:gmatch("[^\n]+") do
      local cleaned = stripMarkdownSymbols(line)
      if cleaned ~= "" then
        table.insert(lines, cleaned)
      end
    end
  end
  if #lines == 0 then
    return t("No changelog notes provided.")
  end
  return table.concat(lines, "\n")
end

function getLocalVersionCode()
  local savedStr = (type(getPrefString) == "function" and getPrefString("installed_version_code", tostring(PLUGIN_VERSION_CODE))) or tostring(PLUGIN_VERSION_CODE)
  local saved = tonumber(savedStr) or PLUGIN_VERSION_CODE
  if PLUGIN_VERSION_CODE > saved then
    return PLUGIN_VERSION_CODE
  end
  return saved
end

function getLocalVersionName()
  local savedCodeStr = (type(getPrefString) == "function" and getPrefString("installed_version_code", tostring(PLUGIN_VERSION_CODE))) or tostring(PLUGIN_VERSION_CODE)
  local savedCode = tonumber(savedCodeStr) or PLUGIN_VERSION_CODE
  if PLUGIN_VERSION_CODE > savedCode then
    return PLUGIN_VERSION_NAME
  end
  return (type(getPrefString) == "function" and getPrefString("installed_version_name", PLUGIN_VERSION_NAME)) or PLUGIN_VERSION_NAME
end

function fetchUpdateManifest(onDone)
  if type(isDeviceOffline) == "function" and isDeviceOffline() then
    if onDone then onDone(false, nil, t("Speech error: Network error")) end
    return
  end
  local url = UPDATE_MANIFEST_URL .. "?t=" .. tostring(os.time())
  local settled = false
  local guardTimer = nil
  if Ticker then
    pcall(function()
      guardTimer = Ticker()
      guardTimer.Period = 15000
      guardTimer.onTick = function()
        pcall(function() guardTimer.stop() end)
        if not settled then
          settled = true
          if onDone then onDone(false, nil, "Request timed out") end
        end
      end
      guardTimer.start()
    end)
  end
  Http.get(url, function(code, body)
    if guardTimer then pcall(function() guardTimer.stop() end) end
    if settled then return end
    settled = true
    if code == 200 and body and trim(body) ~= "" then
      local ok, dec = pcall(cjson.decode, body)
      if ok and type(dec) == "table" and tonumber(dec.version_code) then
        if onDone then onDone(true, dec, nil) end
        return
      end
      if onDone then onDone(false, nil, "Invalid update manifest") end
      return
    end
    if onDone then onDone(false, nil, "HTTP " .. tostring(code)) end
  end)
end

function applyOneTapUpdate(manifest, onProgress, onDone)
  if isUpdatingNow then
    if onDone then onDone(false, "Update already in progress") end
    return
  end
  if type(manifest) ~= "table" or type(manifest.files) ~= "table" or #manifest.files == 0 then
    if onDone then onDone(false, "No update files listed in manifest") end
    return
  end
  isUpdatingNow = true
  local function finishUpdate(ok, msg)
    isUpdatingNow = false
    if onDone then onDone(ok, msg) end
  end

  -- Auto-backup user settings, dictionary, custom styles, and presets before applying update
  if type(backupSettings) == "function" then
    pcall(backupSettings, true)
  end

  local staged = {}
  local total = #manifest.files

  local function readFileBytesSafe(pathStr)
    local f = io.open(pathStr, "rb")
    if not f then return nil end
    local d = f:read("*all")
    f:close()
    return d
  end

  local function writeFileSafe(pathStr, content)
    local parent = pathStr:match("^(.*)/[^/]+$")
    if parent and parent ~= "" then
      ensureDirExists(parent)
    end
    local f = io.open(pathStr, "wb")
    if not f then
      return false
    end
    f:write(content)
    f:close()
    return true
  end

  local function fetchIdx(idx)
    if idx > total then
      local snapshots = {}
      for _, item in ipairs(staged) do
        local dstPath = tostring(pluginDir or "") .. item.path
        snapshots[dstPath] = readFileBytesSafe(dstPath)
        local okWrite = writeFileSafe(dstPath, item.data)
        if not okWrite then
          for prevPath, prevData in pairs(snapshots) do
            if prevData ~= nil then
              pcall(writeFileSafe, prevPath, prevData)
            end
          end
          finishUpdate(false, "Failed saving " .. tostring(item.path))
          return
        end
        if dataDir and dataDir ~= "" and dataDir ~= pluginDir then
          pcall(writeFileSafe, dataDir .. item.path, item.data)
        end
      end
      local newCode = tostring(tonumber(manifest.version_code) or PLUGIN_VERSION_CODE)
      local newVer = tostring(manifest.version or PLUGIN_VERSION_NAME)
      save("installed_version_code", newCode)
      save("installed_version_name", newVer)
      finishUpdate(true, "Updated to v" .. newVer)
      return
    end

    local entry = manifest.files[idx]
    local relPath = trim(entry.path or "")
    local fileUrl = trim(entry.url or "")
    if relPath == "" or fileUrl == "" then
      finishUpdate(false, "Invalid file entry at index " .. idx)
      return
    end
    if onProgress then
      onProgress(idx, total, relPath)
    end
    local function downloadOne(attempt)
      local settled = false
      local guardTimer = nil
      local function stopTimer()
        if guardTimer then
          pcall(function() guardTimer.stop() end)
          guardTimer = nil
        end
      end
      if Ticker then
        pcall(function()
          guardTimer = Ticker()
          guardTimer.Period = 18000
          guardTimer.onTick = function()
            stopTimer()
            if settled then return end
            settled = true
            if attempt < 2 then
              downloadOne(attempt + 1)
            else
              finishUpdate(false, "Download timed out for " .. relPath)
            end
          end
          guardTimer.start()
        end)
      end
      local sep = fileUrl:find("?") and "&" or "?"
      Http.get(fileUrl .. sep .. "t=" .. tostring(os.time()), function(code, body)
        stopTimer()
        if settled then return end
        settled = true
        if code ~= 200 or not body or #body < (tonumber(entry.min_bytes) or 1) then
          if attempt < 2 then
            downloadOne(attempt + 1)
          else
            finishUpdate(false, "Download failed for " .. relPath .. " (HTTP " .. tostring(code) .. ")")
          end
          return
        end
        if relPath:match("%.lua$") then
          local head = body:sub(1, 40)
          if head:find("^%s*<!?[dD][oO][cC][tT][yY][pP][eE]") or head:find("^%s*<[hH][tT][mM][lL]") or head:find("^404:") then
            finishUpdate(false, "Invalid Lua download for " .. relPath)
            return
          end
          local loader = loadstring or load
          if type(loader) == "function" then
            local okChunk = loader(body)
            if type(okChunk) ~= "function" then
              finishUpdate(false, "Syntax error in downloaded " .. relPath)
              return
            end
          end
        end
        table.insert(staged, { path = relPath, data = body })
        fetchIdx(idx + 1)
      end)
    end
    downloadOne(1)
  end

  fetchIdx(1)
end

function showUpdateAndWhatsNewDialog(prefetchedManifest)
  if updateDlg then
    pcall(function() updateDlg.dismiss() end)
    updateDlg = nil
  end
  local activeManifest = prefetchedManifest
  local localVer = getLocalVersionName()
  local localCode = getLocalVersionCode()

  local layout = {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      {
        TextView,
        id = "updater_status_text",
        text = t("Checking for updates..."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        backgroundColor = "#1E293B",
        textSize = 14,
        padding = "12dp",
      },
      {
        TextView,
        text = t("What's New"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#FBBF24",
        textSize = 14,
        padding = "8dp",
      },
      {
        TextView,
        id = "updater_whats_new_text",
        text = t("Loading changelog..."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        textSize = "14sp",
        padding = "12dp",
        singleLine = false,
        maxLines = 60,
      },
      {
        Button,
        id = "updater_install_btn",
        text = t("Update Now"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#16A34A",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        visibility = View.GONE,
        onClick = function()
          if not activeManifest then return end
          vibrate()
          service.speak(t("Downloading and installing update..."))
          pcall(function()
            if updater_install_btn then updater_install_btn.setEnabled(false) end
            if updater_status_text then updater_status_text.setText(t("Starting one-tap update...")) end
          end)
          applyOneTapUpdate(activeManifest, function(doneIdx, totalFiles, relName)
            pcall(function()
              if updater_status_text then
                updater_status_text.setText(t("Updating file") .. " " .. tostring(doneIdx) .. "/" .. tostring(totalFiles) .. ": " .. tostring(relName))
              end
            end)
          end, function(ok, msg)
            pcall(function()
              if updater_status_text then
                if ok then
                  updater_status_text.setText(t("Update installed successfully! Tap Restart Plugin to load the new version.") .. " (v" .. tostring(activeManifest.version or PLUGIN_VERSION_NAME) .. ")")
                else
                  updater_status_text.setText(t("Update failed") .. ": " .. tostring(msg))
                end
              end
              if updater_install_btn then
                if ok then
                  updater_install_btn.setVisibility(View.GONE)
                else
                  updater_install_btn.setEnabled(true)
                end
              end
              if updater_restart_btn then
                updater_restart_btn.setVisibility(ok and View.VISIBLE or View.GONE)
              end
              if ok and update_available_banner then
                update_available_banner.setVisibility(View.GONE)
              end
            end)
            if ok then
              service.speak(t("Update installed successfully! Tap Restart Plugin to load the new version."))
            else
              service.speak(t("Update failed") .. ": " .. tostring(msg))
            end
          end)
        end,
      },
      {
        Button,
        id = "updater_restart_btn",
        text = t("Restart Plugin"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#2563EB",
        textColor = "#FFFFFF",
        padding = "12dp",
        allCaps = false,
        visibility = View.GONE,
        onClick = function()
          vibrate()
          service.speak(t("Restarting Quick AI Dictation..."))
          dismissOpenDialogs()
          task(180, function()
            _G.__QAD_RESTART_TO_SETTINGS = true
            translationStrings = nil
            local okReload = pcall(dofile, tostring(pluginDir or "") .. "main.lua")
            if not okReload then
              _G.__QAD_RESTART_TO_SETTINGS = nil
              service.speak(t("Please reopen Quick AI Dictation to finish updating."))
            end
          end)
        end,
      },
      btn(t("Check Again"), "#0284C7", function()
        vibrate()
        pcall(function()
          if updater_status_text then updater_status_text.setText(t("Checking for updates...")) end
          if updater_install_btn then updater_install_btn.setVisibility(View.GONE) end
        end)
        service.speak(t("Checking for updates..."))
        fetchUpdateManifest(function(ok, dec, err)
          pcall(function()
            if ok and dec then
              activeManifest = dec
              local rCode = tonumber(dec.version_code) or 0
              local rVer = tostring(dec.version or rCode)
              local notes = formatWhatsNewMultiline(dec.whats_new)
              if updater_whats_new_text then updater_whats_new_text.setText(notes) end
              if rCode > getLocalVersionCode() then
                if updater_status_text then
                  updater_status_text.setText(t("Update available") .. ": v" .. rVer .. " (" .. t("Installed") .. ": v" .. localVer .. ")")
                end
                if updater_install_btn then
                  updater_install_btn.setText(t("Update Now") .. " (v" .. rVer .. ")")
                  updater_install_btn.setVisibility(View.VISIBLE)
                end
                service.speak(t("Update available") .. " v" .. rVer)
              else
                if updater_status_text then
                  updater_status_text.setText(t("You are on the latest version") .. " (v" .. localVer .. ")")
                end
                if updater_install_btn then updater_install_btn.setVisibility(View.GONE) end
                service.speak(t("You are already on the latest version."))
              end
            else
              if updater_status_text then updater_status_text.setText(t("Update check failed") .. ": " .. tostring(err)) end
              service.speak(t("Failed to check for updates"))
            end
          end)
        end)
      end),
      makeSwitchItem("auto_check_updates_switch", "Auto-check for updates on startup", settings.autoCheckUpdates),
      btn(t("Back"), "#475569", function()
        vibrate()
        if updateDlg then
          pcall(function() updateDlg.dismiss() end)
          updateDlg = nil
        end
      end),
    },
  }
  updateDlg = dlgCreate(t("Updates & What's New"), layout)
  if type(bindSettingSwitch) == "function" then
    bindSettingSwitch(auto_check_updates_switch, "autoCheckUpdates", "auto_check_updates", "Automatic update check has been enabled", "Automatic update check has been disabled")
  end

  local function renderManifest(dec)
    local rCode = tonumber(dec.version_code) or 0
    local rVer = tostring(dec.version or rCode)
    local notes = formatWhatsNewMultiline(dec.whats_new)
    pcall(function()
      if updater_whats_new_text then updater_whats_new_text.setText(notes) end
      if rCode > localCode then
        if updater_status_text then
          updater_status_text.setText(t("Update available") .. ": v" .. rVer .. " (" .. t("Installed") .. ": v" .. localVer .. ")")
        end
        if updater_install_btn then
          updater_install_btn.setText(t("Update Now") .. " (v" .. rVer .. ")")
          updater_install_btn.setVisibility(View.VISIBLE)
        end
      else
        if updater_status_text then
          updater_status_text.setText(t("You are on the latest version") .. " (v" .. localVer .. ")")
        end
        if updater_install_btn then updater_install_btn.setVisibility(View.GONE) end
      end
    end)
  end

  if activeManifest then
    renderManifest(activeManifest)
  else
    fetchUpdateManifest(function(ok, dec, err)
      if ok and dec then
        activeManifest = dec
        renderManifest(dec)
      else
        pcall(function()
          if updater_status_text then updater_status_text.setText(t("Update check failed") .. ": " .. tostring(err)) end
          if updater_whats_new_text then updater_whats_new_text.setText(t("Could not load What's New.")) end
        end)
      end
    end)
  end
end
