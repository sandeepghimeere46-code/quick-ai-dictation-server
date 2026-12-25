TEXT_STYLE_CATALOG = {
  { id = "normal", label = "Normal", prompt = "" },
  { id = "academic", label = "Academic", suppressEmoji = true, prompt = "Rewrite the text in a rigorous, scholarly academic tone with precise terminology and clear structure." },
  { id = "casual", label = "Casual", prompt = "Rewrite the text in a relaxed, natural, everyday conversational casual tone." },
  { id = "concise", label = "Concise", prompt = "Rewrite the text to be brief, tight, and concise while preserving every essential point." },
  { id = "creative", label = "Creative", prompt = "Rewrite the text with vivid, imaginative, and creative phrasing while keeping the core meaning." },
  { id = "detailed", label = "Detailed", prompt = "Expand and elaborate on the text clearly with rich, thorough details and smooth transitions." },
  { id = "direct", label = "Direct", prompt = "Rewrite the text to be straightforward, blunt, and direct with zero fluff." },
  { id = "dramatic", label = "Dramatic", prompt = "Rewrite the text with heightened emotion, tension, and a gripping dramatic flair." },
  { id = "elegant", label = "Elegant", prompt = "Rewrite the text in a refined, graceful, and eloquent style with elevated diction." },
  { id = "empathetic", label = "Empathetic", prompt = "Rewrite the text in a warm, understanding, and genuinely empathetic tone." },
  { id = "formal", label = "Formal", suppressEmoji = true, prompt = "Rewrite the text in an official, formal, and dignified register suitable for formal correspondence." },
  { id = "friendly", label = "Friendly", prompt = "Rewrite the text in a warm, approachable, and friendly tone." },
  { id = "humorous", label = "Humorous", prompt = "Rewrite the text with lighthearted wit and a humorous touch while keeping the main message." },
  { id = "inspirational", label = "Inspirational", prompt = "Rewrite the text in an uplifting, motivating, and inspirational voice." },
  { id = "objective", label = "Objective", suppressEmoji = true, prompt = "Rewrite the text in a neutral, fact-focused, and unbiased objective tone." },
  { id = "persuasive", label = "Persuasive", prompt = "Rewrite the text to be compelling, convincing, and persuasive." },
  { id = "poetic", label = "Poetic", prompt = "Rewrite the text with lyrical rhythm, imagery, and a poetic cadence while preserving the meaning." },
  { id = "polish", label = "Polish", prompt = "Lightly polish the grammar, flow, clarity, and word choice while staying faithful to the original wording." },
  { id = "polite", label = "Polite", prompt = "Rewrite the text in a courteous, respectful, and polite manner." },
  { id = "professional", label = "Professional", prompt = "Rewrite the text in a clear, polished, business-ready professional tone." },
  { id = "sarcastic", label = "Sarcastic", prompt = "Rewrite the text with dry wit and playful sarcasm while keeping the underlying point clear." },
  { id = "simplistic", label = "Simplistic", prompt = "Rewrite the text using simple, easy-to-understand everyday words and short sentences." },
  { id = "telegram", label = "Telegram Posts, News & Articles", prompt = "Rewrite the text in an engaging, well-structured format suitable for Telegram channel posts, news updates, and articles." },
  { id = "custom", label = "Custom Style", prompt = "" },
}

REWRITE_DEPTH_OPTIONS = {
  { id = "balanced", label = "Balanced (Default)", prompt = "" },
  { id = "minimal", label = "Grammar Fix Only (Minimal Changes)", prompt = "Keep the original wording and sentence structure closely intact; fix only grammar, spelling, and punctuation with minimal edits.\n" },
  { id = "shorter", label = "Shorter / Tighten", prompt = "Keep the output noticeably shorter, tighter, and more condensed without losing key facts.\n" },
  { id = "detailed", label = "Detailed / Expanded", prompt = "Elaborate slightly with clear, natural supporting detail while preserving the original intent.\n" },
}

local STYLE_LEGACY_ALIASES = {
  ["normal"] = "normal",
  ["professional"] = "professional",
  ["telegram channel posts, news, articles or something similar"] = "telegram",
  ["telegram"] = "telegram",
  ["custom"] = "custom",
}

