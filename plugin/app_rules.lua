POPULAR_APP_TEMPLATES = {
  { name = "WhatsApp", packageName = "com.whatsapp" },
  { name = "Telegram", packageName = "org.telegram.messenger" },
  { name = "Gmail", packageName = "com.google.android.gm" },
  { name = "Messages", packageName = "com.google.android.apps.messaging" },
  { name = "Instagram", packageName = "com.instagram.android" },
  { name = "YouTube", packageName = "com.google.android.youtube" },
}

lastDetectedPackage = lastDetectedPackage or ""
appRulesDlg = nil
appRuleItemDlg = nil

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

function resolveEffectiveTextStyle(pkgName)
  local baseStyle = normalizeTextStyle(settings.selectedMode)
  if not settings.enableAppStyleRules then
    return baseStyle
  end
  local qPkg = trim(tostring(pkgName or "")):lower()
  if qPkg == "" then
    return baseStyle
  end
  local rules = loadAppStyleRules()
  for _, rule in ipairs(rules) do
    local rPkg = trim(tostring(rule.packageName or "")):lower()
    if rPkg ~= "" and (qPkg == rPkg or qPkg:find(rPkg, 1, true)) then
      return normalizeTextStyle(rule.styleId)
    end
  end
  return baseStyle
end

function showAppStyleRulesDialog()
  if appRulesDlg then
    pcall(function() appRulesDlg.dismiss() end)
    appRulesDlg = nil
  end
  detectActivePackageName(nil)
  local rules = loadAppStyleRules()
  local pendingStyleId = normalizeTextStyle(settings.selectedMode)

  local rows = {}
  for idx, rule in ipairs(rules) do
    local styleLbl = getTextStyleDisplayLabel(rule.styleId)
    table.insert(rows, idx .. ". " .. tostring(rule.appName) .. " (" .. tostring(rule.packageName) .. ") -> " .. styleLbl)
  end
  if #rows == 0 then
    table.insert(rows, t("No app style rules added yet"))
  end

  local templateLabels = { t("Select a popular app template...") }
  for _, tpl in ipairs(POPULAR_APP_TEMPLATES) do
    table.insert(templateLabels, tpl.name .. " (" .. tpl.packageName .. ")")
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
        local updated = { { appName = lbl, packageName = pkg, styleId = pendingStyleId } }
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
                text = picked.packageName .. "\n" .. t("Style") .. ": " .. getTextStyleDisplayLabel(picked.styleId),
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
