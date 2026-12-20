function getOrderedLangs()
  local list = {}
  local seen = {}
  local function addIf(langName)
    if langName and not seen[langName] and languageCodes[langName] then
      table.insert(list, langName)
      seen[langName] = true
    end
  end

  addIf(settings.selectedLanguage)
  addIf(settings.selectedTargetLanguage)
  for _, langName in ipairs(recentLanguages) do
    addIf(langName)
  end
  local remaining = {}
  for langName, _ in pairs(languageCodes) do
    if not seen[langName] then
      table.insert(remaining, langName)
    end
  end
  table.sort(remaining, function(a, b)
    return string.lower(a) < string.lower(b)
  end)
  for _, langName in ipairs(remaining) do
    table.insert(list, langName)
  end
  return list
end

function showLangDialog(title, currentSelected, onSelect)
  local ordered = getOrderedLangs()
  local function formatLangRow(langName)
    if currentSelected and langName == currentSelected then
      return langName .. " (" .. t("Selected") .. ")"
    end
    return langName
  end

  local displayRows = {}
  for _, l in ipairs(ordered) do
    table.insert(displayRows, formatLangRow(l))
  end

  dialog = dlgCreate(title, {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "fill",
    {
      EditText,
      id = "search_box",
      hint = t("Search languages"),
      layout_width = "fill",
      layout_height = "wrap_content",
      textSize = 12,
      singleLine = true,
    },
    {
      ListView,
      id = "languageListView",
      layout_width = "fill",
      layout_height = "0dp",
      layout_weight = 1,
    },
    btn(t("Back"), "#475569", function()
      vibrate()
      if dialog then
        dialog.dismiss()
      end
    end),
  })

  local visibleRaw = ordered
  languageListView.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, displayRows))
  search_box.addTextChangedListener({
    onTextChanged = function(seqText)
      local q = trim(tostring(seqText or "")):lower()
      local filteredRaw = {}
      local filteredDisp = {}
      for _, l in ipairs(ordered) do
        if q == "" or string.find(l:lower(), q, 1, true) then
          table.insert(filteredRaw, l)
          table.insert(filteredDisp, formatLangRow(l))
        end
      end
      visibleRaw = filteredRaw
      languageListView.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, filteredDisp))
    end,
  })
  languageListView.setOnItemClickListener({
    onItemClick = function(_, _, position, _)
      local pickedLang = visibleRaw[position + 1]
      if pickedLang then
        vibrate()
        pcall(function() service.speak(t("Language set to") .. " " .. pickedLang) end)
        onSelect(pickedLang)
        if dialog then
          dialog.dismiss()
        end
      end
    end,
  })
end