function findTextStyleEntry(modeStr)
  local raw = trim(tostring(modeStr or "normal"))
  local lower = raw:lower()
  local mapped = STYLE_LEGACY_ALIASES[lower] or lower
  for _, entry in ipairs(TEXT_STYLE_CATALOG) do
    if entry.id == mapped or entry.label:lower() == lower then
      return entry
    end
  end
  return TEXT_STYLE_CATALOG[1]
end

function normalizeTextStyle(modeStr)
  return findTextStyleEntry(modeStr).id
end

function getTextStyleDisplayLabel(modeStr)
  local entry = findTextStyleEntry(modeStr)
  return t(entry.label)
end

function isEmojiSuppressedStyle(modeStr)
  local entry = findTextStyleEntry(modeStr)
  return entry.suppressEmoji == true
end

function getTextStyleInstruction(modeStr)
  local entry = findTextStyleEntry(modeStr)
  if entry.id == "normal" then
    return ""
  end
  if entry.id == "custom" then
    local cp = trim(settings.customStylePrompt or "")
    if cp ~= "" then
      return "Follow this custom writing style instruction: " .. cp .. "\n"
    end
    return ""
  end
  if entry.prompt ~= "" then
    return entry.prompt .. "\n"
  end
  return ""
end

function normalizeRewriteDepth(depthStr)
  local d = trim(tostring(depthStr or "balanced")):lower()
  for _, opt in ipairs(REWRITE_DEPTH_OPTIONS) do
    if opt.id == d then
      return opt.id
    end
  end
  return "balanced"
end

function getRewriteDepthInstruction(depthStr)
  local id = normalizeRewriteDepth(depthStr)
  for _, opt in ipairs(REWRITE_DEPTH_OPTIONS) do
    if opt.id == id then
      return opt.prompt or ""
    end
  end
  return ""
end

function recordRecentTextStyle(styleId)
  if styleId == "normal" then return end
  local list = { styleId }
  local raw = tostring(settings.recentTextStyles or "")
  for item in raw:gmatch("[^|]+") do
    local tid = trim(item)
    if tid ~= "" and tid ~= styleId and #list < 5 then
      table.insert(list, tid)
    end
  end
  settings.recentTextStyles = table.concat(list, "|")
  save("recent_text_styles", settings.recentTextStyles)
end

function loadCustomStyleLibrary()
  local raw = tostring(settings.customStylesJson or "")
  if raw == "" and getPrefString then
    raw = getPrefString("custom_styles_json", "")
  end
  if raw == "" then
    return {}
  end
  local ok, dec = pcall(cjson.decode, raw)
  if not ok or type(dec) ~= "table" then
    return {}
  end
  local res = {}
  for _, item in ipairs(dec) do
    if type(item) == "table" and trim(item.prompt or "") ~= "" then
      table.insert(res, {
        name = trim(item.name or "") ~= "" and trim(item.name) or trim(item.prompt):sub(1, 28),
        prompt = trim(item.prompt),
      })
    end
  end
  return res
end

function saveCustomStyleLibrary(list)
  local ok, enc = pcall(cjson.encode, list or {})
  if ok and enc then
    settings.customStylesJson = enc
    save("custom_styles_json", enc)
  end
end

function loadWorkflowPresets()
  local raw = tostring(settings.savedProfilesJson or "")
  if raw == "" and getPrefString then
    raw = getPrefString("saved_profiles_json", "")
  end
  if raw == "" then
    return {}
  end
  local ok, dec = pcall(cjson.decode, raw)
  if not ok or type(dec) ~= "table" then
    return {}
  end
  local res = {}
  for _, item in ipairs(dec) do
    if type(item) == "table" and trim(item.name or "") ~= "" then
      table.insert(res, item)
    end
  end
  return res
end

function saveWorkflowPresets(list)
  local ok, enc = pcall(cjson.encode, list or {})
  if ok and enc then
    settings.savedProfilesJson = enc
    save("saved_profiles_json", enc)
  end
