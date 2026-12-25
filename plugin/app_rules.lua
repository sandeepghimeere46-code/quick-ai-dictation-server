POPULAR_APP_TEMPLATES = {
  { name = "WhatsApp", packageName = "com.whatsapp" },
  { name = "Telegram", packageName = "org.telegram.messenger" },
  { name = "Gmail", packageName = "com.google.android.gm" },
  { name = "Messages", packageName = "com.google.android.apps.messaging" },
  { name = "Instagram", packageName = "com.instagram.android" },
  { name = "YouTube", packageName = "com.google.android.youtube" },
}

APP_TRANSLATE_MODES = {
  { id = "keep", label = "Keep Global Translate Setting" },
  { id = "on", label = "Force Translate ON" },
  { id = "off", label = "Force Translate OFF" },
}

lastDetectedPackage = lastDetectedPackage or ""
appRulesDlg = nil
appRuleItemDlg = nil
appRuleEditDlg = nil

local function normalizeTranslateMode(val)
  local v = trim(tostring(val or "keep")):lower()
  if v == "on" or v == "off" then return v end
  return "keep"
end

local function getTranslateModeLabel(val)
  local m = normalizeTranslateMode(val)
  for _, item in ipairs(APP_TRANSLATE_MODES) do
    if item.id == m then return t(item.label) end
  end
  return t("Keep Global Translate Setting")
end

function detectActivePackageName(nodeHint)
  local target = nodeHint
  if not target then
    pcall(function() target = node end)
  end
  if not target then
    pcall(function() target = service.getEditText() end)
  end
  if target then
    local okPkg, pkg = pcall(function()
      if target.getPackageName then
        return target.getPackageName()
      end
      return target.packageName
    end)
    if okPkg and pkg ~= nil then
      local cleaned = trim(tostring(pkg))
      if cleaned ~= "" then
        lastDetectedPackage = cleaned
        return cleaned
      end
    end
  end
  return lastDetectedPackage
end

function loadAppStyleRules()
  local raw = tostring(settings.appStyleRulesJson or "")
  if raw == "" and type(getPrefString) == "function" then
    raw = getPrefString("app_style_rules_json", "")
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
    if type(item) == "table" and trim(item.packageName or "") ~= "" then
      table.insert(res, {
        packageName = trim(item.packageName),
        appName = trim(item.appName or "") ~= "" and trim(item.appName) or trim(item.packageName),
        styleId = normalizeTextStyle(item.styleId or "normal"),
        translateMode = normalizeTranslateMode(item.translateMode or "keep"),
        presetName = trim(tostring(item.presetName or "")),
        targetLangOverride = trim(tostring(item.targetLangOverride or "")),
      })
    end
  end
  return res
end

function saveAppStyleRules(list)
  local ok, enc = pcall(cjson.encode, list or {})
  if ok and enc then
    settings.appStyleRulesJson = enc
    save("app_style_rules_json", enc)
  end
end

local function findMatchingAppRule(pkgName)
  if not settings.enableAppStyleRules then
    return nil
  end
  local qPkg = trim(tostring(pkgName or "")):lower()
  if qPkg == "" then
    return nil
  end
  local rules = loadAppStyleRules()
  for _, rule in ipairs(rules) do
    local rPkg = trim(tostring(rule.packageName or "")):lower()
    if rPkg ~= "" and (qPkg == rPkg or qPkg:find(rPkg, 1, true)) then
      return rule
    end
  end
  return nil
end

function resolveEffectiveAppPreset(pkgName)
  local rule = findMatchingAppRule(pkgName)
  if not rule or trim(tostring(rule.presetName or "")) == "" then
    return nil
  end
  if type(loadWorkflowPresets) ~= "function" then
    return nil
  end
  local want = trim(tostring(rule.presetName)):lower()
  for _, p in ipairs(loadWorkflowPresets()) do
    if trim(tostring(p.name or "")):lower() == want then
      return p
    end
  end
  return nil
end

