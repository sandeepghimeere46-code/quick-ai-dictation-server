welcomeDlg = nil
helpMainDlg = nil
helpCategoryDlg = nil
helpTopicDlg = nil

local function stopHelpTTS()
  pcall(function()
    if ttsEngine and ttsEngine.isSpeaking and ttsEngine.isSpeaking() then
      ttsEngine.stop()
    end
  end)
end

local function markWelcomeCompleted()
  if settings then
    settings.welcomeCompleted = true
  end
  if type(save) == "function" then
    save("welcome_completed", true)
  end
end

local function safeOpenTarget(fnName)
  local fn = _G[fnName]
  if type(fn) == "function" then
    if helpTopicDlg then pcall(function() helpTopicDlg.dismiss() end); helpTopicDlg = nil end
    if helpCategoryDlg then pcall(function() helpCategoryDlg.dismiss() end); helpCategoryDlg = nil end
    if helpMainDlg then pcall(function() helpMainDlg.dismiss() end); helpMainDlg = nil end
    fn()
    return true
  end
  return false
end

HELP_CATEGORIES = {
  {
    id = "quick_start",
    titleKey = "Quick Start & Opening Behavior",
    color = "#2563EB",
    topics = {
      {
        titleKey = "Welcome & Quick Tour",
        bodyKey = "help_body_welcome_tour",
        targetFn = "showWelcomeDialog",
      },
      {
        titleKey = "Configuration of Opening Settings",
        bodyKey = "help_body_opening_config",
        targetFn = "showConfigurationDialog",
      },
      {
        titleKey = "Show actions menu instead of starting dictation",
        bodyKey = "help_body_custom_mode",
        targetFn = "showGeneralSettingsDialog",
      },
    },
  },
  {
    id = "actions_menu",
    titleKey = "Actions Menu & Smart Tools",
    color = "#0D9488",
    topics = {
      {
        titleKey = "Start Voice Dictation (Source & Target)",
        bodyKey = "help_body_dictate_src_tgt",
        targetFn = "showOptionsDialog",
      },
      {
        titleKey = "Enhance Text Box (Source & Target)",
        bodyKey = "help_body_enhance_box",
        targetFn = "showOptionsDialog",
      },
      {
        titleKey = "Spoken AI Instruction",
        bodyKey = "help_body_spoken_ai_cmd",
        targetFn = "showCustomizeActionMenuDialog",
      },
      {
        titleKey = "Proofread Text Box",
        bodyKey = "help_body_proofread_box",
        targetFn = "showCustomizeActionMenuDialog",
      },
      {
        titleKey = "Contextual Smart Reply",
        bodyKey = "help_body_smart_reply",
        targetFn = "showCustomizeActionMenuDialog",
      },
      {
        titleKey = "Enhance & Translate Clipboard Directly",
        bodyKey = "help_body_clipboard_direct",
        targetFn = "showCustomizeActionMenuDialog",
      },
      {
        titleKey = "1-Tap Swap Languages & Switch Preset",
        bodyKey = "help_body_swap_and_preset",
        targetFn = "showCustomizeActionMenuDialog",
      },
      {
        titleKey = "Undo Last Dictation",
        bodyKey = "help_body_undo_last",
        targetFn = "showHistoryDialog",
      },
      {
        titleKey = "Chat with AI",
        bodyKey = "help_body_chat_ai",
        targetFn = "safeChatDialog",
      },
    },
  },
  {
    id = "general_dictation",
    titleKey = "General & Dictation Settings",
    color = "#7C3AED",
    topics = {
      {
        titleKey = "Continuous voice dictation",
        bodyKey = "help_body_continuous_dictation",
        targetFn = "showGeneralSettingsDialog",
      },
      {
        titleKey = "Voice Silence Timeout",
        bodyKey = "help_body_silence_timeout",
        targetFn = "showGeneralSettingsDialog",
      },
      {
        titleKey = "Customize Action Menu",
        bodyKey = "help_body_customize_action_menu",
        targetFn = "showCustomizeActionMenuDialog",
      },
      {
        titleKey = "Show Preview & Preview Studio",
        bodyKey = "help_body_preview_studio",
        targetFn = "showGeneralSettingsDialog",
      },
      {
        titleKey = "Insert into Field",
        bodyKey = "help_body_insert_into_field",
        targetFn = "showInsertIntoFieldDialog",
      },
      {
        titleKey = "Spoken Formatting & Edit Commands",
        bodyKey = "help_body_spoken_commands",
        targetFn = "showGeneralSettingsDialog",
      },
      {
        titleKey = "What do you want to add in the last of the text",
        bodyKey = "help_body_append_last",
        targetFn = "showGeneralSettingsDialog",
      },
      {
        titleKey = "Clipboard Auto-Copy Options",
        bodyKey = "help_body_clipboard_copy_opts",
        targetFn = "showGeneralSettingsDialog",
      },
    },
  },
  {
    id = "language_translation",
    titleKey = "Language & Translation Settings",
    color = "#0284C7",
    topics = {
      {
        titleKey = "Selected Source Language",
        bodyKey = "help_body_source_lang",
        targetFn = "showLanguageSettingsDialog",
      },
      {
        titleKey = "Selected Target Language",
        bodyKey = "help_body_target_lang",
        targetFn = "showLanguageSettingsDialog",
      },
      {
        titleKey = "Swap Languages & Translate Result Text",
        bodyKey = "help_body_translate_swap",
        targetFn = "showLanguageSettingsDialog",
      },
      {
        titleKey = "Preserve mixed languages naturally when enhancing",
        bodyKey = "help_body_multilingual_preserve",
        targetFn = "showLanguageSettingsDialog",
      },
    },
  },
  {
    id = "ai_privacy_styles",
    titleKey = "AI, Privacy, Models & Styles",
    color = "#4338CA",
    topics = {
      {
        titleKey = "Use AI mode",
        bodyKey = "help_body_use_ai_mode",
        targetFn = "showAISettingsDialog",
      },
      {
        titleKey = "Quick Dictate Pro & AI Availability",
        bodyKey = "help_body_default_provider",
        targetFn = "showAISettingsDialog",
      },
      {
        titleKey = "Custom API Configuration",
        bodyKey = "help_body_custom_api",
        targetFn = "showCustomAPIDialog",
      },
      {
        titleKey = "Text Styles & Custom Style Library",
        bodyKey = "help_body_text_styles",
        targetFn = "showTextStyleDialog",
      },
      {
        titleKey = "App Auto Style Rules",
        bodyKey = "help_body_app_rules",
        targetFn = "showAppStyleRulesDialog",
      },
      {
        titleKey = "Rewrite Depth & Length",
        bodyKey = "help_body_rewrite_depth",
        targetFn = "showAISettingsDialog",
      },
      {
        titleKey = "Global AI Persona / Rule",
        bodyKey = "help_body_global_persona",
        targetFn = "showGlobalAIPersonaDialog",
      },
      {
        titleKey = "Privacy Shield (Masking)",
        bodyKey = "help_body_privacy_shield",
        targetFn = "showAISettingsDialog",
      },
      {
        titleKey = "Keep very short replies verbatim (under 5 words)",
        bodyKey = "help_body_short_verbatim",
        targetFn = "showAISettingsDialog",
      },
      {
        titleKey = "Context Prompt & Emoji Controls",
        bodyKey = "help_body_context_emoji",
        targetFn = "showAISettingsDialog",
      },
      {
        titleKey = "Apply selected text style in Chat with AI",
        bodyKey = "help_body_apply_style_chat",
        targetFn = "showAISettingsDialog",
      },
    },
  },
  {
    id = "tools_data",
    titleKey = "Snippets, Dictionary, History & Stats",
    color = "#0F766E",
    topics = {
      {
        titleKey = "Voice Snippets",
        bodyKey = "help_body_voice_snippets",
        targetFn = "showVoiceSnippetsDialog",
      },
      {
        titleKey = "Word Dictionary",
        bodyKey = "help_body_word_dictionary",
        targetFn = "showWordDictionaryDialog",
      },
      {
        titleKey = "Quick Presets",
        bodyKey = "help_body_quick_presets",
        targetFn = "showPresetsDialog",
      },
      {
        titleKey = "Dictation History & Undo",
        bodyKey = "help_body_history_undo",
        targetFn = "showHistoryDialog",
      },
      {
        titleKey = "Dictation Statistics",
        bodyKey = "help_body_stats_dashboard",
        targetFn = "showDictationStatsDialog",
      },
    },
  },
  {
    id = "sound_backup_updates",
    titleKey = "Sound, Feedback, Backup & Updates",
    color = "#B45309",
    topics = {
      {
        titleKey = "TTS Announcements, Speed & Pitch",
        bodyKey = "help_body_tts_feedback",
        targetFn = "showFeedbackUISettingsDialog",
      },
      {
        titleKey = "Vibration & Sound Feedback",
        bodyKey = "help_body_vibrate_sound",
        targetFn = "showFeedbackUISettingsDialog",
      },
      {
        titleKey = "Select user interface language",
        bodyKey = "help_body_ui_language",
        targetFn = "showFeedbackUISettingsDialog",
      },
      {
        titleKey = "Backup and Restore",
        bodyKey = "help_body_backup_restore",
        targetFn = "showBackupRestoreDialog",
      },
      {
        titleKey = "Updates & What's New",
        bodyKey = "help_body_updates",
        targetFn = "showUpdateAndWhatsNewDialog",
      },
      {
        titleKey = "Developers & Reset Settings",
        bodyKey = "help_body_dev_reset",
        targetFn = "showDevelopersDialog",
      },
    },
  },
}