end

customStyleDlg = nil
customStyleItemDlg = nil
textStyleDlg = nil
presetsDlg = nil
presetItemDlg = nil
presetEditDlg = nil

function showCustomStyleEditorDialog(onSaved, prefillName, prefillPrompt, editingOrigName)
  if customStyleDlg then
    pcall(function() customStyleDlg.dismiss() end)
    customStyleDlg = nil
  end
  local savedList = loadCustomStyleLibrary()
  local displayRows = {}
  for idx, entry in ipairs(savedList) do
    local rowText = idx .. ". " .. entry.name .. " - " .. entry.prompt:sub(1, 45)
    if entry.prompt == trim(settings.customStylePrompt or "") and normalizeTextStyle(settings.selectedMode) == "custom" then
      rowText = rowText .. " (" .. t("Selected") .. ")"
    end
    table.insert(displayRows, rowText)
  end
  if #displayRows == 0 then
    table.insert(displayRows, t("No saved custom styles yet"))
  end

  local initialName = prefillName or ""
  local initialPrompt = prefillPrompt ~= nil and prefillPrompt or (settings.customStylePrompt or "")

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
      padding = "16dp",
      {
        TextView,
        text = t("Preset Name (Optional)"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "custom_style_name_input",
        text = initialName,
        hint = t("e.g., WhatsApp Client Reply"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "10dp",
        singleLine = true,
      },
      {
        TextView,
        text = t("Describe how AI should style your text:"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "8dp",
      },
      {
        EditText,
        id = "custom_style_prompt_input",
        text = initialPrompt,
        hint = t("e.g., Short energetic WhatsApp status message"),
        layout_width = "fill",
        layout_height = "110dp",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "10dp",
        gravity = "top",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "12dp",
        btn(t("Save"), "#16A34A", function()
          vibrate()
          local txt = trim(tostring(custom_style_prompt_input.getText()))
          settings.customStylePrompt = txt
          save("custom_style_prompt", txt)
          if txt ~= "" then
            settings.selectedMode = "custom"
            save("selected_mode", "custom")
            recordRecentTextStyle("custom")
          end
          service.speak(t("Custom text style saved"))
          if customStyleDlg then
            pcall(function() customStyleDlg.dismiss() end)
            customStyleDlg = nil
          end
          if onSaved then onSaved() end
        end, 1),
        btn(t("Save to Library"), "#7C3AED", function()
          vibrate()
          local nm = trim(tostring(custom_style_name_input.getText()))
          local txt = trim(tostring(custom_style_prompt_input.getText()))
          if txt == "" then
            service.speak(t("Please enter custom style instructions first"))
            return
          end
          if nm == "" then
            nm = txt:sub(1, 28)
          end
          local origLower = editingOrigName and trim(editingOrigName):lower() or ""
          local updated = {}
          table.insert(updated, { name = nm, prompt = txt })
          for _, item in ipairs(savedList) do
            local itemLower = item.name:lower()
            if itemLower ~= nm:lower() and (origLower == "" or itemLower ~= origLower) then
              table.insert(updated, item)
            end
          end
          saveCustomStyleLibrary(updated)
          settings.customStylePrompt = txt
          save("custom_style_prompt", txt)
          settings.selectedMode = "custom"
          save("selected_mode", "custom")
          recordRecentTextStyle("custom")
          service.speak(t("Custom style added to library"))
          showCustomStyleEditorDialog(onSaved)
        end, 1),
      },
      {
        TextView,
        text = t("Saved Custom Styles"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        padding = "10dp",
      },
      {
        ListView,
        id = "saved_custom_styles_list",
        layout_width = "fill",
        layout_height = "200dp",
        backgroundColor = "#FFFFFF",
      },
      btn(t("Back"), "#475569", function()
        vibrate()
        if customStyleDlg then
          pcall(function() customStyleDlg.dismiss() end)
          customStyleDlg = nil
        end
      end),
    },
  }
  customStyleDlg = dlgCreate(t("Custom Style"), layout)
  pcall(function()
    if saved_custom_styles_list then
      saved_custom_styles_list.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, displayRows))
      if #savedList > 0 then
        saved_custom_styles_list.setOnItemClickListener({
          onItemClick = function(_, _, pos, _)
            local picked = savedList[pos + 1]
            if not picked then return end
            vibrate()
            if customStyleItemDlg then
              pcall(function() customStyleItemDlg.dismiss() end)
              customStyleItemDlg = nil
            end
            customStyleItemDlg = dlgCreate(picked.name, {
              LinearLayout,
              orientation = LinearLayout.VERTICAL,
              layout_width = "fill",
              layout_height = "wrap_content",
              backgroundColor = "#0F172A",
              padding = "16dp",
              {
                TextView,
                text = picked.prompt,
                layout_width = "fill",
                layout_height = "wrap_content",
                textColor = "#F8FAFC",
                backgroundColor = "#1E293B",
                padding = "12dp",
                textSize = 14,
              },
              btn(t("Apply Style"), "#16A34A", function()
                vibrate()
                settings.customStylePrompt = picked.prompt
                save("custom_style_prompt", picked.prompt)
                settings.selectedMode = "custom"
                save("selected_mode", "custom")
                recordRecentTextStyle("custom")
                if customStyleItemDlg then
                  pcall(function() customStyleItemDlg.dismiss() end)
                  customStyleItemDlg = nil
                end
                if customStyleDlg then
                  pcall(function() customStyleDlg.dismiss() end)
                  customStyleDlg = nil
                end
                service.speak(t("Custom text style saved"))
                if onSaved then onSaved() end
              end),
              btn(t("Edit Style"), "#0284C7", function()
                vibrate()
                if customStyleItemDlg then
                  pcall(function() customStyleItemDlg.dismiss() end)
                  customStyleItemDlg = nil
                end
                service.speak(t("Loaded style for editing"))
                showCustomStyleEditorDialog(onSaved, picked.name, picked.prompt, picked.name)
              end),
              btn(t("Delete"), "#DC2626", function()
                vibrate()
                table.remove(savedList, pos + 1)
                saveCustomStyleLibrary(savedList)
                if customStyleItemDlg then
                  pcall(function() customStyleItemDlg.dismiss() end)
                  customStyleItemDlg = nil
                end
                service.speak(t("Custom style deleted"))
                showCustomStyleEditorDialog(onSaved)
              end),
              btn(t("Back"), "#475569", function()
                vibrate()
                if customStyleItemDlg then
                  pcall(function() customStyleItemDlg.dismiss() end)
                  customStyleItemDlg = nil
                end
              end),
            })
          end,
        })
      end
    end
  end)