function resolveEffectiveTextStyle(pkgName)
  local baseStyle = normalizeTextStyle(settings.selectedMode)
  local rule = findMatchingAppRule(pkgName)
  if rule then
    if rule.styleId and rule.styleId ~= "" and rule.styleId ~= "normal" then
      return normalizeTextStyle(rule.styleId)
    end
    local preset = resolveEffectiveAppPreset(pkgName)
    if preset and preset.selectedMode then
      return normalizeTextStyle(preset.selectedMode)
    end
    return normalizeTextStyle(rule.styleId)
  end
  return baseStyle
end

function resolveEffectiveTranslateEnabled(pkgName, baseTranslate)
  local rule = findMatchingAppRule(pkgName)
  if rule then
    local tm = normalizeTranslateMode(rule.translateMode)
    if tm == "on" then return true end
    if tm == "off" then return false end
    local preset = resolveEffectiveAppPreset(pkgName)
    if preset and preset.translateText ~= nil then
      return preset.translateText == true
    end
  end
  return baseTranslate == true
end

function resolveEffectiveTargetLanguage(pkgName, baseTargetLang)
  local rule = findMatchingAppRule(pkgName)
  if rule then
    if trim(tostring(rule.targetLangOverride or "")) ~= "" then
      return trim(tostring(rule.targetLangOverride))
    end
    local preset = resolveEffectiveAppPreset(pkgName)
    if preset and trim(tostring(preset.selectedTargetLanguage or "")) ~= "" then
      return trim(tostring(preset.selectedTargetLanguage))
    end
  end
  return baseTargetLang
end

