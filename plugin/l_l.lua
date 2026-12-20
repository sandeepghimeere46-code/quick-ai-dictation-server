function getOrderedLangs()
  local v3, v5
  local tbl = {}
  local tbl2 = {}
  local function v7(arg)
    local v15
    if arg then
      v15 = tbl2[arg]
      if not v15 then
        table.insert(tbl, arg)
        tbl2[arg] = true
      end
    end
  end

  v7(settings.selectedLanguage)
  v7(settings.selectedTargetLanguage)
  for v14, v15 in ipairs(recentLanguages) do
    v7(v15)
  end
  local v8 = {}
  for v14, v15 in pairs(languageCodes) do
    v3 = tbl2[v14]
    if not v3 then
      table.insert(v8, v14)
    end
  end
  table.sort(v8, function(arg, arg2)
    return string.lower(arg) < string.lower(arg2)
  end)
  local v9 = {}
  local v10 = {}
  for v14, v15 in ipairs(v8) do
    v5 = string.lower(v15):match("^english")
    if v5 then
      table.insert(v9, v15)
    else
      table.insert(v10, v15)
    end
  end
  for v14, v15 in ipairs(v9) do
    table.insert(tbl, v15)
  end
  for v14, v15 in ipairs(v10) do
    table.insert(tbl, v15)
  end
  return tbl
end

function showLangDialog(title, mode, onSelect)
  local v4 = getOrderedLangs()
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
      layout_height = "wrap",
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
    btn(t("Go Back"), "#F44336", function()
      if dialog then
        dialog.dismiss()
      end
    end),
  })
  languageListView.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, v4))
  search_box.addTextChangedListener({
    onTextChanged = function(seqText)
      local v19
      local v12 = tostring(seqText):lower()
      local v13 = {}
      for v20, v21 in ipairs(v4) do
        v19 = string.find(v21:lower(), v12)
        if v19 then
          table.insert(v13, v21)
        end
      end
      languageListView.setAdapter(ArrayAdapter(this, android.R.layout.simple_list_item_1, v13))
    end,
  })
  languageListView.setOnItemClickListener({
    onItemClick = function(parent, view, position, id2)
      onSelect(parent.getItemAtPosition(position))
      if dialog then
        dialog.dismiss()
      end
    end,
  })
end