end

function showTextStyleDialog(onPicked)
  if textStyleDlg then
    pcall(function() textStyleDlg.dismiss() end)
    textStyleDlg = nil
  end
  local activeId = normalizeTextStyle(settings.selectedMode)
  local orderedEntries = {}
  local seen = {}

  local function addEntry(e)
    if e and not seen[e.id] then
      seen[e.id] = true
      table.insert(orderedEntries, e)
    end
  end

  addEntry(findTextStyleEntry(activeId))
  for tid in tostring(settings.recentTextStyles or ""):gmatch("[^|]+") do
    addEntry(findTextStyleEntry(tid))
  end

  local alphaEntries = {}
  for _, entry in ipairs(TEXT_STYLE_CATALOG) do
    if not seen[entry.id] and entry.id ~= "custom" then
      table.insert(alphaEntries, entry)
    end
  end
  table.sort(alphaEntries, function(a, b)
    return t(a.label):lower() < t(b.label):lower()
  end)
  for _, entry in ipairs(alphaEntries) do
    addEntry(entry)
  end
  addEntry(findTextStyleEntry("custom"))

  local function buildDisplayRow(entry)
    local lbl = t(entry.label)
    if entry.id == activeId then
      return lbl .. " (" .. t("Selected") .. ")"
    end
    return lbl
  end

  local displayLabels = {}
  for _, entry in ipairs(orderedEntries) do
    table.insert(displayLabels, buildDisplayRow(entry))
  end

  textStyleDlg = dlgCreate(t("Select Text Style"), {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "fill",
    padding = "12dp",
    {
      TextView,
      id = "current_style_header",
      text = t("Current Style:") .. " " .. getTextStyleDisplayLabel(activeId),
      layout_width = "fill",
      layout_height = "wrap_content",
      textSize = 14,
      padding = "8dp",
    },
    {
      EditText,
      id = "style_search_box",
      hint = t("Search styles..."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textSize = 13,
      singleLine = true,
      padding = "10dp",
    },
    {
      ListView,
      id = "style_listview",
      layout_width = "fill",
      layout_height = "0dp",
      layout_weight = 1,
    },
    {
      LinearLayout,
      orientation = LinearLayout.HORIZONTAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      btn(t("Custom Style Prompt"), "#7C3AED", function()
        vibrate()
        showCustomStyleEditorDialog(function()
          if textStyleDlg then
            pcall(function() textStyleDlg.dismiss() end)
            textStyleDlg = nil
          end
          if onPicked then onPicked(getTextStyleDisplayLabel(settings.selectedMode)) end
        end)
      end, 1),
      btn(t("Back"), "#475569", function()
        vibrate()
        if textStyleDlg then
          pcall(function() textStyleDlg.dismiss() end)
          textStyleDlg = nil
        end
      end, 1),
    },
  })

  local visibleEntries = orderedEntries
  style_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, displayLabels))
  style_search_box.addTextChangedListener({
    onTextChanged = function(seqText)
      local q = trim(tostring(seqText or "")):lower()
      local filteredEntries = {}
      local filteredLabels = {}
      for _, entry in ipairs(orderedEntries) do
        local lbl = t(entry.label)
        if q == "" or lbl:lower():find(q, 1, true) or entry.id:lower():find(q, 1, true) then
          table.insert(filteredEntries, entry)
          table.insert(filteredLabels, buildDisplayRow(entry))
        end
      end
      visibleEntries = filteredEntries
      style_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, filteredLabels))
    end,
  })
  style_listview.setOnItemClickListener({
    onItemClick = function(_, _, position, _)
      local chosen = visibleEntries[position + 1]
      if chosen then
        vibrate()
        settings.selectedMode = chosen.id
        save("selected_mode", chosen.id)
        recordRecentTextStyle(chosen.id)
        local chosenLabel = t(chosen.label)
        service.speak(t("Text style set to") .. " " .. chosenLabel)
        if textStyleDlg then
          pcall(function() textStyleDlg.dismiss() end)
          textStyleDlg = nil
        end
        if chosen.id == "custom" and trim(settings.customStylePrompt or "") == "" then
          showCustomStyleEditorDialog(function()
            if onPicked then onPicked(getTextStyleDisplayLabel(settings.selectedMode)) end
          end)
          return
        end
        if onPicked then onPicked(chosenLabel) end
      end
    end,
  })