function showAppStyleRulesDialog()
  if appRulesDlg then
    pcall(function() appRulesDlg.dismiss() end)
    appRulesDlg = nil
  end
  detectActivePackageName(nil)
  local rules = loadAppStyleRules()
  local pendingStyleId = normalizeTextStyle(settings.selectedMode)
  local pendingTranslateMode = "keep"
  local pendingPresetName = ""
  local pendingTargetLang = ""

  local savedPresets = (type(loadWorkflowPresets) == "function" and loadWorkflowPresets()) or {}
  local presetLabels = { t("Preset Link: None") }
  for _, p in ipairs(savedPresets) do
    table.insert(presetLabels, tostring(p.name))
  end

  local rows = {}
  for idx, rule in ipairs(rules) do
    local styleLbl = getTextStyleDisplayLabel(rule.styleId)
    local rowTxt = idx .. ". " .. tostring(rule.appName) .. " (" .. tostring(rule.packageName) .. ") -> " .. styleLbl
    if rule.presetName and rule.presetName ~= "" then
      rowTxt = rowTxt .. " [" .. tostring(rule.presetName) .. "]"
    end
    if rule.targetLangOverride and rule.targetLangOverride ~= "" then
      rowTxt = rowTxt .. " [" .. tostring(rule.targetLangOverride) .. "]"
    end
    if rule.translateMode == "on" then
      rowTxt = rowTxt .. " [" .. t("Translate") .. ": " .. t("Yes") .. "]"
    elseif rule.translateMode == "off" then
      rowTxt = rowTxt .. " [" .. t("Translate") .. ": " .. t("No") .. "]"
    end
    table.insert(rows, rowTxt)
  end
  if #rows == 0 then
    table.insert(rows, t("No app style rules added yet"))
  end

  local templateLabels = { t("Select a popular app template...") }
  for _, tpl in ipairs(POPULAR_APP_TEMPLATES) do
    table.insert(templateLabels, tpl.name .. " (" .. tpl.packageName .. ")")
  end

  local translateModeLabels = {}
  for _, tm in ipairs(APP_TRANSLATE_MODES) do
    table.insert(translateModeLabels, t(tm.label))
  end

  appRulesDlg = dlgCreate(t("App Auto Style Rules"), {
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
      makeSwitchItem("enable_app_style_rules_switch", "Enable Per-App Auto Style", settings.enableAppStyleRules == true),
      {
        TextView,
        id = "last_detected_pkg_text",
        text = t("Last detected app:") .. " " .. ((lastDetectedPackage ~= "" and lastDetectedPackage) or t("None")),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 12,
        padding = "8dp",
      },
      {
        Spinner,
        id = "app_template_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      {
        EditText,
        id = "rule_app_name_input",
        hint = t("App Label (Optional)"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#1E293B",
        textColor = "#FFFFFF",
        hintTextColor = "#94A3B8",
        padding = "10dp",
        singleLine = true,
      },
      {
        EditText,
        id = "rule_pkg_name_input",
        hint = t("Package Name (e.g., com.whatsapp)"),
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
        text = t("Per-App Auto Translation"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        Spinner,
        id = "app_rule_translate_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      {
        Spinner,
        id = "app_rule_preset_spinner",
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      {
        Button,
        id = "app_rule_target_lang_btn",
        text = t("Target Language Override") .. ": " .. t("Default"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#334155",
        textColor = "#FFFFFF",
        padding = "10dp",
        allCaps = false,
        onClick = function()
          vibrate()
          showLangDialog(t("Target Language Override"), (pendingTargetLang ~= "" and pendingTargetLang or settings.selectedTargetLanguage), function(pickedLang)
            pendingTargetLang = pickedLang
            pcall(function()
              if app_rule_target_lang_btn then
                app_rule_target_lang_btn.setText(t("Target Language Override") .. ": " .. tostring(pickedLang))
              end
            end)
          end)
        end,
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        btn(t("Use Last App"), "#0284C7", function()
          vibrate()
          if lastDetectedPackage ~= "" then
            pcall(function()
              if rule_pkg_name_input then rule_pkg_name_input.setText(lastDetectedPackage) end
              if rule_app_name_input and trim(tostring(rule_app_name_input.getText())) == "" then
                rule_app_name_input.setText(lastDetectedPackage)
              end
            end)
            service.speak(lastDetectedPackage)
          else
            service.speak(t("No recent app detected yet"))
          end
        end, 1),
        {
          Button,
          id = "app_rule_pick_style_btn",
          text = t("Style") .. ": " .. getTextStyleDisplayLabel(pendingStyleId),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = "#0D9488",
          textColor = "#FFFFFF",
          padding = "10dp",
          allCaps = false,
          onClick = function()
            vibrate()
            local prevGlobal = settings.selectedMode
            showTextStyleDialog(function(newLabel)
              pendingStyleId = normalizeTextStyle(settings.selectedMode)
              settings.selectedMode = prevGlobal
              save("selected_mode", prevGlobal)
              pcall(function()
                if app_rule_pick_style_btn then
                  app_rule_pick_style_btn.setText(t("Style") .. ": " .. tostring(newLabel))
                end
              end)
            end)
          end,
        },
      },
      btn(t("Add / Update App Rule"), "#16A34A", function()
        vibrate()
        local pkg = trim(tostring(rule_pkg_name_input.getText()))
        local lbl = trim(tostring(rule_app_name_input.getText()))
        if pkg == "" then
          service.speak(t("Please enter a package name first"))
          return
        end
        if lbl == "" then
          lbl = pkg
        end
        local updated = { { appName = lbl, packageName = pkg, styleId = pendingStyleId, translateMode = pendingTranslateMode, presetName = pendingPresetName, targetLangOverride = pendingTargetLang } }
        for _, item in ipairs(rules) do
          if tostring(item.packageName):lower() ~= pkg:lower() then
            table.insert(updated, item)
          end
        end
        saveAppStyleRules(updated)
        service.speak(t("App style rule saved"))
        showAppStyleRulesDialog()
      end),
      {
        TextView,
        text = t("Saved App Rules"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        padding = "10dp",
      },
      {
        ListView,
        id = "app_rules_listview",
        layout_width = "fill",
        layout_height = "220dp",
        backgroundColor = "#FFFFFF",
      },
      btn(t("Back"), "#475569", function()
        vibrate()
        if appRulesDlg then
          pcall(function() appRulesDlg.dismiss() end)
          appRulesDlg = nil
        end
      end),
    },
  })

  if type(bindSettingSwitch) == "function" then
    bindSettingSwitch(enable_app_style_rules_switch, "enableAppStyleRules", "enable_app_style_rules", "Per-app auto style enabled", "Per-app auto style disabled")
  end

  pcall(function()
    if app_template_spinner then
      app_template_spinner.setAdapter(ArrayAdapter(service, android.R.layout.simple_spinner_item, templateLabels))
      app_template_spinner.setOnItemSelectedListener({
        onItemSelected = function(_, _, pos, _)
          if pos >= 1 then
            local tpl = POPULAR_APP_TEMPLATES[pos]
            if tpl then
              if rule_app_name_input then rule_app_name_input.setText(tpl.name) end
              if rule_pkg_name_input then rule_pkg_name_input.setText(tpl.packageName) end
            end
          end
        end,
      })
    end
  end)

  pcall(function()
    if app_rule_translate_spinner then
      app_rule_translate_spinner.setAdapter(ArrayAdapter(service, android.R.layout.simple_spinner_item, translateModeLabels))
      app_rule_translate_spinner.setSelection(0)
      app_rule_translate_spinner.setOnItemSelectedListener({
        onItemSelected = function(_, _, pos, _)
          local tm = APP_TRANSLATE_MODES[pos + 1]
          if tm then
            pendingTranslateMode = tm.id
          end
        end,
      })
    end
    if app_rule_preset_spinner then
      app_rule_preset_spinner.setAdapter(ArrayAdapter(service, android.R.layout.simple_spinner_item, presetLabels))
      app_rule_preset_spinner.setSelection(0)
      app_rule_preset_spinner.setOnItemSelectedListener({
        onItemSelected = function(_, _, pos, _)
          if pos >= 1 and savedPresets[pos] then
            pendingPresetName = tostring(savedPresets[pos].name or "")
            if savedPresets[pos].selectedMode then
              pendingStyleId = normalizeTextStyle(savedPresets[pos].selectedMode)
              pcall(function()
                if app_rule_pick_style_btn then
                  app_rule_pick_style_btn.setText(t("Style") .. ": " .. getTextStyleDisplayLabel(pendingStyleId))
                end
              end)
            end
          else
            pendingPresetName = ""
          end
        end,
      })
    end
  end)

  pcall(function()
    if app_rules_listview then
      app_rules_listview.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, rows))
      if #rules > 0 then
        app_rules_listview.setOnItemClickListener({
          onItemClick = function(_, _, pos, _)
            local picked = rules[pos + 1]
            if not picked then return end
            vibrate()
            if appRuleItemDlg then
              pcall(function() appRuleItemDlg.dismiss() end)
              appRuleItemDlg = nil
            end
            appRuleItemDlg = dlgCreate(picked.appName, {
              LinearLayout,
              orientation = LinearLayout.VERTICAL,
              layout_width = "fill",
              layout_height = "wrap_content",
              backgroundColor = "#0F172A",
              padding = "16dp",
              {
                TextView,
                text = picked.packageName .. "\n" .. t("Style") .. ": " .. getTextStyleDisplayLabel(picked.styleId) .. "\n" .. t("Per-App Auto Translation") .. ": " .. getTranslateModeLabel(picked.translateMode) .. "\n" .. t("Quick Presets") .. ": " .. ((picked.presetName and picked.presetName ~= "" and picked.presetName) or t("None")) .. "\n" .. t("Target Language Override") .. ": " .. ((picked.targetLangOverride and picked.targetLangOverride ~= "" and picked.targetLangOverride) or t("Default")),
                layout_width = "fill",
                layout_height = "wrap_content",
                textColor = "#F8FAFC",
                backgroundColor = "#1E293B",
                padding = "12dp",
                textSize = 14,
              },
              btn(t("Change Style"), "#0D9488", function()
                vibrate()
                if appRuleItemDlg then pcall(function() appRuleItemDlg.dismiss() end); appRuleItemDlg = nil end
                local savedGlobal = settings.selectedMode
                showTextStyleDialog(function()
                  picked.styleId = normalizeTextStyle(settings.selectedMode)
                  settings.selectedMode = savedGlobal
                  save("selected_mode", savedGlobal)
                  saveAppStyleRules(rules)
                  service.speak(t("App style rule saved"))
                  showAppStyleRulesDialog()
                end)
              end),
              btn(t("Edit App Info"), "#2563EB", function()
                vibrate()
                if appRuleItemDlg then pcall(function() appRuleItemDlg.dismiss() end); appRuleItemDlg = nil end
                if appRuleEditDlg then pcall(function() appRuleEditDlg.dismiss() end); appRuleEditDlg = nil end
                appRuleEditDlg = dlgCreate(t("Edit App Info"), {
                  LinearLayout,
                  orientation = LinearLayout.VERTICAL,
                  layout_width = "fill",
                  layout_height = "wrap_content",
                  backgroundColor = "#0F172A",
                  padding = "14dp",
                  {
                    TextView,
                    text = t("App Label (Optional)"),
                    layout_width = "fill",
                    layout_height = "wrap_content",
                    textColor = "#E2E8F0",
                    textSize = 13,
                    padding = "6dp",
                  },
                  {
                    EditText,
                    id = "edit_rule_app_label_input",
                    text = tostring(picked.appName or ""),
                    layout_width = "fill",
                    layout_height = "wrap_content",
                    backgroundColor = "#1E293B",
                    textColor = "#FFFFFF",
                    padding = "10dp",
                    singleLine = true,
                  },
                  {
                    TextView,
                    text = t("Package Name (e.g., com.whatsapp)"),
                    layout_width = "fill",
                    layout_height = "wrap_content",
                    textColor = "#E2E8F0",
                    textSize = 13,
                    padding = "6dp",
                  },
                  {
                    EditText,
                    id = "edit_rule_pkg_name_input",
                    text = tostring(picked.packageName or ""),
                    layout_width = "fill",
                    layout_height = "wrap_content",
                    backgroundColor = "#1E293B",
                    textColor = "#FFFFFF",
                    padding = "10dp",
                    singleLine = true,
                  },
                  {
                    LinearLayout,
                    orientation = LinearLayout.HORIZONTAL,
                    layout_width = "fill",
                    layout_height = "wrap_content",
                    layout_marginTop = "10dp",
                    btn(t("Save"), "#16A34A", function()
                      vibrate()
                      local newPkg = trim(tostring(edit_rule_pkg_name_input.getText()))
                      local newLbl = trim(tostring(edit_rule_app_label_input.getText()))
                      if newPkg == "" then
                        service.speak(t("Please enter a package name first"))
                        return
                      end
                      if newLbl == "" then newLbl = newPkg end
                      picked.packageName = newPkg
                      picked.appName = newLbl
                      saveAppStyleRules(rules)
                      if appRuleEditDlg then pcall(function() appRuleEditDlg.dismiss() end); appRuleEditDlg = nil end
                      service.speak(t("App style rule saved"))
                      showAppStyleRulesDialog()
                    end, 1),
                    btn(t("Back"), "#475569", function()
                      vibrate()
                      if appRuleEditDlg then pcall(function() appRuleEditDlg.dismiss() end); appRuleEditDlg = nil end
                    end, 1),
                  },
                })
              end),
              btn(t("Cycle Translate Mode"), "#0284C7", function()
                vibrate()
                local cur = normalizeTranslateMode(picked.translateMode)
                picked.translateMode = (cur == "keep" and "on") or (cur == "on" and "off") or "keep"
                saveAppStyleRules(rules)
                if appRuleItemDlg then pcall(function() appRuleItemDlg.dismiss() end); appRuleItemDlg = nil end
                service.speak(getTranslateModeLabel(picked.translateMode))
                showAppStyleRulesDialog()
              end),
              btn(t("Clear Language Override"), "#475569", function()
                vibrate()
                picked.targetLangOverride = ""
                saveAppStyleRules(rules)
                if appRuleItemDlg then pcall(function() appRuleItemDlg.dismiss() end); appRuleItemDlg = nil end
                service.speak(t("App style rule saved"))
                showAppStyleRulesDialog()
              end),
              btn(t("Delete"), "#DC2626", function()
                vibrate()
                table.remove(rules, pos + 1)
                saveAppStyleRules(rules)
                if appRuleItemDlg then pcall(function() appRuleItemDlg.dismiss() end); appRuleItemDlg = nil end
                service.speak(t("App rule deleted"))
                showAppStyleRulesDialog()
              end),
              btn(t("Back"), "#475569", function()
                vibrate()
                if appRuleItemDlg then pcall(function() appRuleItemDlg.dismiss() end); appRuleItemDlg = nil end
              end),
            })
          end,
        })
      end
    end
  end)
end
