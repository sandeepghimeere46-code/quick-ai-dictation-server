local MAX_DICTATION_HISTORY = 25

historyDlg = nil
historyItemDlg = nil
historyClearConfirmDlg = nil

local function getHistoryFilePath(forWrite)
  local primary = tostring(dataDir or "") .. "dictation_history.json"
  local fallback = tostring(pluginDir or "") .. "dictation_history.json"
  if not forWrite then
    local f1 = io.open(primary, "r")
    if f1 then
      f1:close()
      return primary
    end
    local f2 = io.open(fallback, "r")
    if f2 then
      f2:close()
      return fallback
    end
    return primary
  end
  return primary, fallback
end

function loadDictationHistory()
  local path = getHistoryFilePath(false)
  local f = io.open(path, "r")
  if not f then
    return {}
  end
  local raw = f:read("*all") or ""
  f:close()
  if trim(raw) == "" then
    return {}
  end
  local ok, dec = pcall(cjson.decode, raw)
  if not ok or type(dec) ~= "table" then
    return {}
  end
  local items = {}
  for _, entry in ipairs(dec) do
    if type(entry) == "table" and trim(entry.outputText or "") ~= "" then
      entry.pinned = (entry.pinned == true)
      table.insert(items, entry)
    end
  end
  local ordered = {}
  for _, entry in ipairs(items) do
    if entry.pinned then table.insert(ordered, entry) end
  end
  for _, entry in ipairs(items) do
    if not entry.pinned then table.insert(ordered, entry) end
  end
  return ordered
end

function saveDictationHistoryList(list)
  local ordered = {}
  for _, entry in ipairs(list or {}) do
    if type(entry) == "table" and entry.pinned == true then table.insert(ordered, entry) end
  end
  for _, entry in ipairs(list or {}) do
    if type(entry) == "table" and entry.pinned ~= true then table.insert(ordered, entry) end
  end
  local primary, fallback = getHistoryFilePath(true)
  local okEnc, encoded = pcall(cjson.encode, ordered)
  if not okEnc or not encoded then
    return false
  end
  if type(ensureDirExists) == "function" and dataDir then
    ensureDirExists(dataDir)
  end
  local f = io.open(primary, "w")
  if not f and fallback and fallback ~= primary then
    f = io.open(fallback, "w")
  end
  if not f then
    return false
  end
  f:write(encoded)
  f:close()
  return true
end

function recordDictationHistory(rawText, outputText, styleId, translated)
  local outClean = trim(tostring(outputText or ""))
  local rawClean = trim(tostring(rawText or ""))
  if outClean == "" then
    return
  end
  if rawClean == "" then
    rawClean = outClean
  end
  local items = loadDictationHistory()
  local normStyle = (type(normalizeTextStyle) == "function" and normalizeTextStyle(styleId or "normal")) or tostring(styleId or "normal")
  if items[1] and items[1].rawText == rawClean and items[1].outputText == outClean and items[1].styleId == normStyle then
    return
  end
  local newEntry = {
    timestamp = os.date("%d/%m %H:%M"),
    rawText = rawClean,
    outputText = outClean,
    styleId = normStyle,
    translated = (translated == true),
  }
  local insertAt = 1
  for i, e in ipairs(items) do
    if e.pinned then insertAt = i + 1 end
  end
  table.insert(items, insertAt, newEntry)
  while #items > MAX_DICTATION_HISTORY do
    local removed = false
    for idx = #items, 1, -1 do
      if not items[idx].pinned then
        table.remove(items, idx)
        removed = true
        break
      end
    end
    if not removed then
      break
    end
  end
  saveDictationHistoryList(items)
end

local function insertHistoryTextSafely(txt, spokenConfirm)
  local function doInsert()
    local ed = (type(getEditTextSafe) == "function" and getEditTextSafe()) or nil
    if not ed then
      local okNode, directEd = pcall(function() return service.getEditText() end)
      if okNode then ed = directEd end
    end
    if ed then
      local okIns = pcall(function()
        service.insert(ed, txt)
      end)
      if okIns then
        service.speak(spokenConfirm or t("Text inserted"))
        if type(speakText) == "function" then
          speakText(txt)
        end
        return true
      end
    end
    pcall(function() service.copy(txt) end)
    service.speak(t("Text copied to clipboard because text box is not available"))
    return false
  end
  if type(task) == "function" then
    task(120, doInsert)
    return true
  end
  return doInsert()
end