end

local function showEditPresetDialog(presetsList, index)
  local target = presetsList[index]
  if not target then return end
  if presetEditDlg then
    pcall(function() presetEditDlg.dismiss() end)
    presetEditDlg = nil
  end
  local editedStyle = normalizeTextStyle(target.selectedMode or "normal")
  local editedCustomPrompt = target.customStylePrompt or ""

  presetEditDlg = dlgCreate(t("Edit Preset"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      {
        TextView,
        text = t("Preset Name"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        EditText,
        id = "edit_preset_name_input",
        text = tostring(target.name or ""),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        padding = "10dp",
        singleLine = true,
      },
      {
        Button,
        id = "edit_preset_style_btn",
        text = t("Style") .. ": " .. getTextStyleDisplayLabel(editedStyle),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#0D9488",
        textColor = "#FFFFFF",
        padding = "10dp",
        allCaps = false,
        onClick = function()
          vibrate()
          local prevGlobal = settings.selectedMode
          local prevCustom = settings.customStylePrompt
          showTextStyleDialog(function(newLabel)
            editedStyle = normalizeTextStyle(settings.selectedMode)
            editedCustomPrompt = settings.customStylePrompt or ""
            settings.selectedMode = prevGlobal
            settings.customStylePrompt = prevCustom
            save("selected_mode", prevGlobal)
            save("custom_style_prompt", prevCustom)
            pcall(function()
              if edit_preset_style_btn then
                edit_preset_style_btn.setText(t("Style") .. ": " .. tostring(newLabel))
              end
            end)
          end)
        end,
      },
      makeSwitchItem("edit_preset_translate_sw", "Translate result text", target.translateText == true),
      makeSwitchItem("edit_preset_ai_sw", "Use AI mode", target.useAIMode ~= false),
      makeSwitchItem("edit_preset_emoji_sw", "Add Emojis to the result text", target.addEmoji == true),
      makeSwitchItem("edit_preset_spoken_cmd_sw", "Convert spoken formatting commands (new line, new paragraph)", target.spokenCommands == true),
      makeSwitchItem("edit_preset_preview_sw", "Show Preview", target.showPreview == true),
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "12dp",
        btn(t("Save"), "#16A34A", function()
          vibrate()
          local newName = trim(tostring(edit_preset_name_input.getText()))
          if newName == "" then
            service.speak(t("Please enter a preset name first"))
            return
          end
          target.name = newName
          target.selectedMode = editedStyle
          target.customStylePrompt = editedCustomPrompt
          target.translateText = edit_preset_translate_sw and edit_preset_translate_sw.isChecked() or false
          target.useAIMode = edit_preset_ai_sw and (edit_preset_ai_sw.isChecked() ~= false) or false
          target.addEmoji = edit_preset_emoji_sw and edit_preset_emoji_sw.isChecked() or false
          if edit_preset_spoken_cmd_sw then
            target.spokenCommands = (edit_preset_spoken_cmd_sw.isChecked() == true)
          end
          if edit_preset_preview_sw then
            target.showPreview = (edit_preset_preview_sw.isChecked() == true)
          end
          saveWorkflowPresets(presetsList)
          if presetEditDlg then
            pcall(function() presetEditDlg.dismiss() end)
            presetEditDlg = nil
          end
          service.speak(t("Preset updated"))
          showPresetsDialog()
        end, 1),
        btn(t("Back"), "#475569", function()
          vibrate()
          if presetEditDlg then
            pcall(function() presetEditDlg.dismiss() end)
            presetEditDlg = nil
          end
        end, 1),
      },
    },
  })