function showHelpTopicDetailDialog(topic)
  if not topic then return end
  if helpTopicDlg then
    pcall(function() helpTopicDlg.dismiss() end)
    helpTopicDlg = nil
  end
  local titleStr = t(topic.titleKey)
  local bodyStr = t(topic.bodyKey)
  local openTargetName = topic.targetFn

  local actionRow = {
    LinearLayout,
    orientation = LinearLayout.HORIZONTAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    layout_marginTop = "14dp",
    btn(t("Speak"), "#D97706", function()
      vibrate()
      if type(toggleConfiguredTTSSpeak) == "function" then
        toggleConfiguredTTSSpeak(titleStr .. ". " .. bodyStr)
      else
        service.speak(titleStr .. ". " .. bodyStr)
      end
    end, 1),
  }
  if openTargetName and openTargetName ~= "" and type(_G[openTargetName]) == "function" then
    table.insert(actionRow, btn(t("Open Setting"), "#16A34A", function()
      vibrate()
      stopHelpTTS()
      safeOpenTarget(openTargetName)
    end, 1))
  end
  table.insert(actionRow, btn(t("Back"), "#475569", function()
    vibrate()
    stopHelpTTS()
    if helpTopicDlg then
      pcall(function() helpTopicDlg.dismiss() end)
      helpTopicDlg = nil
    end
  end, 1))

  helpTopicDlg = dlgCreate(titleStr, {
    ScrollView,
    layout_width = "fill",
    layout_height = "wrap_content",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "16dp",
      {
        TextView,
        text = titleStr,
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 16,
        paddingBottom = "8dp",
      },
      {
        TextView,
        text = bodyStr,
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        padding = "14dp",
        textSize = 14,
      },
      actionRow,
    },
  })