function showHistoryDialog()
  if historyDlg then
    pcall(function() historyDlg.dismiss() end)
    historyDlg = nil
  end
  local items = loadDictationHistory()
  local function buildHistoryRow(idx, item)
    local sLabel = (type(getTextStyleDisplayLabel) == "function" and getTextStyleDisplayLabel(item.styleId or "normal")) or tostring(item.styleId or "Normal")
    local preview = tostring(item.outputText or ""):gsub("[\r\n]+", " ")
    if #preview > 60 then
      preview = preview:sub(1, 60) .. "..."
    end
    local pinTag = item.pinned and ("[" .. t("Pinned") .. "] ") or ""
    return pinTag .. idx .. ". [" .. tostring(item.timestamp or "") .. "] " .. sLabel .. ": " .. preview
  end

  local rows = {}
  local visibleItems = {}
  for idx, item in ipairs(items) do
    table.insert(rows, buildHistoryRow(idx, item))
    table.insert(visibleItems, { index = idx, item = item })
  end
  if #rows == 0 then
    table.insert(rows, t("No dictation history yet"))
  end

  historyDlg = dlgCreate(t("Dictation History & Undo"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    padding = "12dp",
    {
      TextView,
      text = t("Tap any entry to re-insert, undo to raw spoken text, or re-style."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#CBD5E1",
      textSize = 13,
      padding = "8dp",
    },
    {
      EditText,
      id = "history_search_box",
      hint = t("Search history..."),
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#1E293B",
      textColor = "#FFFFFF",
      hintTextColor = "#94A3B8",
      padding = "10dp",
      textSize = 13,
      singleLine = true,
    },
    {
      ListView,
      id = "history_listview",
      layout_width = "fill",
      layout_height = "0dp",
      layout_weight = 1,
      backgroundColor = "#FFFFFF",
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      layout_marginTop = "8dp",
      btn(t("Export"), "#0D9488", function()
        vibrate()
        if #items == 0 then
          service.speak(t("No dictation history yet"))
          return
        end
        local targetDir = (tostring(dataDir or "") ~= "" and tostring(dataDir)) or tostring(pluginDir or "")
        if type(ensureDirExists) == "function" and targetDir ~= "" then
          ensureDirExists(targetDir)
        end
        local outPath = targetDir .. "dictation_history_export.txt"
        local lines = {
          "Quick AI Dictation - History Export (" .. os.date("%Y-%m-%d %H:%M") .. ")",
          "============================================================",
          "",
        }
        for i, entry in ipairs(items) do
          table.insert(lines, string.format("[%d] %s | %s", i, tostring(entry.timestamp or ""), tostring(entry.styleId or "normal")))
          table.insert(lines, "Raw: " .. tostring(entry.rawText or ""))
          table.insert(lines, "Output: " .. tostring(entry.outputText or ""))
          table.insert(lines, "")
        end
        local f = io.open(outPath, "w")
        if f then
          f:write(table.concat(lines, "\n"))
          f:close()
          pcall(function() service.copy(outPath) end)
          service.speak(t("History exported to Downloads folder"))
        else
          service.speak(t("Failed to export file"))
        end
      end, 1),
      btn(t("Clear History"), "#DC2626", function()
        vibrate()
        if #items == 0 then
          service.speak(t("No dictation history yet"))
          return
        end
        if historyClearConfirmDlg then
          pcall(function() historyClearConfirmDlg.dismiss() end)
          historyClearConfirmDlg = nil
        end
        historyClearConfirmDlg = dlgCreate(t("Confirm Clear"), {
          LinearLayout,
          orientation = LinearLayout.VERTICAL,
          layout_width = "fill",
          layout_height = "wrap_content",
          backgroundColor = "#0F172A",
          padding = "16dp",
          {
            TextView,
            text = t("Are you sure you want to clear all dictation history?"),
            layout_width = "fill",
            layout_height = "wrap_content",
            textColor = "#F8FAFC",
            textSize = 14,
            padding = "10dp",
          },
          {
            LinearLayout,
            orientation = LinearLayout.HORIZONTAL,
            layout_width = "fill",
            layout_height = "wrap_content",
            btn(t("Yes"), "#DC2626", function()
              vibrate()
              saveDictationHistoryList({})
              if historyClearConfirmDlg then
                pcall(function() historyClearConfirmDlg.dismiss() end)
                historyClearConfirmDlg = nil
              end
              service.speak(t("History cleared"))
              showHistoryDialog()
            end, 1),
            btn(t("No"), "#475569", function()
              vibrate()
              if historyClearConfirmDlg then
                pcall(function() historyClearConfirmDlg.dismiss() end)
                historyClearConfirmDlg = nil
              end
            end, 1),
          },
        })
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        if historyDlg then
          pcall(function() historyDlg.dismiss() end)
          historyDlg = nil
        end
      end, 1),
    },
  })

  pcall(function()
    if history_listview then
      history_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, rows))
      if #items > 0 then
        if history_search_box then
          history_search_box.addTextChangedListener({
            onTextChanged = function(seqText)
              local q = trim(tostring(seqText or "")):lower()
              local fRows = {}
              local fItems = {}
              for idx, item in ipairs(items) do
                local sLabel = (type(getTextStyleDisplayLabel) == "function" and getTextStyleDisplayLabel(item.styleId or "normal")) or tostring(item.styleId or "")
                local hay = (tostring(item.outputText or "") .. " " .. tostring(item.rawText or "") .. " " .. sLabel .. " " .. tostring(item.timestamp or "")):lower()
                if q == "" or hay:find(q, 1, true) then
                  table.insert(fRows, buildHistoryRow(idx, item))
                  table.insert(fItems, { index = idx, item = item })
                end
              end
              if #fRows == 0 then
                table.insert(fRows, t("No matching history found"))
              end
              visibleItems = fItems
              history_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, fRows))
            end,
          })
        end
        history_listview.setOnItemClickListener({
          onItemClick = function(_, _, pos, _)
            local ref = visibleItems[pos + 1]
            if not ref then return end
            local origIndex = ref.index
            local item = ref.item
            if not item then return end
            vibrate()
            if historyItemDlg then
              pcall(function() historyItemDlg.dismiss() end)
              historyItemDlg = nil
            end
            local sLabel = (type(getTextStyleDisplayLabel) == "function" and getTextStyleDisplayLabel(item.styleId or "normal")) or tostring(item.styleId or "Normal")
            local infoText = t("Style") .. ": " .. sLabel
              .. "\n" .. t("Enhanced Text") .. ":\n" .. tostring(item.outputText or "")
              .. "\n\n" .. t("Raw Spoken Text") .. ":\n" .. tostring(item.rawText or "")

            historyItemDlg = dlgCreate(tostring(item.timestamp or t("Dictation History")), {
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
                  text = infoText,
                  layout_width = "fill",
                  layout_height = "wrap_content",
                  textColor = "#F8FAFC",
                  backgroundColor = "#1E293B",
                  padding = "12dp",
                  textSize = 14,
                  singleLine = false,
                },
                btn(t("Insert Enhanced Text"), "#16A34A", function()
                  vibrate()
                  if historyItemDlg then pcall(function() historyItemDlg.dismiss() end); historyItemDlg = nil end
                  if historyDlg then pcall(function() historyDlg.dismiss() end); historyDlg = nil end
                  insertHistoryTextSafely(item.outputText, t("Text inserted"))
                end),
                btn(t("Undo (Insert Raw Text)"), "#D97706", function()
                  vibrate()
                  if historyItemDlg then pcall(function() historyItemDlg.dismiss() end); historyItemDlg = nil end
                  if historyDlg then pcall(function() historyDlg.dismiss() end); historyDlg = nil end
                  insertHistoryTextSafely(item.rawText, t("Raw text inserted"))
                end),
                btn(t("Re-style With Another Style"), "#7C3AED", function()
                  vibrate()
                  if historyItemDlg then pcall(function() historyItemDlg.dismiss() end); historyItemDlg = nil end
                  if historyDlg then pcall(function() historyDlg.dismiss() end); historyDlg = nil end
                  if type(showTextStyleDialog) == "function" then
                    showTextStyleDialog(function()
                      if type(processTextWithAI) == "function" then
                        local pickedStyle = (type(normalizeTextStyle) == "function" and normalizeTextStyle(settings.selectedMode)) or settings.selectedMode
                        local tLang = (item.translated and settings.selectedTargetLanguage) or (settings.translateText and settings.selectedTargetLanguage) or nil
                        processTextWithAI(item.rawText, "", tLang, { rawOriginal = item.rawText, styleOverride = pickedStyle })
                      end
                    end)
                  end
                end),
                btn(t("Copy Output"), "#0284C7", function()
                  vibrate()
                  pcall(function() service.copy(item.outputText) end)
                  service.speak(t("Copied response to jieshuo clipboard."))
                end),
                btn(t("Save to Word Dictionary"), "#0D9488", function()
                  vibrate()
                  if historyItemDlg then pcall(function() historyItemDlg.dismiss() end); historyItemDlg = nil end
                  if historyDlg then pcall(function() historyDlg.dismiss() end); historyDlg = nil end
                  if type(showAddWordDialog) == "function" then
                    showAddWordDialog(item.rawText, item.outputText)
                  end
                end),
                btn(item.pinned and t("Unpin") or t("Pin to Top"), "#D97706", function()
                  vibrate()
                  item.pinned = not (item.pinned == true)
                  saveDictationHistoryList(items)
                  if historyItemDlg then pcall(function() historyItemDlg.dismiss() end); historyItemDlg = nil end
                  service.speak(item.pinned and t("Pinned to top") or t("Unpinned"))
                  showHistoryDialog()
                end),
                btn(t("Delete"), "#DC2626", function()
                  vibrate()
                  table.remove(items, origIndex)
                  saveDictationHistoryList(items)
                  if historyItemDlg then pcall(function() historyItemDlg.dismiss() end); historyItemDlg = nil end
                  service.speak(t("Entry deleted"))
                  showHistoryDialog()
                end),
                btn(t("Back"), "#475569", function()
                  vibrate()
                  if historyItemDlg then pcall(function() historyItemDlg.dismiss() end); historyItemDlg = nil end
                end),
              },
            })
          end,
        })
      end
    end
  end)
end