end

function applyWorkflowPreset(picked)
  if type(picked) ~= "table" then
    return false
  end
  if picked.selectedLanguage then
    settings.selectedLanguage = picked.selectedLanguage
    save("selected_language", picked.selectedLanguage)
  end
  if picked.selectedTargetLanguage then
    settings.selectedTargetLanguage = picked.selectedTargetLanguage
    save("selected_target_language", picked.selectedTargetLanguage)
  end
  settings.translateText = (picked.translateText == true)
  save("translate_text", settings.translateText)
  settings.selectedMode = normalizeTextStyle(picked.selectedMode or "normal")
  save("selected_mode", settings.selectedMode)
  if picked.customStylePrompt and picked.customStylePrompt ~= "" then
    settings.customStylePrompt = picked.customStylePrompt
    save("custom_style_prompt", picked.customStylePrompt)
  end
  settings.useAIMode = (picked.useAIMode ~= false)
  save("use_ai_mode", settings.useAIMode)
  settings.addEmoji = (picked.addEmoji == true)
  save("add_emoji", settings.addEmoji)
  if picked.rewriteDepth ~= nil then
    settings.rewriteDepth = (type(normalizeRewriteDepth) == "function" and normalizeRewriteDepth(picked.rewriteDepth)) or tostring(picked.rewriteDepth)
    save("rewrite_depth", settings.rewriteDepth)
  end
  if picked.spokenCommands ~= nil then
    settings.spokenCommands = (picked.spokenCommands == true)
    save("spoken_commands", settings.spokenCommands)
  end
  if picked.voiceInsertMode == "clear_and_insert" or picked.voiceInsertMode == "insert_without_clearing" then
    settings.voiceInsertMode = picked.voiceInsertMode
    save("voice_insert_mode", settings.voiceInsertMode)
  end
  if picked.enhanceInsertMode == "clear_and_insert" or picked.enhanceInsertMode == "insert_without_clearing" then
    settings.enhanceInsertMode = picked.enhanceInsertMode
    save("enhance_insert_mode", settings.enhanceInsertMode)
  end
  if picked.showPreview ~= nil then
    settings.showPreview = (picked.showPreview == true)
    save("show_preview", settings.showPreview)
  end
  recordRecentTextStyle(settings.selectedMode)
  if type(updateTTS) == "function" then
    updateTTS()
  end
  return true