end

function showHelpCategoryDialog(cat)
  if not cat then return end
  if helpCategoryDlg then
    pcall(function() helpCategoryDlg.dismiss() end)
    helpCategoryDlg = nil
  end
  local container = {
    LinearLayout,
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    padding = "14dp",
    {
      TextView,
      text = t("Tap any option below for detailed instructions, examples, voice readback, and quick jump."),
      layout_width = "fill",
      layout_height = "wrap_content",
      textColor = "#CBD5E1",
      textSize = 13,
      padding = "8dp",
    },
  }
  for _, tp in ipairs(cat.topics or {}) do
    local topicRef = tp
    table.insert(container, btn(t(topicRef.titleKey), cat.color or "#1D4ED8", function()
      vibrate()
      showHelpTopicDetailDialog(topicRef)
    end))
  end
  table.insert(container, btn(t("Back"), "#475569", function()
    vibrate()
    if helpCategoryDlg then
      pcall(function() helpCategoryDlg.dismiss() end)
      helpCategoryDlg = nil
    end
  end))
  helpCategoryDlg = dlgCreate(t(cat.titleKey), {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    container,
  })
end

function showHelpCenterDialog()
  if not settings.welcomeCompleted then
    markWelcomeCompleted()
  end
  if helpMainDlg then
    pcall(function() helpMainDlg.dismiss() end)
    helpMainDlg = nil
  end

  local flatTopics = {}
  for _, cat in ipairs(HELP_CATEGORIES) do
    for _, tp in ipairs(cat.topics) do
      table.insert(flatTopics, { category = cat, topic = tp })
    end
  end

  local resultSlots = {}
  for i = 1, 15 do
    resultSlots[i] = {
      Button,
      id = "help_search_res_" .. i,
      text = "",
      layout_width = "fill",
      layout_height = "wrap_content",
      backgroundColor = "#1D4ED8",
      textColor = "#FFFFFF",
      padding = "10dp",
      allCaps = false,
      visibility = View.GONE,
    }
  end

  local catsBox = {
    LinearLayout,
    id = "help_categories_box",
    orientation = LinearLayout.VERTICAL,
    layout_width = "fill",
    layout_height = "wrap_content",
    btn(t("View Welcome Screen"), "#16A34A", function()
      vibrate()
      showWelcomeDialog(false)
    end),
  }
  for _, cat in ipairs(HELP_CATEGORIES) do
    local catRef = cat
    table.insert(catsBox, btn(t(catRef.titleKey), catRef.color or "#2563EB", function()
      vibrate()
      showHelpCategoryDialog(catRef)
    end))
  end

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
        text = t("Complete A-to-Z guide covering every option, button, command, and workflow."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#CBD5E1",
        textSize = 13,
        padding = "8dp",
      },
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginBottom = "8dp",
        {
          EditText,
          id = "help_search_input",
          hint = t("Search help topics or options..."),
          contentDescription = t("Search help topics or options..."),
          layout_width = "0dp",
          layout_height = "wrap_content",
          layout_weight = 1,
          backgroundColor = "#1E293B",
          textColor = "#FFFFFF",
          hintTextColor = "#94A3B8",
          padding = "10dp",
          textSize = 13,
          singleLine = true,
        },
        {
          Button,
          id = "help_search_clear_btn",
          text = t("Clear"),
          layout_width = "wrap_content",
          layout_height = "wrap_content",
          backgroundColor = "#475569",
          textColor = "#FFFFFF",
          padding = "10dp",
          allCaps = false,
          visibility = View.GONE,
          onClick = function()
            vibrate()
            if help_search_input then help_search_input.setText("") end
          end,
        },
      },
      {
        LinearLayout,
        id = "help_search_results_box",
        orientation = LinearLayout.VERTICAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        visibility = View.GONE,
        resultSlots[1],
        resultSlots[2],
        resultSlots[3],
        resultSlots[4],
        resultSlots[5],
        resultSlots[6],
        resultSlots[7],
        resultSlots[8],
        resultSlots[9],
        resultSlots[10],
        resultSlots[11],
        resultSlots[12],
        resultSlots[13],
        resultSlots[14],
        resultSlots[15],
        {
          TextView,
          id = "help_search_no_results",
          text = t("No matching help topics found"),
          layout_width = "fill",
          layout_height = "wrap_content",
          textColor = "#94A3B8",
          textSize = 13,
          padding = "10dp",
          visibility = View.GONE,
        },
      },
      catsBox,
      btn(t("Back"), "#475569", function()
        vibrate()
        if helpMainDlg then
          pcall(function() helpMainDlg.dismiss() end)
          helpMainDlg = nil
        end
      end),
    },
  }

  helpMainDlg = dlgCreate(t("Help & Guide"), layout)
  pcall(function()
    if help_search_input and help_search_input.addTextChangedListener then
      help_search_input.addTextChangedListener({
        onTextChanged = function(seq)
          local q = trim(tostring(seq or "")):lower()
          if q == "" then
            if help_search_clear_btn then help_search_clear_btn.setVisibility(View.GONE) end
            if help_search_results_box then help_search_results_box.setVisibility(View.GONE) end
            if help_categories_box then help_categories_box.setVisibility(View.VISIBLE) end
            return
          end
          local matches = {}
          for _, item in ipairs(flatTopics) do
            local titleStr = t(item.topic.titleKey)
            local bodyStr = t(item.topic.bodyKey)
            local catStr = t(item.category.titleKey)
            local hay = (titleStr .. " " .. bodyStr .. " " .. catStr):lower()
            if string.find(hay, q, 1, true) and #matches < 15 then
              table.insert(matches, item)
            end
          end
          if help_search_clear_btn then help_search_clear_btn.setVisibility(View.VISIBLE) end
          if help_categories_box then help_categories_box.setVisibility(View.GONE) end
          if help_search_results_box then help_search_results_box.setVisibility(View.VISIBLE) end
          for i = 1, 15 do
            local b = _G["help_search_res_" .. i]
            local m = matches[i]
            if b then
              if m then
                b.setText(t(m.topic.titleKey) .. " -> " .. t(m.category.titleKey))
                b.setVisibility(View.VISIBLE)
                b.setOnClickListener({
                  onClick = function()
                    vibrate()
                    showHelpTopicDetailDialog(m.topic)
                  end,
                })
              else
                b.setVisibility(View.GONE)
              end
            end
          end
          if help_search_no_results then
            help_search_no_results.setVisibility((#matches == 0) and View.VISIBLE or View.GONE)
          end
        end,
      })
    end
  end)
end

function showWelcomeDialog(fromFirstLaunch)
  if welcomeDlg then
    pcall(function() welcomeDlg.dismiss() end)
    welcomeDlg = nil
  end
  local langList = {}
  if type(uiLanguages) == "table" then
    for k, _ in pairs(uiLanguages) do
      table.insert(langList, k)
    end
    table.sort(langList, function(a, b) return string.lower(a) < string.lower(b) end)
  else
    langList = { "English" }
  end

  local highlightsText = "1. " .. t("Voice Dictation & Translation") .. "\n" .. t("welcome_item_1")
    .. "\n\n2. " .. t("Customizable Text Styles & AI Rules") .. "\n" .. t("welcome_item_2")
    .. "\n\n3. " .. t("Hands-Free Voice Edits & Offline Snippets") .. "\n" .. t("welcome_item_3")
    .. "\n\n4. " .. t("Preview Studio, Clipboard Tools & Smart Reply") .. "\n" .. t("welcome_item_4")
    .. "\n\n5. " .. t("Privacy & Control") .. "\n" .. t("welcome_item_5")

  welcomeDlg = dlgCreate(t("Welcome to Quick AI Dictation"), {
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
        text = t("Smart voice typing, AI enhancement, translation, and accessibility tools built for fast writing."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 14,
        paddingBottom = "10dp",
      },
      {
        TextView,
        text = highlightsText,
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        padding = "14dp",
        textSize = 13,
      },
      {
        TextView,
        text = t("Quick Initial Setup"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#FBBF24",
        textSize = 14,
        paddingTop = "12dp",
        paddingBottom = "4dp",
      },
      {
        TextView,
        text = t("Select user interface language"),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#E2E8F0",
        textSize = 13,
        padding = "6dp",
      },
      {
        Spinner,
        id = "welcome_ui_lang_spinner",
        contentDescription = t("Select user interface language"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#FFFFFF",
      },
      {
        Button,
        id = "welcome_source_lang_btn",
        text = t("Selected source language:") .. " " .. tostring(settings.selectedLanguage or "English (United States)"),
        layout_width = "fill",
        layout_height = "wrap_content",
        backgroundColor = "#16A34A",
        textColor = "#FFFFFF",
        padding = "10dp",
        allCaps = false,
        onClick = function()
          vibrate()
          if type(showLangDialog) == "function" then
            showLangDialog(t("Selected Source Language"), settings.selectedLanguage, function(arg)
              settings.selectedLanguage = arg
              save("selected_language", arg)
              if type(addRecent) == "function" then addRecent(arg) end
              if type(updateTTS) == "function" then updateTTS() end
              pcall(function()
                if welcome_source_lang_btn then
                  welcome_source_lang_btn.setText(t("Selected source language:") .. " " .. arg)
                end
              end)
            end)
          end
        end,
      },
      makeSwitchItem("welcome_preview_sw", "Show Preview", settings.showPreview == true),
      makeSwitchItem("welcome_custom_mode_sw", "Show actions menu instead of starting dictation", settings.useCustomMode == true),
      {
        TextView,
        text = t("How to open Settings later: Activate Quick AI Dictation when no text box is focused, or customize Opening Settings."),
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#94A3B8",
        textSize = 12,
        padding = "10dp",
      },
      btn(t("Speak"), "#D97706", function()
        vibrate()
        local spokenWelcome = t("Welcome to Quick AI Dictation") .. ". " .. highlightsText
        if type(toggleConfiguredTTSSpeak) == "function" then
          toggleConfiguredTTSSpeak(spokenWelcome)
        else
          service.speak(spokenWelcome)
        end
      end),
      btn(t("Open A-to-Z Help & Guide"), "#0284C7", function()
        vibrate()
        stopHelpTTS()
        markWelcomeCompleted()
        if welcomeDlg then pcall(function() welcomeDlg.dismiss() end); welcomeDlg = nil end
        showHelpCenterDialog()
      end),
      {
        LinearLayout,
        orientation = LinearLayout.HORIZONTAL,
        layout_width = "fill",
        layout_height = "wrap_content",
        layout_marginTop = "6dp",
        btn(t("Continue to Settings"), "#2563EB", function()
          vibrate()
          stopHelpTTS()
          markWelcomeCompleted()
          if welcomeDlg then pcall(function() welcomeDlg.dismiss() end); welcomeDlg = nil end
          if type(showSettings) == "function" then
            showSettings()
          end
        end, 1),
        btn(fromFirstLaunch and t("Get Started") or t("Back"), "#16A34A", function()
          vibrate()
          stopHelpTTS()
          markWelcomeCompleted()
          if welcomeDlg then pcall(function() welcomeDlg.dismiss() end); welcomeDlg = nil end
          if fromFirstLaunch then
            service.speak(t("Quick AI Dictation is ready"))
          end
        end, 1),
      },
    },
  }, function()
    vibrate()
    stopHelpTTS()
    markWelcomeCompleted()
    if welcomeDlg then pcall(function() welcomeDlg.dismiss() end); welcomeDlg = nil end
  end)

  pcall(function()
    if welcomeDlg and welcomeDlg.setOnDismissListener then
      welcomeDlg.setOnDismissListener(luajava.createProxy("android.content.DialogInterface$OnDismissListener", {
        onDismiss = function()
          stopHelpTTS()
          markWelcomeCompleted()
        end,
      }))
    end
  end)

  if type(bindSettingSwitch) == "function" then
    bindSettingSwitch(welcome_preview_sw, "showPreview", "show_preview", "Show Preview enabled", "Show Preview disabled")
    bindSettingSwitch(welcome_custom_mode_sw, "useCustomMode", "use_custom_mode", "Custom mode has been enabled", "Custom mode has been disabled")
  end

  pcall(function()
    if welcome_ui_lang_spinner then
      welcome_ui_lang_spinner.setAdapter(ArrayAdapter(service, android.R.layout.simple_spinner_item, langList))
      local curSelIdx = 0
      for i, dispName in ipairs(langList) do
        if uiLanguages[dispName] == settings.currentUILang then
          curSelIdx = i - 1
          break
        end
      end
      welcome_ui_lang_spinner.setSelection(curSelIdx)
      welcome_ui_lang_spinner.setOnItemSelectedListener({
        onItemSelected = function(_, _, pos, _)
          local dispName = langList[pos + 1]
          local fileKey = dispName and uiLanguages[dispName]
          if fileKey and fileKey ~= settings.currentUILang then
            settings.currentUILang = fileKey
            save("selected_ui_language", fileKey)
            if type(reloadTranslationStrings) == "function" then
              reloadTranslationStrings()
            end
            if type(updateTTS) == "function" then
              updateTTS()
            end
            showWelcomeDialog(fromFirstLaunch)
          end
        end,
      })
    end
  end)
end
