PLUGIN_VERSION_CODE = 16
PLUGIN_VERSION_NAME = "2.5"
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

local SHA256_K = {
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

local function u32(x)
  return x % 4294967296
end

local function bitOp32(a, b, mode)
  local res, mult = 0, 1
  for _ = 1, 32 do
    local ba = a % 2
    local bb = b % 2
    local outBit = 0
    if mode == 1 then
      outBit = (ba == 1 and bb == 1) and 1 or 0
    elseif mode == 2 then
      outBit = (ba ~= bb) and 1 or 0
    else
      outBit = (ba == 1) and 0 or 1
    end
    if outBit == 1 then
      res = res + mult
    end
    a = (a - ba) / 2
    b = (b - bb) / 2
    mult = mult * 2
  end
  return res
end

local function rrot32(x, n)
  local div = 2 ^ n
  local lo = x % div
  return ((x - lo) / div) + lo * (2 ^ (32 - n))
end

local function rshift32(x, n)
  local div = 2 ^ n
  return math.floor(x / div)
end

function computeSha256Hex(msg)
  local data = tostring(msg or "")
  local bitLen = #data * 8
  local padZero = (55 - (#data % 64)) % 64
  local lenHi = math.floor(bitLen / 4294967296)
  local lenLo = bitLen % 4294967296
  local function be32(v)
    local b4 = v % 256; v = (v - b4) / 256
    local b3 = v % 256; v = (v - b3) / 256
    local b2 = v % 256; v = (v - b2) / 256
    local b1 = v % 256
    return string.char(b1, b2, b3, b4)
  end
  data = data .. "\128" .. string.rep("\0", padZero) .. be32(lenHi) .. be32(lenLo)

  local h = {
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
  }
  local w = {}
  for offset = 1, #data, 64 do
    for i = 1, 16 do
      local idx = offset + (i - 1) * 4
      local b1, b2, b3, b4 = data:byte(idx, idx + 3)
      w[i] = ((b1 * 256 + b2) * 256 + b3) * 256 + b4
    end
    for i = 17, 64 do
      local v15 = w[i - 15]
      local s0 = bitOp32(bitOp32(rrot32(v15, 7), rrot32(v15, 18), 2), rshift32(v15, 3), 2)
      local v2 = w[i - 2]
      local s1 = bitOp32(bitOp32(rrot32(v2, 17), rrot32(v2, 19), 2), rshift32(v2, 10), 2)
      w[i] = u32(w[i - 16] + s0 + w[i - 7] + s1)
    end
    local a, b, c, d, e, f, g, hh = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
    for i = 1, 64 do
      local S1 = bitOp32(bitOp32(rrot32(e, 6), rrot32(e, 11), 2), rrot32(e, 25), 2)
      local ch = bitOp32(bitOp32(e, f, 1), bitOp32(bitOp32(e, 0, 3), g, 1), 2)
      local temp1 = u32(hh + S1 + ch + SHA256_K[i] + w[i])
      local S0 = bitOp32(bitOp32(rrot32(a, 2), rrot32(a, 13), 2), rrot32(a, 22), 2)
      local maj = bitOp32(bitOp32(bitOp32(a, b, 1), bitOp32(a, c, 1), 2), bitOp32(b, c, 1), 2)
      local temp2 = u32(S0 + maj)
      hh = g
      g = f
      f = e
      e = u32(d + temp1)
      d = c
      c = b
      b = a
      a = u32(temp1 + temp2)
    end
    h[1] = u32(h[1] + a)
    h[2] = u32(h[2] + b)
    h[3] = u32(h[3] + c)
    h[4] = u32(h[4] + d)
    h[5] = u32(h[5] + e)
    h[6] = u32(h[6] + f)
    h[7] = u32(h[7] + g)
    h[8] = u32(h[8] + hh)
  end
  local out = {}
  for i = 1, 8 do
    out[i] = string.format("%08x", h[i])
  end
  return table.concat(out)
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
        local expectedSize = tonumber(entry.size) or 0
        if expectedSize > 0 and #body ~= expectedSize then
          if attempt < 2 then
            downloadOne(attempt + 1)
          else
            finishUpdate(false, "Size mismatch for " .. relPath)
          end
          return
        end
        local expectedSha = trim(tostring(entry.sha256 or "")):lower()
        if expectedSha ~= "" and computeSha256Hex(body) ~= expectedSha then
          if attempt < 2 then
            downloadOne(attempt + 1)
          else
            finishUpdate(false, "Checksum mismatch for " .. relPath)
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
  local renderManifest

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
        textSize = 14,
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
          if ok and dec then
            activeManifest = dec
            localVer = getLocalVersionName()
            localCode = getLocalVersionCode()
            renderManifest(dec)
            local rCode = tonumber(dec.version_code) or 0
            local rVer = tostring(dec.version or rCode)
            if rCode > localCode then
              service.speak(t("Update available") .. " v" .. rVer)
            else
              service.speak(t("You are already on the latest version."))
            end
          else
            pcall(function()
              if updater_status_text then updater_status_text.setText(t("Update check failed") .. ": " .. tostring(err)) end
            end)
            service.speak(t("Failed to check for updates"))
          end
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

  renderManifest = function(dec)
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