end

function showQuickPresetSwitcherDialog()
  if presetQuickDlg then
    pcall(function() presetQuickDlg.dismiss() end)
    presetQuickDlg = nil
  end
  local presets = loadWorkflowPresets()
  if #presets == 0 then
    service.speak(t("No presets saved yet"))
    showPresetsDialog()
    return
  end
  local container = {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "14dp",
    {
      TextView,
      text = t("Tap a preset below to switch immediately."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#CBD5E1",
      textSize = 13,
      padding = "8dp",
    },
  }
  for _, p in ipairs(presets) do
    local picked = p
    local styleLabel = getTextStyleDisplayLabel(picked.selectedMode or "normal")
    local summary = picked.name .. " (" .. styleLabel .. ")"
    table.insert(container, btn(summary, "#7C3AED", function()
      vibrate()
      applyWorkflowPreset(picked)
      if presetQuickDlg then
        pcall(function() presetQuickDlg.dismiss() end)
        presetQuickDlg = nil
      end
      service.speak(t("Preset applied") .. ": " .. picked.name)
    end))
  end
  table.insert(container, btn(t("Manage Presets"), "#0284C7", function()
    vibrate()
    if presetQuickDlg then
      pcall(function() presetQuickDlg.dismiss() end)
      presetQuickDlg = nil
    end
    showPresetsDialog()
  end))
  table.insert(container, btn(t("Back"), "#475569", function()
    vibrate()
    if presetQuickDlg then
      pcall(function() presetQuickDlg.dismiss() end)
      presetQuickDlg = nil
    end
  end))
  presetQuickDlg = dlgCreate(t("Switch Quick Preset"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    container,
  })
end

function showPresetsDialog()
  if presetsDlg then
    pcall(function() presetsDlg.dismiss() end)
    presetsDlg = nil
  end
  local presets = loadWorkflowPresets()
  local rows = {}
  for idx, p in ipairs(presets) do
    local styleLabel = getTextStyleDisplayLabel(p.selectedMode or "normal")
    local summary = idx .. ". " .. p.name .. " (" .. styleLabel .. ", " .. tostring(p.selectedLanguage or "English")
    if p.translateText then
      summary = summary .. " -> " .. tostring(p.selectedTargetLanguage or "")
    end
    summary = summary .. ")"
    table.insert(rows, summary)
  end
  if #rows == 0 then
    table.insert(rows, t("No presets saved yet"))
  end

  presetsDlg = dlgCreate(t("Quick Presets"), {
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
        text = t("Save your current language, translation, AI, emoji, and text style settings as a 1-tap preset."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#CBD5E1",
        textSize = 13,
        padding = "8dp",
      },
      {
        EditText,
        id = "preset_name_input",
        hint = t("Enter preset name (e.g., Formal English)"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "10dp",
        singleLine = true,
      },
      btn(t("Save Current Settings as Preset"), "#16A34A", function()
        vibrate()
        local pName = trim(tostring(preset_name_input.getText()))
        if pName == "" then
          service.speak(t("Please enter a preset name first"))
          return
        end
        local entry = {
          name = pName,
          selectedLanguage = settings.selectedLanguage,
          selectedTargetLanguage = settings.selectedTargetLanguage,
          translateText = settings.translateText == true,
          selectedMode = normalizeTextStyle(settings.selectedMode),
          customStylePrompt = settings.customStylePrompt or "",
          useAIMode = settings.useAIMode ~= false,
          addEmoji = settings.addEmoji == true,
          rewriteDepth = (type(normalizeRewriteDepth) == "function" and normalizeRewriteDepth(settings.rewriteDepth)) or settings.rewriteDepth or "balanced",
          spokenCommands = (settings.spokenCommands == true),
          voiceInsertMode = settings.voiceInsertMode or "insert_without_clearing",
          enhanceInsertMode = settings.enhanceInsertMode or "clear_and_insert",
          showPreview = (settings.showPreview == true),
        }
        local updated = { entry }
        for _, item in ipairs(presets) do
          if tostring(item.name):lower() ~= pName:lower() then
            table.insert(updated, item)
          end
        end
        saveWorkflowPresets(updated)
        service.speak(t("Preset saved") .. ": " .. pName)
        showPresetsDialog()
      end),
      {
        TextView,
        text = t("Saved Presets"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        padding = "10dp",
      },
      {
        ListView,
        id = "presets_listview",
        layout_width = "fill",
        layout_height = "260dp",
        backgroundColor = "#FFFFFF",
      },
      btn(t("Back"), "#475569", function()
        vibrate()
        if presetsDlg then
          pcall(function() presetsDlg.dismiss() end)
          presetsDlg = nil
        end
      end),
    },
  })

  pcall(function()
    if presets_listview then
      presets_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, rows))
      if #presets > 0 then
        presets_listview.setOnItemClickListener({
          onItemClick = function(_, _, pos, _)
            local picked = presets[pos + 1]
            if not picked then return end
            vibrate()
            if presetItemDlg then
              pcall(function() presetItemDlg.dismiss() end)
              presetItemDlg = nil
            end
            local detailText = t("Style") .. ": " .. getTextStyleDisplayLabel(picked.selectedMode or "normal")
              .. "\n" .. t("Source Language") .. ": " .. tostring(picked.selectedLanguage or "")
              .. "\n" .. t("Target Language") .. ": " .. tostring(picked.selectedTargetLanguage or "")
              .. "\n" .. t("Translate") .. ": " .. ((picked.translateText and t("Yes")) or t("No"))
              .. "\n" .. t("Use AI mode") .. ": " .. ((picked.useAIMode ~= false and t("Yes")) or t("No"))
            presetItemDlg = dlgCreate(picked.name, {
              LinearLayout,
              orientation = LinearLayout.VERTICAL,
              layout_width = "fill",
              layout_height = "wrap_content",
              backgroundColor = "#0F172A",
              padding = "16dp",
              {
                TextView,
                text = detailText,
                layout_width = "fill",
                layout_height = "wrap_content",
                textColor = "#F8FAFC",
                backgroundColor = "#1E293B",
                padding = "12dp",
                textSize = 14,
              },
              btn(t("Apply Preset"), "#16A34A", function()
                vibrate()
                applyWorkflowPreset(picked)
                if presetItemDlg then
                  pcall(function() presetItemDlg.dismiss() end)
                  presetItemDlg = nil
                end
                if presetsDlg then
                  pcall(function() presetsDlg.dismiss() end)
                  presetsDlg = nil
                end
                service.speak(t("Preset applied") .. ": " .. picked.name)
              end),
              btn(t("Edit Preset"), "#0284C7", function()
                vibrate()
                if presetItemDlg then
                  pcall(function() presetItemDlg.dismiss() end)
                  presetItemDlg = nil
                end
                showEditPresetDialog(presets, pos + 1)
              end),
              btn(t("Delete"), "#DC2626", function()
                vibrate()
                table.remove(presets, pos + 1)
                saveWorkflowPresets(presets)
                if presetItemDlg then
                  pcall(function() presetItemDlg.dismiss() end)
                  presetItemDlg = nil
                end
                service.speak(t("Preset deleted"))
                showPresetsDialog()
              end),
              btn(t("Back"), "#475569", function()
                vibrate()
                if presetItemDlg then
                  pcall(function() presetItemDlg.dismiss() end)
                  presetItemDlg = nil
                end
              end),
            })
          end,
        })
      end
    end
  end)
end
